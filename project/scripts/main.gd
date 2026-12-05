extends Node
## Screen flow: tap-to-start (audio unlock) -> title -> biome 1 -> Sanctum (spend embers) -> biome 2 + boss
## -> run summary. Also pause, and a headless --autotest mode used by tools/autotest.sh.

const WorldScript := preload("res://scripts/world.gd")
const HudScript := preload("res://scripts/hud.gd")
const TouchScript := preload("res://scripts/touch.gd")
const MapView := preload("res://scripts/map_view.gd")

var world = null
var ui: CanvasLayer
var hud: Control
var touch: Control
var menu: Control
var pause_menu: Control
var theme: Theme
var autotest := false
var at_t := 0.0
var at_stage := 0
var at_log_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = _make_theme()
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	hud = HudScript.new()
	hud.main = self
	hud.theme = theme
	hud.visible = false
	ui.add_child(hud)
	touch = TouchScript.new()
	touch.main = self
	touch.visible = false
	touch.process_mode = Node.PROCESS_MODE_PAUSABLE
	ui.add_child(touch)
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE   # empty during play: must not swallow taps on the HUD pause button
	menu.theme = theme
	ui.add_child(menu)
	autotest = "--autotest" in OS.get_cmdline_user_args()
	if autotest:
		print("[autotest] starting")
		await get_tree().process_frame
		Sfx.unlock()
		_run_autotest()
	elif Game.debug_enabled and Game.debug_level != "":
		await get_tree().process_frame
		Sfx.unlock()
		start_run()
	else:
		show_tap_to_start()

# ------------------------------------------------------------------ theme/helpers
func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 12
	var mk := func(bg: Color, border: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.border_color = border
		s.set_border_width_all(1)
		s.set_corner_radius_all(3)
		s.content_margin_left = 10
		s.content_margin_right = 10
		s.content_margin_top = 5
		s.content_margin_bottom = 5
		return s
	th.set_stylebox("normal", "Button", mk.call(Color(0.16, 0.09, 0.12, 0.95), Color(0.85, 0.5, 0.25)))
	th.set_stylebox("hover", "Button", mk.call(Color(0.28, 0.14, 0.14, 0.95), Color(1, 0.7, 0.35)))
	th.set_stylebox("pressed", "Button", mk.call(Color(0.55, 0.25, 0.12, 0.95), Color(1, 0.8, 0.4)))
	th.set_stylebox("focus", "Button", mk.call(Color(0, 0, 0, 0), Color(1, 0.9, 0.5)))
	th.set_stylebox("disabled", "Button", mk.call(Color(0.1, 0.08, 0.1, 0.8), Color(0.35, 0.3, 0.3)))
	th.set_color("font_color", "Button", Color(1, 0.92, 0.82))
	th.set_color("font_disabled_color", "Button", Color(0.5, 0.45, 0.45))
	th.set_color("font_color", "Label", Color(1, 0.92, 0.82))
	th.set_constant("separation", "VBoxContainer", 6)
	th.set_constant("separation", "HBoxContainer", 8)
	return th

func _clear_menu() -> void:
	for c in menu.get_children():
		c.queue_free()

func _panel() -> VBoxContainer:
	var bgc := ColorRect.new()
	bgc.color = Color(0.06, 0.03, 0.06, 0.88)
	bgc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(bgc)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(cc)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(v)
	return v

func _label(parent: Control, text: String, fs := 12, col := Color(1, 0.92, 0.82)) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l

func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170, 26)
	b.pressed.connect(func():
		Sfx.play("select", 0.0)
		cb.call())
	parent.add_child(b)
	return b

func _fmt_time(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]

## Lets the browser test harness find a button (viewport units + visible size).
func _publish_btn(scene: String, b: Button) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(b):
		return
	var r := b.get_global_rect()
	var vs := get_viewport().get_visible_rect().size
	Game.publish_debug({"scene": scene, "btn": [r.position.x, r.position.y, r.size.x, r.size.y], "vs": [vs.x, vs.y]})

# ------------------------------------------------------------------ screens
func show_tap_to_start() -> void:
	_clear_menu()
	var v := _panel()
	_label(v, "CINDERDEEP", 30, Color(1, 0.65, 0.3))
	_label(v, "a roguelite of ember and ash", 11, Color(0.85, 0.75, 0.7))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16)
	v.add_child(spacer)
	var b := _button(v, "Tap to begin", func():
		Sfx.unlock()
		show_title())
	b.grab_focus()
	_publish_btn("tap", b)

func show_title() -> void:
	_free_world()
	hud.visible = false
	touch.visible = false
	Sfx.play_music("title")
	RenderingServer.set_default_clear_color(Color(0.078, 0.047, 0.086))
	_clear_menu()
	var v := _panel()
	var tex := TextureRect.new()
	tex.texture = Art.tex("player_idle_0")
	tex.custom_minimum_size = Vector2(32, 48)
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.add_child(tex)
	_label(v, "CINDERDEEP", 26, Color(1, 0.65, 0.3))
	var first := _button(v, "Begin Run", start_run)
	_button(v, "Unlocks", show_unlocks)
	if Game.debug_enabled:
		_button(v, "Level select (debug)", show_level_select)
	var s := Game.save
	var stats := "Runs %d   Wins %d" % [int(s["runs"]), int(s["wins"])]
	if float(s["best_time"]) > 0.0:
		stats += "   Best %s" % _fmt_time(s["best_time"])
	_label(v, stats, 10, Color(0.8, 0.7, 0.65))
	_label(v, "Touch, keyboard (WASD/arrows, Space, J, K, L, I dash, Q, E, M map) or gamepad", 8, Color(0.6, 0.55, 0.55))
	first.grab_focus()
	_publish_btn("title", first)

func show_unlocks() -> void:
	_clear_menu()
	var v := _panel()
	_label(v, "Permanent Unlocks", 18, Color(1, 0.65, 0.3))
	_label(v, "Bought with embers at the Ember Sanctum between biomes.", 9, Color(0.8, 0.7, 0.65))
	for u in Game.UNLOCKS:
		var owned := Game.has_unlock(u["id"])
		_label(v, "%s %s - %s (%d embers)" % ["[x]" if owned else "[ ]", u["name"], u["desc"], u["cost"]], 10,
			Color(0.6, 1, 0.6) if owned else Color(0.9, 0.85, 0.8))
	var reset := _button(v, "Reset progress", func(): pass)
	reset.pressed.connect(func():
		if reset.text == "Reset progress":
			reset.text = "Tap again to confirm"
		else:
			Game.reset_save()
			show_unlocks())
	_button(v, "Back", show_title).grab_focus()

## Debug builds only: every LDtk level, grouped by slot. Picking one plays that single room ("solo").
func show_level_select() -> void:
	_clear_menu()
	var bgc := ColorRect.new()
	bgc.color = Color(0.06, 0.03, 0.06, 0.92)
	bgc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(bgc)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 16 + Game.safe["left"]
	sc.offset_right = -16 - Game.safe["right"]
	sc.offset_top = 8
	sc.offset_bottom = -8
	menu.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	_label(v, "LDtk levels (%d) - tap to play one room" % Game.ldtk.levels.size(), 12, Color(1, 0.65, 0.3))
	var grid := GridContainer.new()
	grid.columns = 3
	v.add_child(grid)
	for L in Game.ldtk.levels:
		var id: String = L["id"]
		var b := _button(grid, id, func():
			Game.debug_level = id
			Game.debug_solo = true
			start_run())
		b.custom_minimum_size = Vector2(140, 20)
		b.add_theme_font_size_override("font_size", 8)
	_button(v, "Back", show_title).grab_focus()

func start_run() -> void:
	Game.new_run()
	if Game.debug_param == "sanctum":
		Game.add_embers(45)
		show_sanctum()
		return
	if Game.debug_param in ["boss", "biome2"]:
		Game.run["biome"] = 1
		Game.run["skill"] = "bow"
	var opts := {}
	if Game.debug_enabled and Game.debug_level != "":
		var li: int = Game.ldtk.level_by_id(Game.debug_level)
		if li >= 0:
			Game.run["biome"] = maxi(0, Game.BIOME_IDS.find(Game.ldtk.levels[li]["biome"]))
			opts = {"level": Game.debug_level, "solo": Game.debug_solo}
		else:
			push_warning("no LDtk level '%s'" % Game.debug_level)
	start_biome(int(Game.run["biome"]), opts)

func announce_ability(a: String) -> void:
	var ab: Dictionary = Game.ABILITIES[a]
	hud.show_banner("%s found!  %s  (yours for every future run)" % [ab["name"], ab["desc"]])

func start_biome(b: int, opts: Dictionary = {}) -> void:
	_clear_menu()
	_free_world()
	get_tree().paused = false
	world = WorldScript.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	move_child(world, 0)
	world.setup(b, opts)
	world.finished.connect(_on_world_finished)
	hud.visible = true
	touch.visible = Game.touch_mode

func _free_world() -> void:
	if world != null:
		world.queue_free()
		world = null
	Engine.time_scale = 1.0

func _on_world_finished(kind: String) -> void:
	touch.release_all()
	match kind:
		"exit": show_sanctum()
		"died": end_run(false)
		"victory": end_run(true)

func show_sanctum() -> void:
	_free_world()
	hud.visible = false
	touch.visible = false
	RenderingServer.set_default_clear_color(Color(0.078, 0.047, 0.086))
	Game.publish_debug({"scene": "sanctum", "embers": Game.run["embers"]})
	_clear_menu()
	var v := _panel()
	_label(v, "The Ember Sanctum", 20, Color(1, 0.65, 0.3))
	_label(v, "Your flasks are refilled. Embers you don't spend here are lost to the dark.", 9, Color(0.85, 0.75, 0.7))
	_label(v, "Embers: %d" % int(Game.run["embers"]), 14, Color(1, 0.75, 0.35))
	var first: Button = null
	for u in Game.UNLOCKS:
		var owned := Game.has_unlock(u["id"])
		var req_ok: bool = u["req"] == "" or Game.has_unlock(u["req"])
		if not req_ok:
			continue
		var b := _button(v, "%s - %s   %s" % [u["name"], u["desc"], "OWNED" if owned else "%d embers" % u["cost"]],
			func(): _buy(u))
		b.custom_minimum_size = Vector2(320, 22)
		b.add_theme_font_size_override("font_size", 10)
		b.disabled = owned or int(Game.run["embers"]) < int(u["cost"])
		if first == null and not b.disabled:
			first = b
	var go := _button(v, "Descend to the Ember Ramparts", func():
		Game.run["embers"] = 0
		Game.run["flasks"] = Game.run["max_flasks"]
		Game.run["biome"] = 1
		start_biome(1, {"arrive": Game.run.get("arrive", {})}))
	(first if first != null else go).grab_focus()

func _buy(u: Dictionary) -> void:
	if int(Game.run["embers"]) < int(u["cost"]) or Game.has_unlock(u["id"]):
		return
	Game.run["embers"] = int(Game.run["embers"]) - int(u["cost"])
	Game.run["spent"] = int(Game.run["spent"]) + int(u["cost"])
	Game.save["unlocks"][u["id"]] = true
	Game.write_save()
	# unlocks also take effect right away for the rest of this run
	if u["id"] in ["flask2", "flask3"]:
		Game.run["max_flasks"] = int(Game.run["max_flasks"]) + 1
	elif u["id"] == "vitality":
		Game.run["max_hp"] = float(Game.run["max_hp"]) + 25.0
		Game.run["hp"] = float(Game.run["hp"]) + 25.0
	Sfx.play("door")
	show_sanctum()

func end_run(victory: bool) -> void:
	var biome_reached := int(Game.run["biome"])
	_free_world()
	get_tree().paused = false
	_remove_pause()
	hud.visible = false
	touch.visible = false
	var s := Game.save
	s["total_kills"] = int(s["total_kills"]) + int(Game.run["kills"])
	if victory:
		s["wins"] = int(s["wins"]) + 1
		if float(s["best_time"]) <= 0.0 or float(Game.run["time"]) < float(s["best_time"]):
			s["best_time"] = Game.run["time"]
	Game.write_save()
	Sfx.play_music("title")
	Game.publish_debug({"scene": "summary", "victory": victory})
	_clear_menu()
	var v := _panel()
	if victory:
		_label(v, "THE WARDEN IS EXTINGUISHED", 18, Color(1, 0.8, 0.4))
		_label(v, "You escaped the Ember Ramparts.", 11)
	else:
		_label(v, "YOU FELL", 24, Color(1, 0.4, 0.35))
		_label(v, "Lost in the %s. The run begins anew." % Game.BIOMES[biome_reached]["name"], 11)
	_label(v, "Time %s    Kills %d    Embers found %d    Spent %d" % [_fmt_time(Game.run["time"]), int(Game.run["kills"]),
		int(Game.run["embers_total"]), int(Game.run["spent"])], 10, Color(0.9, 0.8, 0.7))
	_label(v, "Weapon: %s    Skill: %s" % [Game.WEAPONS[Game.run["weapon"]]["name"],
		Game.SKILLS[Game.run["skill"]]["name"] if Game.run["skill"] != "" else "none"], 10, Color(0.8, 0.75, 0.7))
	_button(v, "New Run", start_run).grab_focus()
	_button(v, "Title", show_title)

# ------------------------------------------------------------------ pause
func toggle_pause() -> void:
	if world == null:
		return
	if get_tree().paused:
		get_tree().paused = false
		_remove_pause()
		return
	touch.release_all()
	get_tree().paused = true
	pause_menu = Control.new()
	pause_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.theme = theme
	ui.add_child(pause_menu)
	var bgc := ColorRect.new()
	bgc.color = Color(0, 0, 0, 0.6)
	bgc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.add_child(bgc)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.add_child(cc)
	var v := VBoxContainer.new()
	cc.add_child(v)
	_label(v, "Paused - %s" % Game.BIOMES[world.biome]["name"], 16, Color(1, 0.65, 0.3))
	var mv := MapView.new()
	mv.main = self
	mv.big = true
	var vs := get_viewport().get_visible_rect().size
	mv.custom_minimum_size = Vector2(min(420.0, vs.x - 60.0 - Game.safe["left"] - Game.safe["right"]), min(150.0, vs.y - 120.0))
	v.add_child(mv)
	_button(v, "Resume", toggle_pause).grab_focus()
	_button(v, "Abandon run", func(): end_run(false))
	Game.publish_debug({"scene": "paused"})

func _remove_pause() -> void:
	if pause_menu != null:
		pause_menu.queue_free()
		pause_menu = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and world != null and not get_tree().paused and not autotest:
		toggle_pause()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("map"):
		toggle_pause()
	if not Sfx.unlocked and (event is InputEventKey or event is InputEventScreenTouch or event is InputEventMouseButton):
		Sfx.unlock()

# ------------------------------------------------------------------ headless self-test (--autotest)
## Scripted playthrough of the whole GridVania run with real inputs where it matters:
## Crypt (passage door, Cinder Claws pickup, wall-jump climb to the exit) -> Sanctum -> Ramparts (Ember Dash
## pickup, ladder climb, dash through a Breakable gate) -> Cinder Warden -> Victory door. Exit code 1 on failure.
var at_fail := 0
var _at_log_t := 0.0

func _at(cond: bool, what: String) -> void:
	print("[autotest] %s %s" % ["PASS" if cond else "FAIL", what])
	if not cond:
		at_fail += 1

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, true).timeout

func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)

func _p():
	return world.player if world != null and is_instance_valid(world.player) else null

func _find_pickup(kind: String, key: String = "", val: String = ""):
	for it in world.interactables:
		if is_instance_valid(it) and it.kind == kind and (key == "" or str(it.data.get(key, "")) == val):
			return it
	return null

func _room_rect(slot: String) -> Rect2:
	for rm in world.rooms:
		if rm["slot"] == slot:
			return rm["rect"]
	return Rect2()

func _process(delta: float) -> void:
	if not autotest:
		return
	var p = _p()
	if p:
		p.iframes = max(p.iframes, 0.25)    # the test is about navigation, not combat
		Game.run["hp"] = max(float(Game.run["hp"]), 40.0)
	_at_log_t -= delta
	if _at_log_t <= 0.0 and p:
		_at_log_t = 2.0
		print("[autotest]   biome=%d room=%s pos=(%.0f,%.0f) hp=%.0f enemies=%d visited=%d abilities=%s" % [world.biome,
			world.rooms[world.cur_room]["id"] if world.cur_room >= 0 else "?", p.global_position.x, p.global_position.y,
			Game.run["hp"], world.enemies.size(), Game.run["visited"].size(), Game.save["abilities"].keys()])

func _find_shaft() -> int:
	var li: int = world.chosen["C7"]
	for x in range(1, int(Game.ldtk.levels[li]["cw"]) - 3):
		var ok := true
		for y in range(6, 13):
			if Game.ldtk.cell(li, x - 1, y) != 1 or Game.ldtk.cell(li, x + 3, y) != 1 or Game.ldtk.cell(li, x, y) != 0 or Game.ldtk.cell(li, x + 2, y) != 0:
				ok = false
				break
		if ok:
			return x
	return -1

## Teleport to the bottom of the C7 shaft and spam wall-jumps for a few seconds. Returns the highest y reached.
func _climb_attempt(sx: int, tries: int) -> float:
	var c7: Rect2 = _room_rect("C7")
	var p = _p()
	world.teleport(c7.position + Vector2((sx + 1.5) * 16, 16 * 16))
	await _wait(0.3)
	var best_y: float = p.global_position.y
	var dir := 1
	for i in tries:
		if p.wall_dir != 0:
			dir = -p.wall_dir
		Input.action_press("move_right" if dir < 0 else "move_left")   # lean into the wall we will hit
		await _tap("jump")
		await _wait(0.16)
		Input.action_release("move_right")
		Input.action_release("move_left")
		best_y = min(best_y, p.global_position.y)
		if p.global_position.y < c7.position.y + 5 * 16:
			break
	return best_y

func _run_autotest() -> void:
	var t0 := Time.get_ticks_msec()
	Game.save["abilities"] = {}          # fresh character: no abilities yet
	_at(Game.ldtk.ok and Game.ldtk.levels.size() >= 24, "LDtk loaded: %d levels, %d slots" % [Game.ldtk.levels.size(), Game.ldtk.slots.size()])
	start_run()
	await _wait(0.5)
	_at(world.rooms.size() == 7, "Crypt assembled from %d slots: %s" % [world.rooms.size(), ", ".join(world.rooms.map(func(r): return r["id"]))])
	_at(world.cur_room >= 0 and world.rooms[world.cur_room]["slot"] == "C1", "spawned at PlayerStart in C1")
	# -- no claws yet: wall-jump must not work
	_at(not Game.has_ability("WallJump"), "starts without Cinder Claws")
	var sx := _find_shaft()
	var c7: Rect2 = _room_rect("C7")
	_at(sx > 0, "found the wall-jump shaft in %s at column %d" % [world.rooms[world.room_at(c7.get_center())]["id"], sx])
	var y_noclaws: float = await _climb_attempt(sx, 12)
	_at(y_noclaws > c7.position.y + 5 * 16, "without Claws the shaft cannot be climbed (best y=%.0f, ledge %.0f)" % [y_noclaws, c7.position.y + 80])
	# -- passage door C1 -> C7
	var lift = _find_pickup("door", "door_id", "lift")
	world.teleport(lift.position + Vector2(-4, 0))
	await _wait(0.3)
	await _tap("interact")
	await _wait(0.3)
	_at(world.rooms[world.cur_room]["slot"] == "C7", "passage door (EntityRef) C1 -> C7, now in %s" % world.rooms[world.cur_room]["id"])
	# -- walk into C4 and take the Claws (real walk over the last bit)
	var shrine = _find_pickup("ability", "ability", "WallJump")
	world.teleport(shrine.position + Vector2(-40, -4))
	Input.action_press("move_right")
	var ok_reach := false
	for i in 120:
		await get_tree().physics_frame
		if world.focus == shrine:
			ok_reach = true
			break
		if i % 20 == 10:
			await _tap("jump")
	Input.action_release("move_right")
	await _tap("interact")
	await _wait(0.2)
	_at(ok_reach and Game.has_ability("WallJump"), "picked up Cinder Claws in %s (saved: %s)" % [world.rooms[world.cur_room]["id"], Game.save["abilities"].keys()])
	var p = _p()
	var best_y: float = await _climb_attempt(sx, 40)
	var ledge_y := c7.position.y + 5 * 16
	_at(best_y < ledge_y, "wall-jump climb: reached y=%.0f (ledge at %.0f, floor at %.0f)" % [best_y, ledge_y, c7.position.y + 256])
	# step onto the ledge and walk to the exit door
	var exit_door = _find_pickup("door", "kind", "BiomeExit")
	if best_y < ledge_y:
		var toward := "move_left" if exit_door.position.x < p.global_position.x else "move_right"
		Input.action_press(toward)
		Input.action_press("jump")
		for i in 240:
			await get_tree().physics_frame
			if world.focus == exit_door:
				break
		Input.action_release(toward)
		Input.action_release("jump")
	else:
		world.teleport(exit_door.position)
		await _wait(0.2)
	_at(world.focus == exit_door, "standing at the BiomeExit door")
	await _tap("interact")
	await _wait(0.4)
	_at(world == null and Game.run["arrive"].get("slot", "") == "R1", "BiomeExit -> Sanctum, arrival target %s" % Game.run["arrive"])
	Game.add_embers(40)
	_buy(Game.UNLOCKS[0])
	Game.run["embers"] = 0
	Game.run["biome"] = 1
	start_biome(1, {"arrive": Game.run["arrive"]})
	await _wait(0.5)
	_at(world.rooms.size() == 8 and world.rooms[world.cur_room]["slot"] == "R1", "Ramparts: %d slots, spawned at the Arrival door in %s" % [world.rooms.size(), world.rooms[world.cur_room]["id"]])
	# -- Ember Dash
	var dshrine = _find_pickup("ability", "ability", "Dash")
	world.teleport(dshrine.position + Vector2(-6, 0))
	await _wait(0.3)
	await _tap("interact")
	await _wait(0.2)
	_at(Game.has_ability("Dash"), "picked up Ember Dash in %s" % world.rooms[world.cur_room]["id"])
	# -- ladder: R6 floor -> up the ladder into R8
	var r6: Rect2 = _room_rect("R6")
	p = _p()
	world.teleport(r6.position + Vector2(15.5 * 16, 16 * 16))
	await _wait(0.3)
	Input.action_press("move_up")
	for i in 300:
		await get_tree().physics_frame
		if p.global_position.y < r6.position.y - 24:
			break
	Input.action_release("move_up")
	_at(p.global_position.y < r6.position.y - 24, "climbed the ladder R6 -> %s (y=%.0f, R6 top=%.0f)" % [world.rooms[world.cur_room]["id"], p.global_position.y, r6.position.y])
	# -- dash through the Breakable gate at the R5 -> R6 door
	var gate = null
	for g in world.gates:
		if is_instance_valid(g) and r6.has_point(g.rect.get_center()):
			gate = g
	var r5: Rect2 = _room_rect("R5")
	world.teleport(Vector2(r5.end.x - 20, r5.position.y + 16 * 16))
	await _wait(0.4)
	_at(gate != null and gate.solid, "R6 Breakable gate is closed")
	Input.action_press("move_right")
	for i in 30:
		await get_tree().physics_frame
	var blocked_x: float = p.global_position.x
	_at(blocked_x < gate.rect.position.x, "walking right is blocked by the gate (x=%.0f, gate at %.0f)" % [blocked_x, gate.rect.position.x])
	await _tap("dash")
	for i in 90:
		await get_tree().physics_frame
	Input.action_release("move_right")
	_at(not is_instance_valid(gate) or not gate.solid, "Ember Dash smashed the gate")
	_at(p.global_position.x > r6.position.x + 4 * 16, "crossed into R6 (x=%.0f)" % p.global_position.x)
	# -- boss
	var ar: Rect2 = world.arena_rect
	world.teleport(Vector2(ar.position.x + 2 * 16, ar.position.y + 15 * 16 - 1))
	Input.action_press("move_right")
	for i in 120:
		await get_tree().physics_frame
		if world.arena_started:
			break
	Input.action_release("move_right")
	_at(world.arena_started, "boss arena sealed, Warden awake")
	_at(is_instance_valid(world.boss_door) and not world.boss_door.active, "Victory door locked while the Warden lives")
	await _wait(3.0)
	var hits := 0
	while is_instance_valid(world.boss) and hits < 200:
		world.boss.take_hit(40, 1)
		hits += 1
		await _wait(0.05)
	await _wait(0.5)
	_at(world.boss == null and world.boss_door.active, "Warden defeated, Victory door open")
	world.teleport(world.boss_door.position)
	await _wait(0.3)
	var visited: int = Game.run["visited"].size()
	await _tap("interact")
	await _wait(0.4)
	_at(world == null, "Victory door -> run summary")
	_at(visited >= 8, "map: %d rooms visited this run" % visited)
	_at(int(Game.save["wins"]) >= 1 and Game.save["abilities"].has("Dash"), "save: wins=%d abilities=%s (persist)" % [int(Game.save["wins"]), Game.save["abilities"].keys()])
	print("[autotest] variants this run: ", JSON.stringify(Game.run["variants"]))
	print("[autotest] %s in %.1fs (%d failures)" % ["ALL PASSED" if at_fail == 0 else "FAILED", (Time.get_ticks_msec() - t0) / 1000.0, at_fail])
	print("[autotest] DONE")
	get_tree().quit(1 if at_fail else 0)
