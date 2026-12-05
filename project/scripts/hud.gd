extends Control
## In-run HUD: health, flasks, embers, weapon/skill (with cooldown), biome + timer, boss bar, interact prompt.

const MapView := preload("res://scripts/map_view.gd")
var main
var pause_btn: Button
var minimap: Control
var banner := ""
var banner_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_btn = Button.new()
	pause_btn.icon = Art.tex("icon_pause")
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.custom_minimum_size = Vector2(26, 26)
	pause_btn.flat = false
	pause_btn.pressed.connect(func(): main.toggle_pause())
	add_child(pause_btn)
	minimap = MapView.new()
	minimap.main = main
	add_child(minimap)

func show_banner(text: String) -> void:
	banner = text
	banner_t = 3.5

func _process(d: float) -> void:
	banner_t = max(0.0, banner_t - d)
	if visible:
		pause_btn.position = Vector2(size.x - 32 - Game.safe["right"], 6 + Game.safe["top"])
		if main.world != null:
			var ms: Vector2 = minimap.map_size(main.world)
			minimap.size = ms
			minimap.position = Vector2(size.x - 40.0 - Game.safe["right"] - ms.x, 34 + Game.safe["top"])
		queue_redraw()

func _txt(pos: Vector2, s: String, fs := 10, col := Color(1, 0.93, 0.85), align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var f := ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, fs, 3, Color(0, 0, 0, 0.8))
	draw_string(f, pos, s, align, w, fs, col)

func _draw() -> void:
	var w = main.world
	if w == null or Game.run.is_empty():
		return
	var x0: float = 8.0 + Game.safe["left"]
	var y0: float = 8.0 + Game.safe["top"]
	var hp: float = Game.run["hp"]
	var mhp: float = Game.run["max_hp"]
	draw_rect(Rect2(x0 - 1, y0 - 1, 112, 10), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(x0, y0, 110 * hp / mhp, 8), Color(0.85, 0.2, 0.25))
	draw_rect(Rect2(x0, y0, 110 * hp / mhp, 2), Color(1, 0.5, 0.5))
	_txt(Vector2(x0 + 3, y0 + 7.5), "%d / %d" % [int(hp), int(mhp)], 8)
	var fx := x0 + 116
	for i in int(Game.run["max_flasks"]):
		draw_texture(Art.tex("icon_flask"), Vector2(fx + i * 13, y0 - 4), Color.WHITE if i < int(Game.run["flasks"]) else Color(0.3, 0.3, 0.3, 0.7))
	# embers
	draw_texture(Art.tex("icon_ember"), Vector2(x0 - 2, y0 + 12))
	_txt(Vector2(x0 + 15, y0 + 24), str(Game.run["embers"]), 11, Color(1, 0.75, 0.35))
	# weapon + skill slots
	var sx := x0 + 50
	_slot(Vector2(sx, y0 + 12), Game.WEAPONS[Game.run["weapon"]]["icon"], 0.0)
	var sk: String = Game.run["skill"]
	if sk != "":
		var cd: float = 0.0
		if is_instance_valid(w.player):
			cd = w.player.skill_cd / float(Game.SKILLS[sk]["cooldown"])
		_slot(Vector2(sx + 22, y0 + 12), Game.SKILLS[sk]["icon"], cd)
	else:
		_slot(Vector2(sx + 22, y0 + 12), "", 0.0)
	# abilities found (persist between runs)
	var ax := sx + 48
	for a in Game.ABILITIES:
		var have := Game.has_ability(a)
		var col: Color = Game.ABILITIES[a]["color"]
		var c := Vector2(ax + 6, y0 + 22)
		draw_circle(c, 6.0, Color(0, 0, 0, 0.6))
		draw_arc(c, 6.0, 0, TAU, 16, col if have else Color(0.4, 0.4, 0.4, 0.6), 1.0)
		if have:
			if a == "WallJump":
				for i in 3: draw_line(c + Vector2(-3 + i * 3, -3), c + Vector2(-4 + i * 3, 3), col, 1.0)
			else:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-3, -3), c + Vector2(4, 0), c + Vector2(-3, 3)]), col)
		ax += 15
	# room name
	if w.cur_room >= 0:
		_txt(Vector2(0, size.y - 6 - Game.safe["bottom"]), w.rooms[w.cur_room]["name"], 8, Color(0.85, 0.8, 0.75, 0.7), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if banner_t > 0.0:
		var a: float = clamp(banner_t, 0.0, 1.0)
		draw_rect(Rect2(0, size.y * 0.18, size.x, 30), Color(0.05, 0.03, 0.05, 0.75 * a))
		_txt(Vector2(0, size.y * 0.18 + 19), banner, 12, Color(1, 0.85, 0.5, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	# biome + time
	var t: float = Game.run["time"]
	var rx: float = size.x - 40.0 - Game.safe["right"]
	_txt(Vector2(rx - 200, y0 + 8), Game.BIOMES[w.biome]["name"], 10, Color(0.9, 0.85, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 200)
	_txt(Vector2(rx - 200, y0 + 20), "%d:%02d" % [int(t) / 60, int(t) % 60], 9, Color(0.75, 0.7, 0.65), HORIZONTAL_ALIGNMENT_RIGHT, 200)
	# boss bar
	if is_instance_valid(w.boss) and w.arena_started:
		var bw := 200.0
		var bx := size.x / 2.0 - bw / 2.0
		var by := y0 + 34
		draw_rect(Rect2(bx - 1, by - 1, bw + 2, 8), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(bx, by, bw * max(0.0, w.boss.hp) / w.boss.max_hp, 6), Color(1, 0.45, 0.15))
		_txt(Vector2(0, by + 17), w.boss.display_name, 9, Color(1, 0.8, 0.6), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	# interact prompt
	var lab: String = w.interact_label()
	if lab != "":
		var hint := "  [USE]" if Game.touch_mode else "  [E / Y]"
		var f := ThemeDB.fallback_font
		var tw := f.get_string_size(lab + hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var py := size.y * 0.30
		draw_rect(Rect2(size.x / 2 - tw / 2 - 6, py - 11, tw + 12, 16), Color(0.08, 0.05, 0.08, 0.85))
		_txt(Vector2(0, py), lab + hint, 10, Color(1, 0.9, 0.6), HORIZONTAL_ALIGNMENT_CENTER, size.x)

func _slot(p: Vector2, icon: String, cd: float) -> void:
	draw_rect(Rect2(p, Vector2(20, 20)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(p, Vector2(20, 20)), Color(1, 0.6, 0.25, 0.8), false, 1.0)
	if icon != "":
		draw_texture(Art.tex(icon), p + Vector2(2, 2))
	if cd > 0.0:
		draw_rect(Rect2(p.x, p.y + 20 * (1.0 - cd), 20, 20 * cd), Color(0, 0, 0, 0.65))
