extends StaticBody2D
## AbilityGate from LDtk. Breakable: a cracked ember-stone wall, smashed by Ember Dash.
## Seal: a glyph barrier that dissolves as soon as you own the ability (Dead Cells rune-door style).

var world
var rect := Rect2()
var ability := "Dash"
var mode := "Breakable"
var biome_row := 0
var solid := true
var t := 0.0
var _shape: CollisionShape2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	position = rect.position
	_shape = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = rect.size
	_shape.shape = sh
	_shape.position = rect.size / 2.0
	add_child(_shape)
	z_index = 1
	refresh()

func refresh() -> void:
	if mode == "Seal" and Game.has_ability(ability) and solid:
		open(false)

func open(smashed: bool) -> void:
	if not solid:
		return
	solid = false
	_shape.set_deferred("disabled", true)
	if world:
		var c := rect.get_center()
		world.fx_burst(c, Color(1, 0.55, 0.2) if smashed else Color(0.6, 0.5, 1.0), 26, 160)
		world.add_shake(4.0 if smashed else 1.5)
	Sfx.play("enemy_die" if smashed else "door")
	Game.run["gates_opened"] = int(Game.run.get("gates_opened", 0)) + 1
	queue_redraw()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)

func smash() -> void:
	if mode == "Breakable" and solid:
		open(true)

func label() -> String:
	return ("Cracked wall - Ember Dash breaks it" if mode == "Breakable" else "Sealed by %s" % Game.ABILITIES.get(ability, {}).get("name", ability))

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var s := rect.size
	if mode == "Breakable":
		var base := Color(0.42, 0.24, 0.18) if biome_row == 1 else Color(0.30, 0.32, 0.42)
		draw_rect(Rect2(Vector2.ZERO, s), base)
		var rows := int(s.y / 8.0)
		for i in rows:
			var y := i * 8.0
			draw_line(Vector2(0, y), Vector2(s.x, y), base.darkened(0.35), 1.0)
			var off := 0.0 if i % 2 == 0 else s.x / 2.0
			draw_line(Vector2(off, y), Vector2(off, y + 8), base.darkened(0.35), 1.0)
		# glowing cracks hint at the dash
		var glow := 0.55 + 0.35 * sin(t * 3.0)
		var cc := Color(1, 0.55, 0.15, glow)
		draw_polyline(PackedVector2Array([Vector2(s.x * 0.3, 2), Vector2(s.x * 0.7, s.y * 0.3), Vector2(s.x * 0.25, s.y * 0.55),
			Vector2(s.x * 0.75, s.y * 0.8), Vector2(s.x * 0.4, s.y - 2)]), cc, 1.5)
		draw_rect(Rect2(Vector2.ZERO, s), Color(1, 0.6, 0.3, 0.5), false, 1.0)
	else:
		var a := 0.45 + 0.2 * sin(t * 2.0)
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.35, 0.25, 0.7, a))
		for i in int(s.y / 16.0):
			var c := Vector2(s.x / 2.0, 8 + i * 16)
			draw_arc(c, 5.0, 0, TAU, 12, Color(0.8, 0.7, 1.0, 0.8), 1.0)
			draw_line(c + Vector2(-3, 0), c + Vector2(3, 0), Color(0.8, 0.7, 1.0, 0.8), 1.0)
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.8, 0.7, 1.0, 0.8), false, 1.0)
