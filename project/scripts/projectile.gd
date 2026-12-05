extends Node2D
## Arrows, firebombs, boss fireballs and floor shockwaves.

var world
var kind := "arrow"
var team := "player"
var vel := Vector2.ZERO
var grav := 0.0
var dmg := 10.0
var radius := 0.0
var life := 2.5
var size := Vector2(10, 4)
var tex: Texture2D
var spin := 0.0

func setup(d: Dictionary) -> void:
	kind = d.get("kind", "arrow")
	team = d.get("team", "player")
	position = d.get("pos", Vector2.ZERO)
	vel = d.get("vel", Vector2.ZERO)
	grav = d.get("grav", 0.0)
	dmg = d.get("dmg", 10.0)
	radius = d.get("radius", 0.0)
	match kind:
		"arrow": tex = Art.tex("icon_arrow"); size = Vector2(12, 4); life = 1.6
		"bomb": tex = Art.tex("icon_firebomb"); size = Vector2(8, 8); life = 2.0
		"fireball": tex = Art.tex("icon_fireball"); size = Vector2(8, 8); life = 4.0
		"shockwave": size = Vector2(14, 14); life = 1.8
	z_index = 3

func _rect() -> Rect2:
	return Rect2(global_position - size / 2.0, size)

func _physics_process(delta: float) -> void:
	var prev := global_position
	vel.y += grav * delta
	position += vel * delta
	spin += delta * 12.0
	life -= delta
	var space := get_world_2d().direct_space_state
	var mask := 1
	var q := PhysicsRayQueryParameters2D.create(prev, global_position + vel.normalized() * 3.0, mask)
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and kind != "fireball":
		_impact()
		return
	if kind == "fireball" and not hit.is_empty() and life < 3.7:
		_impact()
		return
	if team == "player":
		for e in world.enemies:
			if is_instance_valid(e) and _rect().intersects(e.hurt_rect()):
				if kind == "bomb":
					_impact()
				else:
					e.take_hit(dmg, 1 if vel.x > 0 else -1)
					queue_free()
				return
	else:
		var p = world.player
		if is_instance_valid(p) and not p.dead and _rect().intersects(p.hurt_rect()):
			p.take_damage(dmg, global_position.x - sign(vel.x))
			if kind != "shockwave":
				queue_free()
			return
	if life <= 0.0:
		_impact()
		return
	queue_redraw()

func _impact() -> void:
	if kind == "bomb":
		Sfx.play("explode")
		world.add_shake(4)
		world.fx_burst(global_position, Color(1, 0.55, 0.15), 24, 150)
		for e in world.enemies.duplicate():
			if is_instance_valid(e) and e.hurt_rect().get_center().distance_to(global_position) < radius:
				e.take_hit(dmg, 1 if e.global_position.x > global_position.x else -1)
	elif kind == "fireball":
		world.fx_burst(global_position, Color(1, 0.5, 0.2), 6, 60)
	else:
		world.fx_burst(global_position, Color(0.9, 0.9, 0.8), 3, 40)
	queue_free()

func _draw() -> void:
	match kind:
		"shockwave":
			var k := 0.6 + 0.4 * sin(spin * 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-7, 7), Vector2(-3, -7), Vector2(0, -2), Vector2(3, -9), Vector2(7, 7)]),
				Color(1, 0.5 * k + 0.2, 0.15, 0.9))
		"bomb":
			draw_set_transform(Vector2.ZERO, spin, Vector2.ONE)
			draw_texture(tex, Vector2(-8, -8))
		"fireball":
			draw_circle(Vector2.ZERO, 6.0, Color(1, 0.4, 0.1, 0.35))
			draw_texture(tex, Vector2(-5, -5))
		_:
			draw_set_transform(Vector2.ZERO, vel.angle(), Vector2.ONE)
			draw_texture(tex, Vector2(-7, -2.5), Color(1, 0.7, 0.7) if team == "enemy" else Color.WHITE)
