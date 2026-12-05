extends Node
## Screen flow: tap-to-start (audio unlock) -> title -> biome 1 -> Sanctum (spend embers) -> biome 2 + boss
## -> run summary. Also pause, and a headless --autotest mode used by tools/autotest.sh.

const WorldScript := preload("res://scripts/world.gd")
const HudScript := preload("res://scripts/hud.gd")
const TouchScript := preload("res://scripts/touch.gd")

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
	menu.theme = theme
	ui.add_child(menu)
	autotest = "--autotest" in OS.get_cmdline_user_args()
	if autotest:
		print("[autotest] starting")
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
	var s := Game.save
	var stats := "Runs %d   Wins %d" % [int(s["runs"]), int(s["wins"])]
	if float(s["best_time"]) > 0.0:
		stats += "   Best %s" % _fmt_time(s["best_time"])
	_label(v, stats, 10, Color(0.8, 0.7, 0.65))
	_label(v, "Touch, keyboard (WASD/arrows, Space, J, K, L, Q, E) or gamepad", 8, Color(0.6, 0.55, 0.55))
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

func start_run() -> void:
	Game.new_run()
	if Game.debug_param == "sanctum":
		Game.add_embers(45)
		show_sanctum()
		return
	if Game.debug_param in ["boss", "biome2"]:
		Game.run["biome"] = 1
		Game.run["skill"] = "bow"
	start_biome(int(Game.run["biome"]))

func start_biome(b: int) -> void:
	_clear_menu()
	_free_world()
	get_tree().paused = false
	world = WorldScript.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	move_child(world, 0)
	world.setup(b)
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
		start_biome(1))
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
	_label(v, "Paused", 20, Color(1, 0.65, 0.3))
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
	if event.is_action_pressed("pause"):
		toggle_pause()
	if not Sfx.unlocked and (event is InputEventKey or event is InputEventScreenTouch or event is InputEventMouseButton):
		Sfx.unlock()

# ------------------------------------------------------------------ headless self-test
func _process(delta: float) -> void:
	if not autotest:
		return
	at_t += delta
	at_log_t -= delta
	var p = world.player if world != null and is_instance_valid(world.player) else null
	if at_log_t <= 0.0:
		at_log_t = 1.0
		if p:
			print("[autotest] t=%.1f biome=%d pos=(%.0f,%.0f) hp=%.0f enemies=%d embers=%d weapon=%s skill=%s kills=%d" % [at_t,
				world.biome, p.global_position.x, p.global_position.y, Game.run["hp"], world.enemies.size(),
				Game.run["embers"], Game.run["weapon"], Game.run["skill"], Game.run["kills"]])
		else:
			print("[autotest] t=%.1f no world (menu)" % at_t)
	# scripted input: run right, jump, attack, roll, skill
	if p:
		p.iframes = max(p.iframes, 0.2) if at_stage < 2 else p.iframes
		Input.action_press("move_right")
		var phase := fmod(at_t, 1.0)
		if phase < 0.05: Input.action_press("jump")
		elif phase > 0.35: Input.action_release("jump")
		if fmod(at_t, 0.3) < delta * 1.5: Input.action_press("attack")
		else: Input.action_release("attack")
		if fmod(at_t, 2.3) < delta * 1.5: Input.action_press("roll")
		else: Input.action_release("roll")
		if fmod(at_t, 1.7) < delta * 1.5: Input.action_press("skill")
		else: Input.action_release("skill")
		if world.focus != null and fmod(at_t, 0.5) < delta * 1.5:
			print("[autotest] interact: ", world.interact_label())
			world.focus.interact()
	if at_stage == 0 and at_t > 15.0:
		at_stage = 1
		print("[autotest] forcing biome exit -> sanctum")
		Game.add_embers(40)
		if world: world.finish("exit")
	elif at_stage == 1 and at_t > 16.0:
		at_stage = 2
		print("[autotest] buying + descending")
		_buy(Game.UNLOCKS[0])
		Game.run["biome"] = 1
		start_biome(1)
		world.player.position = world.arena_rect.position + Vector2(5 * 16, 15 * 16)
	elif at_stage == 2 and at_t > 30.0:
		at_stage = 3
		print("[autotest] boss alive=%s hp=%s arena_started=%s" % [is_instance_valid(world.boss) if world else false,
			world.boss.hp if world and is_instance_valid(world.boss) else -1, world.arena_started if world else false])
		if world and is_instance_valid(world.boss):
			world.boss.take_hit(9999, 1)
	elif at_stage == 3 and at_t > 32.0:
		at_stage = 4
		print("[autotest] door active=%s" % (world.boss_door.active if world and world.boss_door else "n/a"))
		if world: world.finish("victory")
	elif at_stage == 4 and at_t > 33.0:
		print("[autotest] save=", JSON.stringify(Game.save))
		print("[autotest] DONE")
		get_tree().quit()
