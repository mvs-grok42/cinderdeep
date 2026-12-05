extends Node2D
## One biome of the GridVania map, assembled from the LDtk project (see scripts/ldtk_loader.gd):
## every map slot of the biome is placed at its fixed world position and one of its 2-3 room variants is
## picked per run. Builds tiles/collision from the IntGrid + AutoLayer tiles, spawns entities from the
## Entities layer (placeholder -> real node, fields copied across), runs the room camera and the boss arena.

signal finished(kind: String)   # "exit", "died", "victory"

const T := 16
const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const BossScript := preload("res://scripts/boss.gd")
const ProjScript := preload("res://scripts/projectile.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const GateScript := preload("res://scripts/gate.gd")
const FxScript := preload("res://scripts/fx.gd")
const BurstScript := preload("res://scripts/burst.gd")

var biome := 0
var biome_name := "Crypt"
var rng := RandomNumberGenerator.new()
var tiles: TileMapLayer
var bg: TileMapLayer
var entities: Node2D
var player: CharacterBody2D
var camera: Camera2D
var enemies: Array = []
var hazards: Array[Rect2] = []
var ladders: Array[Rect2] = []
var gates: Array = []
var doors: Array = []
var interactables: Array = []
var focus = null
var boss = null
var boss_door = null
var arena_rect := Rect2()
var arena_room := -1
var arena_started := false
var bounds := Rect2()
var shake := 0.0
var ended := false
var _dbg_t := 0.0
var _act_t := 0.0
var spawn_point := Vector2.ZERO
var rooms: Array = []        # {li, slot, rect, name, exits}
var chosen := {}             # slot -> ldtk level index used this run
var cur_room := -1
var solo := false
var _seal_body: StaticBody2D
var _seal_cells: Array[Vector2i] = []
var _room_starts := {}       # level index -> PlayerStart position

## opts: {"level": level id to force (debug), "solo": bool, "arrive": {slot, door_id}}
func setup(b: int, opts: Dictionary = {}) -> void:
	biome = b
	biome_name = Game.BIOME_IDS[b]
	rng.seed = int(Game.run["seed"]) + b * 7919
	RenderingServer.set_default_clear_color(Game.BIOMES[b]["clear"])
	_make_tilemaps()
	entities = Node2D.new()
	entities.name = "Entities"
	add_child(entities)
	var L = Game.ldtk
	var forced := -1
	if str(opts.get("level", "")) != "":
		forced = L.level_by_id(str(opts["level"]))
	solo = bool(opts.get("solo", false)) and forced >= 0
	var picked: Dictionary = Game.run["variants"]
	if solo:
		chosen[L.levels[forced]["slot"]] = forced
	else:
		for s in L.slots_for_biome(biome_name):
			var vars: Array = L.slots[s]
			var pick: int = vars[rng.randi_range(0, vars.size() - 1)]
			if picked.has(s) and L.level_by_id(str(picked[s])) >= 0:
				pick = L.level_by_id(str(picked[s]))
			if forced >= 0 and L.levels[forced]["slot"] == s:
				pick = forced
			chosen[s] = pick
			picked[s] = L.levels[pick]["id"]
	var keys := chosen.keys()
	keys.sort()
	for s in keys:
		_build_room(chosen[s])
	_choose_spawn(forced, opts)
	_spawn_player()
	_make_camera()
	_make_ambience()
	var mus := str(L.levels[rooms[maxi(cur_room, 0)]["li"]]["music"])
	Sfx.play_music(mus if mus != "" else Game.BIOMES[b]["music"])

func _choose_spawn(forced: int, opts: Dictionary) -> void:
	var L = Game.ldtk
	var arrive: Dictionary = opts.get("arrive", {})
	spawn_point = Vector2.INF
	if forced >= 0:
		spawn_point = _room_starts.get(forced, Vector2.INF)
		if spawn_point == Vector2.INF:
			for d in doors:
				if d.data["level"] == forced:
					spawn_point = d.position
					break
		if spawn_point == Vector2.INF:   # no PlayerStart/door: stand just inside an entrance
			var r: Rect2 = L.levels[forced]["rect"]
			var ri := room_at(r.get_center())
			var ex: String = rooms[ri]["exits"] if ri >= 0 else "L"
			if "L" in ex: spawn_point = r.position + Vector2(1.5 * T, 16 * T)
			elif "R" in ex: spawn_point = r.position + Vector2(r.size.x - 1.5 * T, 16 * T)
			else: spawn_point = r.position + Vector2(r.size.x / 2.0, 16 * T)
	elif not arrive.is_empty():
		for d in doors:
			if d.data["slot"] == arrive.get("slot", "") and d.data["door_id"] == arrive.get("door_id", ""):
				spawn_point = d.position
	if spawn_point == Vector2.INF:
		for li in _room_starts:
			spawn_point = _room_starts[li]
	if spawn_point == Vector2.INF:
		for d in doors:
			if d.data["kind"] == "Arrival":
				spawn_point = d.position
	if spawn_point == Vector2.INF:
		spawn_point = rooms[0]["rect"].position + Vector2(2.5 * T, 16 * T)
	cur_room = room_at(spawn_point + Vector2(0, -8))

func _make_tilemaps() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = Art.tiles
	src.texture_region_size = Vector2i(T, T)
	for y in 2:
		for x in 8:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	bg = TileMapLayer.new()
	bg.tile_set = ts
	bg.name = "Background"
	add_child(bg)
	tiles = TileMapLayer.new()
	tiles.tile_set = ts
	tiles.name = "Tiles"
	add_child(tiles)

# ------------------------------------------------------------------ room building
func _build_room(li: int) -> void:
	var L: Dictionary = Game.ldtk.levels[li]
	var r: Rect2 = L["rect"]
	var ox := int(r.position.x) / T
	var oy := int(r.position.y) / T
	var w: int = L["cw"]
	var h: int = L["ch"]
	var g := []
	for y in h:
		var row := []
		for x in w:
			row.append(["." , "#", "=", "^", "H"][clampi(L["grid"][y * w + x], 0, 4)])
		g.append(row)
	var ri := rooms.size()
	rooms.append({"li": li, "slot": L["slot"], "rect": r, "name": L["room_name"], "id": L["id"],
		"exits": _exits(g, w, h), "biome": L["biome"]})
	bounds = r if bounds.size == Vector2.ZERO else bounds.merge(r)
	var brow := Game.BIOME_IDS.find(L["biome"])
	if brow < 0: brow = biome
	if L["tiles"].is_empty() and L["bg"].is_empty():
		_fallback_tiles(g, w, h, ox, oy, brow)
	else:
		for t in L["bg"]:
			bg.set_cell(Vector2i(ox + t[0], oy + t[1]), 0, Vector2i(t[2], t[3]))
		for t in L["tiles"]:
			tiles.set_cell(Vector2i(ox + t[0], oy + t[1]), 0, Vector2i(t[2], t[3]))
	for y in h:
		for x in w:
			if g[y][x] == "^":
				hazards.append(Rect2((ox + x) * T + 1, (oy + y) * T + 8, T - 2, 8))
	# ladders: merge vertical runs per column
	for x in w:
		var y := 0
		while y < h:
			if g[y][x] == "H":
				var y2 := y
				while y2 + 1 < h and g[y2 + 1][x] == "H":
					y2 += 1
				ladders.append(Rect2((ox + x) * T, (oy + y) * T, T, (y2 - y + 1) * T))
				y = y2 + 1
			else:
				y += 1
	_add_collision(g, w, h, ox, oy)
	for e in L["entities"]:
		_spawn_entity(e, li, ri, brow)

func _exits(g: Array, w: int, h: int) -> String:
	var s := ""
	if g[12][0] != "#" and g[15][0] != "#": s += "L"
	if g[12][w - 1] != "#" and g[15][w - 1] != "#": s += "R"
	for x in w:
		if g[0][x] != "#":
			s += "U"
			break
	for x in w:
		if g[h - 1][x] != "#":
			s += "D"
			break
	return s

func _fallback_tiles(g: Array, w: int, h: int, ox: int, oy: int, row: int) -> void:
	for y in h:
		for x in w:
			var c: String = g[y][x]
			var cell := Vector2i(ox + x, oy + y)
			if c != "#":
				bg.set_cell(cell, 0, Vector2i(4, row))
			match c:
				"#": tiles.set_cell(cell, 0, Vector2i(1 if (y == 0 or g[y - 1][x] != "#") else 0, row))
				"=": tiles.set_cell(cell, 0, Vector2i(2, row))
				"^": tiles.set_cell(cell, 0, Vector2i(3, row))
				"H": tiles.set_cell(cell, 0, Vector2i(7, row))

func _spawn_entity(e: Dictionary, li: int, ri: int, brow: int) -> void:
	var f: Dictionary = e["fields"]
	var pos: Vector2 = e["pos"]
	var slot: String = rooms[ri]["slot"]
	match e["id"]:
		"PlayerStart":
			_room_starts[li] = pos
		"Door":
			var kind := str(f.get("kind", "Passage"))
			var d = _add_pickup("door", pos, {"kind": kind, "door_id": str(f.get("door_id", "")), "target": f.get("target"),
				"slot": slot, "level": li})
			doors.append(d)
			if kind == "Victory":
				d.active = false
				boss_door = d
			elif kind == "Arrival":
				d.active = false
		"Enemy":
			var kind := str(f.get("kind", "Random"))
			if kind == "CinderWarden":
				boss = BossScript.new()
				boss.world = self
				boss.position = pos
				if f.get("hp") != null:
					boss.max_hp = float(f["hp"])
					boss.hp = boss.max_hp
				entities.add_child(boss)
				enemies.append(boss)
				return
			var chance: float = float(f["chance"]) if f.get("chance") != null else 0.8
			if solo:
				chance = 1.0
			if rng.randf() >= chance:
				return
			var k := kind.to_lower()
			if k == "random":
				k = ["shambler", "wisp", "archer"][rng.randi_range(0, 2)]
			var en = spawn_enemy(k, pos if k != "wisp" else pos - Vector2(0, 8))
			if f.get("hp") != null:
				en.hp_override = float(f["hp"])
			en.elite = bool(f.get("elite", false))
			en.difficulty = int(Game.ldtk.levels[li]["difficulty"])
		"Chest":
			_add_pickup("chest", pos, {"loot": str(f.get("loot", "Any")).to_lower()})
		"Checkpoint":
			var p = _add_pickup("brazier", pos, {"key": slot})
			p.active = not Game.run["braziers"].has(slot)
		"AbilityGate":
			var gt := GateScript.new()
			gt.world = self
			gt.rect = e["rect"]
			gt.ability = str(f.get("ability", "Dash"))
			gt.mode = str(f.get("mode", "Breakable"))
			gt.biome_row = brow
			entities.add_child(gt)
			gates.append(gt)
		"AbilityPickup":
			_add_pickup("ability", pos, {"ability": str(f.get("ability", "WallJump"))})
		"BossArena":
			arena_rect = e["rect"]
			arena_room = ri
		"EmberCache":
			_add_pickup("cache", pos - Vector2(0, 4), {"amount": int(f.get("amount", 7)) if f.get("amount") != null else 7})
		"Food":
			_add_pickup("food", pos - Vector2(0, 4), {"heal": int(f.get("heal", 30)) if f.get("heal") != null else 30})
		"Decor":
			var c := Vector2i(int(pos.x) / T, int(pos.y - 1) / T)
			bg.set_cell(c, 0, Vector2i(6 if str(f.get("kind", "Torch")) == "Torch" else 5, brow))
		_:
			push_warning("LDtk entity %s has no spawner" % e["id"])

func _merge(g: Array, w: int, h: int, ch: String) -> Array:
	var used := {}
	var out := []
	for y in h:
		for x in w:
			if g[y][x] != ch or used.has(Vector2i(x, y)):
				continue
			var x2 := x
			while x2 + 1 < w and g[y][x2 + 1] == ch and not used.has(Vector2i(x2 + 1, y)):
				x2 += 1
			var y2 := y
			var grow := true
			while grow and y2 + 1 < h:
				for xx in range(x, x2 + 1):
					if g[y2 + 1][xx] != ch or used.has(Vector2i(xx, y2 + 1)):
						grow = false
						break
				if grow:
					y2 += 1
			for yy in range(y, y2 + 1):
				for xx in range(x, x2 + 1):
					used[Vector2i(xx, yy)] = true
			out.append(Rect2i(x, y, x2 - x + 1, y2 - y + 1))
	return out

func _add_collision(g: Array, w: int, h: int, ox: int, oy: int) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for r in _merge(g, w, h, "#"):
		_add_rect_shape(body, Rect2((ox + r.position.x) * T, (oy + r.position.y) * T, r.size.x * T, r.size.y * T), false)
	var plat := StaticBody2D.new()
	plat.collision_layer = 2
	plat.collision_mask = 0
	add_child(plat)
	for y in h:
		var x := 0
		while x < w:
			if g[y][x] == "=":
				var x2 := x
				while x2 + 1 < w and g[y][x2 + 1] == "=":
					x2 += 1
				_add_rect_shape(plat, Rect2((ox + x) * T, (oy + y) * T, (x2 - x + 1) * T, 5), true)
				x = x2 + 1
			else:
				x += 1

func _add_rect_shape(body: StaticBody2D, r: Rect2, one_way: bool) -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.position + r.size / 2.0
	cs.one_way_collision = one_way
	body.add_child(cs)

func room_at(p: Vector2) -> int:
	for i in rooms.size():
		if rooms[i]["rect"].has_point(p):
			return i
	return -1

func ladder_at(p: Vector2) -> Rect2:
	for r in ladders:
		if r.grow_individual(-3, 0, -3, 0).has_point(p):
			return r
	return Rect2()

# ------------------------------------------------------------------ spawning
func spawn_enemy(kind: String, pos: Vector2):
	var e := EnemyScript.new()
	e.kind = kind
	e.world = self
	e.position = pos
	e.tier = biome
	entities.add_child(e)
	enemies.append(e)
	return e

func _add_pickup(kind: String, pos: Vector2, data: Dictionary):
	var p := PickupScript.new()
	p.kind = kind
	p.world = self
	p.data = data
	p.position = pos
	entities.add_child(p)
	if kind in ["chest", "item", "door", "brazier", "ability"]:
		interactables.append(p)
	return p

func spawn_item(item_type: String, id: String, pos: Vector2) -> void:
	_add_pickup("item", pos, {"type": item_type, "id": id})

func spawn_embers(pos: Vector2, n: int) -> void:
	for i in n:
		var p = _add_pickup("ember", pos + Vector2(rng.randf_range(-4, 4), -6), {})
		p.vel = Vector2(rng.randf_range(-90, 90), rng.randf_range(-200, -90))

func spawn_projectile(d: Dictionary) -> void:
	var p := ProjScript.new()
	p.world = self
	p.setup(d)
	entities.add_child(p)

func fx_burst(pos: Vector2, color: Color, amount := 10, speed := 90.0) -> void:
	var p := BurstScript.new()
	p.position = pos
	p.z_index = 5
	p.burst(amount, color, speed)
	entities.add_child(p)

func float_text(pos: Vector2, text: String, color := Color.WHITE) -> void:
	var f := FxScript.new()
	f.text = text
	f.color = color
	f.position = pos
	entities.add_child(f)

func enemy_died(e) -> void:
	enemies.erase(e)
	Game.run["kills"] = int(Game.run["kills"]) + 1
	var n := rng.randi_range(1, 2) + biome
	if e == boss:
		n = 25
		_on_boss_dead()
	spawn_embers(e.global_position + Vector2(0, -8), n)
	fx_burst(e.global_position + Vector2(0, -8), Color(1, 0.6, 0.25), 14, 120)
	Sfx.play("enemy_die")

func _on_boss_dead() -> void:
	boss = null
	shake = 8.0
	Sfx.play("roar", 0.0, 2.0)
	for c in _seal_cells:
		tiles.erase_cell(c)
	if is_instance_valid(_seal_body):
		_seal_body.queue_free()
	if boss_door:
		boss_door.active = true
		boss_door.queue_redraw()
		fx_burst(boss_door.global_position + Vector2(0, -16), Color(1, 0.8, 0.4), 24, 140)

# ------------------------------------------------------------------ doors / abilities
func use_door(d) -> void:
	var kind: String = d.data["kind"]
	match kind:
		"Passage":
			var t: Dictionary = Game.ldtk.resolve_door(d.data["target"], chosen)
			if t.is_empty() or t["biome"] != biome_name or not chosen.has(t["slot"]):
				float_text(d.global_position + Vector2(0, -36), "Sealed", Color(0.8, 0.7, 0.7))
				return
			Sfx.play("door")
			fx_burst(player.global_position + Vector2(0, -10), Color(0.7, 0.55, 1.0), 14, 90)
			teleport(t["pos"])
		"BiomeExit":
			Sfx.play("door")
			var t2: Dictionary = Game.ldtk.resolve_door(d.data["target"], {})
			Game.run["arrive"] = {"slot": t2.get("slot", ""), "door_id": t2.get("door_id", "")}
			finish("exit")
		"Victory":
			Sfx.play("door")
			finish("victory")

func teleport(pos: Vector2) -> void:
	player.position = pos
	player.velocity = Vector2.ZERO
	cur_room = room_at(pos + Vector2(0, -8))
	_mark_visited()
	_update_camera(10.0)
	camera.reset_smoothing()

func _mark_visited() -> void:
	if cur_room < 0:
		return
	var v: Dictionary = Game.run["visited"]
	v[rooms[cur_room]["slot"]] = true

func got_ability(a: String) -> void:
	for g in gates:
		if is_instance_valid(g):
			g.refresh()

# ------------------------------------------------------------------ player/camera
func _spawn_player() -> void:
	player = PlayerScript.new()
	player.world = self
	player.position = spawn_point
	if Game.debug_param == "boss" and arena_rect.size != Vector2.ZERO:
		player.position = arena_rect.position + Vector2(1 * T, 15 * T)
		cur_room = room_at(player.position + Vector2(0, -8))
	entities.add_child(player)
	_mark_visited()

func _make_camera() -> void:
	camera = Camera2D.new()
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
	camera.position = player.position + Vector2(0, -24)
	add_child(camera)
	camera.make_current()
	_update_camera(10.0)

func _make_ambience() -> void:
	var p := BurstScript.new()
	p.motes(26, Color(1, 0.6, 0.25, 0.7) if biome == 1 else Color(0.55, 0.95, 0.85, 0.45))
	camera.add_child(p)

## Room camera: the view stays inside the current room and glides to the next one through a doorway,
## so the void between GridVania cells never shows. Zooms in a little on very wide phones.
func _update_camera(delta: float) -> void:
	var vs := get_viewport_rect().size
	var z: float = max(1.0, max(vs.x / 500.0, vs.y / 284.0))
	camera.zoom = Vector2(z, z)
	var half := vs / (2.0 * z)
	var ri := room_at(player.global_position + Vector2(0, -8))
	if ri >= 0 and ri != cur_room:
		cur_room = ri
		_mark_visited()
	var target: Vector2 = player.global_position + Vector2(player.facing * 28, -24)
	if cur_room >= 0:
		var r: Rect2 = rooms[cur_room]["rect"]
		target.x = r.get_center().x if r.size.x <= half.x * 2.0 else clamp(target.x, r.position.x + half.x, r.end.x - half.x)
		target.y = r.get_center().y if r.size.y <= half.y * 2.0 else clamp(target.y, r.position.y + half.y, r.end.y - half.y)
	camera.position = camera.position.lerp(target, 1.0 - exp(-7.0 * delta))

func add_shake(v: float) -> void:
	shake = max(shake, v)

func hitstop(dur := 0.045) -> void:
	Engine.time_scale = 0.05
	get_tree().create_timer(dur, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func _start_arena() -> void:
	arena_started = true
	var r: Rect2 = rooms[arena_room]["rect"]
	var L: Dictionary = Game.ldtk.levels[rooms[arena_room]["li"]]
	var ox := int(r.position.x) / T
	var oy := int(r.position.y) / T
	_seal_body = StaticBody2D.new()
	add_child(_seal_body)
	var brow := maxi(0, Game.BIOME_IDS.find(L["biome"]))
	for y in L["ch"]:
		for x in [0, L["cw"] - 1]:
			if Game.ldtk.cell(rooms[arena_room]["li"], x, y) != 1:
				var c := Vector2i(ox + x, oy + y)
				_seal_cells.append(c)
				tiles.set_cell(c, 0, Vector2i(0, brow))
				_add_rect_shape(_seal_body, Rect2(c.x * T, c.y * T, T, T), false)
	if is_instance_valid(boss):
		boss.activate()
	Sfx.play("roar", 0.0, 2.0)
	add_shake(5)

func _process(delta: float) -> void:
	if ended or not is_instance_valid(player):
		return
	Game.run["time"] = float(Game.run["time"]) + delta
	_update_camera(delta)
	if shake > 0.0:
		camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
		shake = max(0.0, shake - 30.0 * delta)
	else:
		camera.offset = Vector2.ZERO
	if boss != null and not arena_started and arena_rect.grow_individual(-3.5 * T, 0, -3.5 * T, 0).has_point(player.global_position + Vector2(0, -8)):
		_start_arena()
	# only the room you are in is simulated (keeps the web build light, and archers fair)
	_act_t -= delta
	if _act_t <= 0.0:
		_act_t = 0.2
		for e in enemies:
			if is_instance_valid(e) and e != boss:
				var on: bool = room_at(e.global_position + Vector2(0, -6)) == cur_room
				e.set_physics_process(on)
				e.set_process(on)
	focus = null
	var pr: Rect2 = player.hurt_rect()
	for it in interactables:
		if is_instance_valid(it) and it.can_interact() and it.interact_rect().intersects(pr):
			focus = it
			break
	if focus != null and Input.is_action_just_pressed("interact") and not player.dead:
		focus.interact()
	_dbg_t -= delta
	if _dbg_t <= 0.0 and Game.debug_enabled and Game.is_web:
		_dbg_t = 0.25
		Game.publish_debug({"scene": "world", "biome": biome, "x": snappedf(player.global_position.x, 0.1),
			"y": snappedf(player.global_position.y, 0.1), "hp": Game.run["hp"], "fps": Engine.get_frames_per_second(),
			"enemies": enemies.size(), "boss": is_instance_valid(boss), "vx": snappedf(player.velocity.x, 0.1),
			"room": rooms[cur_room]["id"] if cur_room >= 0 else "", "visited": Game.run["visited"].size(),
			"abilities": Game.save["abilities"].keys()})

func _unhandled_input(event: InputEvent) -> void:
	if not Game.debug_enabled or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F2:   # jump to the next room of this biome
			var n := (cur_room + 1) % rooms.size()
			var r: Rect2 = rooms[n]["rect"]
			var p := Vector2.INF
			for d in doors:
				if room_at(d.position + Vector2(0, -8)) == n: p = d.position
			if p == Vector2.INF:
				p = r.position + Vector2(r.size.x / 2.0, 3 * T) if "U" in rooms[n]["exits"] else r.position + Vector2(2 * T, 15 * T)
				if "L" not in rooms[n]["exits"] and "U" not in rooms[n]["exits"]:
					p = r.position + Vector2(r.size.x - 2 * T, 15 * T)
			teleport(p)
			print("[debug] room ", rooms[n]["id"])
		KEY_F3:   # grant every ability
			for a in Game.ABILITIES:
				Game.grant_ability(a)
			got_ability("")
			float_text(player.global_position + Vector2(0, -30), "All abilities", Color(0.5, 1, 0.8))
		KEY_F4:   # reveal the map
			for rm in rooms:
				Game.run["visited"][rm["slot"]] = true

func interact_label() -> String:
	return focus.label() if focus != null and is_instance_valid(focus) else ""

func finish(kind: String) -> void:
	if ended:
		return
	ended = true
	Engine.time_scale = 1.0
	finished.emit(kind)
