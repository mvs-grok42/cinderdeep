extends Node2D
## Tiny particle burst / ambient motes, drawn as pixel squares (cheaper and more predictable than
## CPUParticles2D on WebGL2).

var parts: Array = []
var color := Color.WHITE
var t := 0.0
var life := 0.5
var ambient := false
var area := Vector2(320, 180)

func burst(n: int, c: Color, speed: float) -> void:
	color = c
	for i in n:
		parts.append({"p": Vector2.ZERO, "v": Vector2.from_angle(randf() * TAU) * randf_range(speed * 0.35, speed) + Vector2(0, -speed * 0.3),
			"s": randf_range(1.5, 3.0)})

func motes(n: int, c: Color) -> void:
	ambient = true
	color = c
	for i in n:
		parts.append({"p": Vector2(randf_range(-area.x, area.x), randf_range(-area.y, area.y)),
			"v": Vector2(randf_range(-5, 5), randf_range(-14, -4)), "s": randf_range(1.0, 2.0), "ph": randf() * TAU})

func _process(delta: float) -> void:
	t += delta
	if ambient:
		for p in parts:
			p["p"] += (p["v"] + Vector2(sin(t + p["ph"]) * 4.0, 0)) * delta
			if p["p"].y < -area.y: p["p"].y = area.y
			if p["p"].x < -area.x: p["p"].x = area.x
			if p["p"].x > area.x: p["p"].x = -area.x
	else:
		for p in parts:
			p["v"].y += 320.0 * delta
			p["p"] += p["v"] * delta
		if t >= life:
			queue_free()
			return
	queue_redraw()

func _draw() -> void:
	var a := 1.0 if ambient else clampf(1.0 - t / life, 0.0, 1.0)
	for p in parts:
		var s: float = p["s"]
		var k := a
		if ambient:
			k = 0.5 + 0.5 * sin(t * 1.5 + p["ph"])
		draw_rect(Rect2(p["p"] - Vector2(s, s) / 2.0, Vector2(s, s)), Color(color.r, color.g, color.b, color.a * k))
