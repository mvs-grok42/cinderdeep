extends Node2D
## One biome: assembles random room chunks into a level, spawns everything, runs the camera.

signal finished(kind: String)   # "exit", "died", "victory"

const T := 16
const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const BossScript := preload("res://scripts/boss.gd")
const ProjScript := preload("res://scripts/projectile.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const FxScript := preload("res://scripts/fx.gd")
const BurstScript := preload("res://scripts/burst.gd")

var biome := 0
var rng := RandomNumberGenerator.new()
var tiles: TileMapLayer
var bg: TileMapLayer
var entities: Node2D
var player: CharacterBody2D
var camera: Camera2D
var enemies: Array = []
var hazards: Array[Rect2] = []
var interactables: Array = []
var focus = null
var boss = null
var boss_door = null
var arena_rect := Rect2()
var arena_seal_cells: Array[Vector2i] = []
var arena_started := false
var bounds := Rect2()
var shake := 0.0
var ended := false
var _dbg_t := 0.0
var spawn_point := Vector2.ZERO
var layout: Array = []

func setup(b: int) -> void:
	biome = b
	rng.seed = int(Game.run["seed"]) + b * 7919
	RenderingServer.set_default_clear_color(Game.BIOMES[b]["clear"])
	_make_tilemaps()
	entities = Node2D.new()
	entities.name = "Entities"
	add_child(entities)
	layout = _make_layout()
	for pc in layout:
		_build_chunk(pc)
	_spawn_player()
	_make_camera()
	_make_ambience()
	Sfx.play_music(Game.BIOMES[b]["music"])

# ------------------------------------------------------------------ layout
func _make_layout() -> Array:
	var res := []
	var start: Dictionary = Game.chunks_for(biome, "start")[0]
	var normals: Array = Game.chunks_for(biome, "normal")
	# deterministic shuffle with the run's RNG
	for i in range(normals.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = normals[i]
		normals[i] = normals[j]
		normals[j] = tmp
	var end_kind := "exit" if biome == 0 else "boss"
	var ends: Array = Game.chunks_for(biome, end_kind)
	var seq := [start]
	var n: int = Game.BIOMES[biome]["chunks"]
	for i in n:
		seq.append(normals[i % normals.size()])
	seq.append(ends[rng.randi_range(0, ends.size() - 1)])
	var cx := 0
	var cy := 0
	var entry := ""
	var prev_exit := ""
	for i in seq.size():
		var tpl: Dictionary = seq[i]
		var exit := ""
		if i < seq.size() - 1:
			if i == 0 or i >= seq.size() - 2 or prev_exit == "D":
				exit = "R"
			else:
				exit = "D" if rng.randf() < 0.4 else "R"
		res.append({"tpl": tpl, "x": cx, "y": cy, "i": i,
			"L": entry == "L", "U": entry == "U", "R": exit == "R", "D": exit == "D"})
		if exit == "R":
			cx += int(tpl["w"])
			entry = "L"
		elif exit == "D":
			cy += Game.CHUNK_H
			entry = "U"
		prev_exit = exit
	return res

func _make_tilemaps() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = Art.tiles
	src.texture_region_size = Vector2i(T, T)
	for y in 2:
		for x in 7:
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

# ------------------------------------------------------------------ chunk building
func _build_chunk(pc: Dictionary) -> void:
	var tpl: Dictionary = pc["tpl"]
	var w: int = tpl["w"]
	var h: int = Game.CHUNK_H
	var g := []
	for y in h:
		var row: String = tpl["rows"][y] if y < tpl["rows"].size() else ""
		var arr := []
		for x in w:
			arr.append(row[x] if x < row.length() else ".")
		g.append(arr)
	# enforce border and doorways
	for x in w:
		g[0][x] = "#"
		g[h - 2][x] = "#"
		g[h - 1][x] = "#"
	for y in h:
		g[y][0] = "#"
		g[y][w - 1] = "#"
	var mid := int(w / 2.0)
	for y in range(12, 16):
		if pc["L"]:
			g[y][0] = "."
			if g[y][1] == "#": g[y][1] = "."
		if pc["R"]:
			g[y][w - 1] = "."
			if g[y][w - 2] == "#": g[y][w - 2] = "."
	for x in range(mid - 2, mid + 2):
		if pc["U"]:
			g[0][x] = "."
		if pc["D"]:
			g[h - 2][x] = "."
			g[h - 1][x] = "."
	var ox: int = pc["x"]
	var oy: int = pc["y"]
	var b := biome
	var chunk_rect := Rect2(ox * T, oy * T, w * T, h * T)
	pc["rect"] = chunk_rect
	bounds = chunk_rect if bounds.size == Vector2.ZERO else bounds.merge(chunk_rect)
	for y in h:
		for x in w:
			var c: String = g[y][x]
			var cell := Vector2i(ox + x, oy + y)
			var bgx := 4
			if c == "t": bgx = 6
			elif c == "w": bgx = 5
			if c != "#":
				bg.set_cell(cell, 0, Vector2i(bgx, b))
			var wpos := Vector2((ox + x) * T + T / 2.0, (oy + y + 1) * T)
			match c:
				"#":
					var top: bool = y == 0 or g[y - 1][x] != "#"
					tiles.set_cell(cell, 0, Vector2i(1 if top else 0, b))
				"=":
					tiles.set_cell(cell, 0, Vector2i(2, b))
				"^":
					tiles.set_cell(cell, 0, Vector2i(3, b))
					hazards.append(Rect2((ox + x) * T + 1, (oy + y) * T + 8, T - 2, 8))
				"P":
					spawn_point = wpos
				"e", "f", "a", "r":
					if rng.randf() < 0.8:
						var kind: String = {"e": "shambler", "f": "wisp", "a": "archer"}.get(c, "")
						if kind == "":
							kind = ["shambler", "wisp", "archer"][rng.randi_range(0, 2)]
						spawn_enemy(kind, wpos if kind != "wisp" else wpos - Vector2(0, 8))
				"c":
					_add_pickup("chest", wpos, {"loot": "any"})
				"k":
					_add_pickup("chest", wpos, {"loot": "skill"})
				"$":
					_add_pickup("cache", wpos - Vector2(0, 4), {})
				"+":
					_add_pickup("food", wpos - Vector2(0, 4), {})
				"X":
					var d = _add_pickup("door", wpos, {})
					if tpl["kind"] == "boss":
						d.active = false
						boss_door = d
				"B":
					boss = BossScript.new()
					boss.world = self
					boss.position = wpos
					entities.add_child(boss)
					enemies.append(boss)
	_add_collision(g, w, h, ox, oy)
	if tpl["kind"] == "boss":
		arena_rect = chunk_rect
		for y in range(12, 16):
			arena_seal_cells.append(Vector2i(ox, oy + y))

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
	if kind in ["chest", "item", "door"]:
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
	for c in arena_seal_cells:
		tiles.erase_cell(c)
	if is_instance_valid(_seal_body):
		_seal_body.queue_free()
	if boss_door:
		boss_door.active = true
		boss_door.queue_redraw()
		fx_burst(boss_door.global_position + Vector2(0, -16), Color(1, 0.8, 0.4), 24, 140)

# ------------------------------------------------------------------ player/camera
func _spawn_player() -> void:
	player = PlayerScript.new()
	player.world = self
	player.position = spawn_point
	if Game.debug_param == "boss" and arena_rect.size != Vector2.ZERO:
		player.position = arena_rect.position + Vector2(3 * T, 16 * T)
	entities.add_child(player)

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

var cur_chunk := {}

## Keeps the view inside the current room (plus the rooms it opens into), so the empty void
## around the staircase-shaped level never shows. Zooms in a little on very wide phones.
func _update_camera(delta: float) -> void:
	var vs := get_viewport_rect().size
	var z: float = max(1.0, max(vs.x / 500.0, vs.y / 284.0))
	camera.zoom = Vector2(z, z)
	var half := vs / (2.0 * z)
	var pp: Vector2 = player.global_position + Vector2(0, -8)
	for pc in layout:
		if pc["rect"].has_point(pp):
			cur_chunk = pc
			break
	var target: Vector2 = player.global_position + Vector2(player.facing * 28, -24)
	if not cur_chunk.is_empty():
		var r: Rect2 = cur_chunk["rect"]
		var i: int = cur_chunk["i"]
		var x0 := r.position.x
		var x1 := r.end.x
		var y0 := r.position.y
		var y1 := r.end.y
		if cur_chunk["L"] and i > 0: x0 = layout[i - 1]["rect"].position.x
		if cur_chunk["R"] and i < layout.size() - 1: x1 = layout[i + 1]["rect"].end.x
		if cur_chunk["U"] and i > 0: y0 = layout[i - 1]["rect"].position.y
		if cur_chunk["D"] and i < layout.size() - 1: y1 = layout[i + 1]["rect"].end.y
		target.x = (x0 + x1) / 2.0 if x1 - x0 <= half.x * 2.0 else clamp(target.x, x0 + half.x, x1 - half.x)
		target.y = (y0 + y1) / 2.0 if y1 - y0 <= half.y * 2.0 else clamp(target.y, y0 + half.y, y1 - half.y)
	camera.position = camera.position.lerp(target, 1.0 - exp(-7.0 * delta))

func add_shake(v: float) -> void:
	shake = max(shake, v)

func hitstop(dur := 0.045) -> void:
	Engine.time_scale = 0.05
	get_tree().create_timer(dur, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

var _seal_body: StaticBody2D

func _start_arena() -> void:
	arena_started = true
	for c in arena_seal_cells:
		tiles.set_cell(c, 0, Vector2i(0, biome))
	_seal_body = StaticBody2D.new()
	add_child(_seal_body)
	var c0: Vector2i = arena_seal_cells[0]
	_add_rect_shape(_seal_body, Rect2(c0.x * T, c0.y * T, T, 4 * T), false)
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
	# arena trigger
	if boss != null and not arena_started and player.global_position.x > arena_rect.position.x + 3.5 * T:
		_start_arena()
	# interaction focus
	focus = null
	var pr: Rect2 = player.hurt_rect()
	for it in interactables:
		if is_instance_valid(it) and it.can_interact() and it.interact_rect().intersects(pr):
			focus = it
			break
	if focus != null and Input.is_action_just_pressed("interact") and not player.dead:
		focus.interact()
	_dbg_t -= delta
	if _dbg_t <= 0.0 and Game.is_web:
		_dbg_t = 0.25
		Game.publish_debug({"scene": "world", "biome": biome, "x": snappedf(player.global_position.x, 0.1),
			"y": snappedf(player.global_position.y, 0.1), "hp": Game.run["hp"], "fps": Engine.get_frames_per_second(),
			"enemies": enemies.size(), "boss": is_instance_valid(boss), "vx": snappedf(player.velocity.x, 0.1)})

func interact_label() -> String:
	return focus.label() if focus != null and is_instance_valid(focus) else ""

func finish(kind: String) -> void:
	if ended:
		return
	ended = true
	Engine.time_scale = 1.0
	finished.emit(kind)
