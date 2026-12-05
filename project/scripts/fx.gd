extends Node2D
## Floating combat text.
var text := ""
var color := Color.WHITE
var t := 0.0

func _ready() -> void:
	z_index = 10

func _process(delta: float) -> void:
	t += delta
	position.y -= 28.0 * delta
	if t > 0.7:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var f := ThemeDB.fallback_font
	var a := clampf(1.4 - t * 2.0, 0.0, 1.0)
	draw_string_outline(f, Vector2(-12, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 24, 9, 3, Color(0, 0, 0, a))
	draw_string(f, Vector2(-12, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 24, 9, Color(color.r, color.g, color.b, a))
