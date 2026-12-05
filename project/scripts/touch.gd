extends Control
## Multitouch on-screen controls: floating virtual stick (left), action buttons (right).
## Presses real InputMap actions, so gameplay code doesn't care whether input is touch, keys or a pad.

var main
var buttons: Array = []
var stick_idx := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
const STICK_R := 34.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for d in [["attack", "ATK", 22.0], ["jump", "JUMP", 20.0], ["roll", "ROLL", 16.0], ["skill", "SKILL", 16.0],
			["heal", "HEAL", 13.0], ["interact", "USE", 14.0], ["dash", "DASH", 15.0]]:
		buttons.append({"action": d[0], "label": d[1], "r": d[2], "c": Vector2.ZERO, "idx": -1})

func _layout() -> void:
	var base := Vector2(size.x - 12.0 - Game.safe["right"], size.y - 12.0 - Game.safe["bottom"])
	var offs := {"attack": Vector2(-30, -32), "jump": Vector2(-82, -20), "roll": Vector2(-28, -86),
		"skill": Vector2(-76, -72), "heal": Vector2(-126, -18), "interact": Vector2(-122, -60), "dash": Vector2(-24, -134)}
	for b in buttons:
		b["c"] = base + offs[b["action"]]

func _default_stick() -> Vector2:
	return Vector2(58.0 + Game.safe["left"], size.y - 58.0 - Game.safe["bottom"])

func _btn_at(p: Vector2) -> Variant:
	for b in buttons:
		if b["action"] == "interact" and not _use_visible():
			continue
		if b["action"] == "dash" and not Game.has_ability("Dash"):
			continue
		if p.distance_to(b["c"]) <= b["r"] + 8.0:
			return b
	return null

func _use_visible() -> bool:
	return main != null and main.world != null and main.world.focus != null

func release_all() -> void:
	for b in buttons:
		if b["idx"] != -1:
			Input.action_release(b["action"])
			b["idx"] = -1
	stick_idx = -1
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not Game.touch_mode:
			Game.touch_mode = true
			if main and main.world:
				visible = true
		if not visible or get_tree().paused:
			return
		_layout()
		var e := event as InputEventScreenTouch
		if e.pressed:
			var b = _btn_at(e.position)
			if b != null:
				b["idx"] = e.index
				Input.action_press(b["action"])
			elif e.position.x < size.x * 0.5 and e.position.y > size.y * 0.25 and stick_idx == -1:
				stick_idx = e.index
				stick_origin = e.position
				stick_pos = e.position
				_apply_stick()
		else:
			for b in buttons:
				if b["idx"] == e.index:
					b["idx"] = -1
					Input.action_release(b["action"])
			if e.index == stick_idx:
				stick_idx = -1
				_apply_stick()
		queue_redraw()
	elif event is InputEventScreenDrag and visible:
		var e := event as InputEventScreenDrag
		if e.index == stick_idx:
			stick_pos = e.position
			_apply_stick()
		else:
			# slide a finger from one button to another (e.g. attack -> jump)
			var over = _btn_at(e.position)
			for b in buttons:
				if b["idx"] == e.index and over != null and over != b and over["idx"] == -1:
					b["idx"] = -1
					Input.action_release(b["action"])
					over["idx"] = e.index
					Input.action_press(over["action"])
		queue_redraw()

func _apply_stick() -> void:
	var v := Vector2.ZERO
	if stick_idx != -1:
		v = (stick_pos - stick_origin) / STICK_R
		if v.length() > 1.0:
			# drag the floating origin along so the stick never "sticks" at the rim
			stick_origin = stick_pos - v.normalized() * STICK_R
			v = v.normalized()
	_set_axis("move_right", "move_left", v.x)
	_set_axis("move_down", "move_up", v.y, 0.6)

func _set_axis(pos_a: String, neg_a: String, val: float, dz := 0.25) -> void:
	if val > dz:
		Input.action_press(pos_a, clampf(val * 1.3, 0.0, 1.0))
		Input.action_release(neg_a)
	elif val < -dz:
		Input.action_press(neg_a, clampf(-val * 1.3, 0.0, 1.0))
		Input.action_release(pos_a)
	else:
		Input.action_release(pos_a)
		Input.action_release(neg_a)

func _process(_d: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	_layout()
	var f := ThemeDB.fallback_font
	var o := stick_origin if stick_idx != -1 else _default_stick()
	var k := stick_pos if stick_idx != -1 else o
	draw_circle(o, STICK_R, Color(1, 1, 1, 0.08))
	draw_arc(o, STICK_R, 0, TAU, 32, Color(1, 0.8, 0.6, 0.35), 1.5)
	draw_circle(o + (k - o).limit_length(STICK_R), 13.0, Color(1, 0.75, 0.45, 0.45))
	for b in buttons:
		if b["action"] == "interact" and not _use_visible():
			continue
		if b["action"] == "dash" and not Game.has_ability("Dash"):
			continue
		var pressed: bool = b["idx"] != -1
		var c: Vector2 = b["c"]
		var r: float = b["r"]
		draw_circle(c, r, Color(1, 0.6, 0.25, 0.45) if pressed else Color(0.1, 0.06, 0.1, 0.45))
		draw_arc(c, r, 0, TAU, 28, Color(1, 0.75, 0.45, 0.7), 1.5)
		var icon := ""
		if not Game.run.is_empty():
			if b["action"] == "attack": icon = Game.WEAPONS[Game.run["weapon"]]["icon"]
			elif b["action"] == "skill" and Game.run["skill"] != "": icon = Game.SKILLS[Game.run["skill"]]["icon"]
			elif b["action"] == "heal": icon = "icon_flask"
		if icon != "":
			draw_texture(Art.tex(icon), c - Vector2(8, 11), Color(1, 1, 1, 0.85))
			draw_string(f, c + Vector2(-r, r * 0.55), b["label"], HORIZONTAL_ALIGNMENT_CENTER, r * 2, 7, Color(1, 0.95, 0.85, 0.8))
		else:
			draw_string(f, c + Vector2(-r, 3), b["label"], HORIZONTAL_ALIGNMENT_CENTER, r * 2, 9, Color(1, 0.95, 0.85, 0.9))
		if b["action"] == "skill" and main and main.world and is_instance_valid(main.world.player) and Game.run["skill"] != "":
			var cd: float = main.world.player.skill_cd / float(Game.SKILLS[Game.run["skill"]]["cooldown"])
			if cd > 0.0:
				draw_arc(c, r - 2, -PI / 2, -PI / 2 + TAU * cd, 24, Color(0, 0, 0, 0.6), 4.0)
		if b["action"] == "heal" and not Game.run.is_empty():
			draw_string(f, c + Vector2(r * 0.4, -r * 0.4), str(Game.run["flasks"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1))
