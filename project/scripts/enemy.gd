extends CharacterBody2D
## Regular enemies: "shambler" (melee brute), "wisp" (flying, passes through walls), "archer" (ranged).

var kind := "shambler"
var world
var tier := 0
var hp_override := 0.0   # LDtk Enemy.hp
var elite := false       # LDtk Enemy.elite
var difficulty := 1      # LDtk level field
var hp := 30.0
var max_hp := 30.0
var dmg := 12.0
var speed := 55.0
var facing := -1
var state := "patrol"
var t := 0.0
var flash := 0.0
var anim_t := 0.0
var size := Vector2(12, 18)
var hit_player := false
var contact_cd := 0.0
var home := Vector2.ZERO
var sprite: Sprite2D
const GRAV := 900.0

func _ready() -> void:
	var mult := 1.0 + 0.5 * tier
	var dmult := 1.0 + 0.4 * tier
	match kind:
		"shambler":
			max_hp = 34.0 * mult; dmg = 12.0 * dmult; size = Vector2(12, 18); speed = 52.0 + 12.0 * tier
		"wisp":
			max_hp = 16.0 * mult; dmg = 8.0 * dmult; size = Vector2(10, 12); speed = 70.0 + 10.0 * tier
		"archer":
			max_hp = 22.0 * mult; dmg = 10.0 * dmult; size = Vector2(10, 20)
	max_hp *= 1.0 + 0.06 * float(maxi(0, difficulty - 1))
	if hp_override > 0.0:
		max_hp = hp_override
	if elite:
		max_hp *= 1.6
		dmg *= 1.3
	hp = max_hp
	home = position
	facing = -1 if randf() < 0.5 else 1
	collision_layer = 8
	collision_mask = 0 if kind == "wisp" else (1 | 2)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	cs.position = Vector2.ZERO if kind == "wisp" else Vector2(0, -size.y / 2.0)
	add_child(cs)
	sprite = Sprite2D.new()
	add_child(sprite)
	z_index = 1
	anim_t = randf() * 3.0

func hurt_rect() -> Rect2:
	if kind == "wisp":
		return Rect2(global_position - size / 2.0, size)
	return Rect2(global_position + Vector2(-size.x / 2.0, -size.y), size)

func take_hit(d: float, dir: int) -> void:
	if hp <= 0.0:
		return
	hp -= d
	flash = 0.12
	world.float_text(global_position + Vector2(0, -size.y - 6), str(int(d)), Color(1, 0.9, 0.5))
	Sfx.play("hit")
	world.fx_burst(global_position + Vector2(0, -size.y / 2.0), Color(1, 0.85, 0.6), 5, 70)
	if kind == "wisp":
		velocity = Vector2(dir * 140.0, -40.0)
	elif state != "windup" and state != "swing":
		velocity.x = dir * 110.0
	if kind == "archer" and state == "aim":
		state = "cool"
		t = 0.6
	if hp <= 0.0:
		world.enemy_died(self)
		queue_free()

func _physics_process(delta: float) -> void:
	anim_t += delta
	flash = max(0.0, flash - delta)
	contact_cd = max(0.0, contact_cd - delta)
	var p = world.player
	if not is_instance_valid(p):
		return
	var d: Vector2 = p.global_position + Vector2(0, -8) - (global_position + Vector2(0, -size.y / 2.0 if kind != "wisp" else 0.0))
	if abs(d.x) > 520.0 or abs(d.y) > 320.0:
		_visual()
		return   # sleep when far away (keeps the iPad at 60 fps)
	match kind:
		"shambler": _shambler(delta, p, d)
		"wisp": _wisp(delta, p, d)
		"archer": _archer(delta, p, d)
	_visual()

func _floor_ahead() -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(facing * (size.x / 2.0 + 3.0), -4)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 14), 1 | 2)
	return not space.intersect_ray(q).is_empty()

func _los(p) -> bool:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -14), p.global_position + Vector2(0, -10), 1)
	return space.intersect_ray(q).is_empty()

func _shambler(delta: float, p, d: Vector2) -> void:
	velocity.y = min(velocity.y + GRAV * delta, 420.0)
	match state:
		"patrol":
			velocity.x = move_toward(velocity.x, facing * speed * 0.5, 400 * delta)
			if is_on_wall() or (is_on_floor() and not _floor_ahead()):
				facing = -facing
				velocity.x = 0
			if abs(d.x) < 150.0 and abs(d.y) < 40.0 and not p.dead:
				state = "chase"
		"chase":
			if abs(d.x) > 4.0:
				facing = 1 if d.x > 0 else -1
			if is_on_floor() and not _floor_ahead():
				velocity.x = move_toward(velocity.x, 0, 600 * delta)
			else:
				velocity.x = move_toward(velocity.x, facing * speed, 500 * delta)
			if abs(d.x) < 26.0 and abs(d.y) < 28.0:
				state = "windup"
				t = 0.45 - 0.08 * tier
			elif abs(d.x) > 240.0 or abs(d.y) > 90.0 or p.dead:
				state = "patrol"
		"windup":
			velocity.x = move_toward(velocity.x, 0, 800 * delta)
			t -= delta
			if t <= 0.0:
				state = "swing"
				t = 0.18
				velocity.x = facing * 120.0
				hit_player = false
				Sfx.play("swing", 0.1, -4.0)
		"swing":
			t -= delta
			velocity.x = move_toward(velocity.x, 0, 500 * delta)
			var r := Rect2(global_position.x + (0.0 if facing > 0 else -28.0), global_position.y - 22.0, 28.0, 22.0)
			if not hit_player and r.intersects(p.hurt_rect()):
				hit_player = true
				p.take_damage(dmg, global_position.x)
			if t <= 0.0:
				state = "recover"
				t = 0.7
		"recover":
			velocity.x = move_toward(velocity.x, 0, 600 * delta)
			t -= delta
			if t <= 0.0:
				state = "chase"
	move_and_slide()
	queue_redraw()

func _wisp(delta: float, p, d: Vector2) -> void:
	if abs(d.x) < 170.0 and abs(d.y) < 130.0 and not p.dead and contact_cd <= 0.0:
		var target := d.normalized() * speed
		velocity = velocity.lerp(target, 1.0 - exp(-2.5 * delta))
	else:
		var bob := Vector2(sin(anim_t * 0.9) * 30.0, sin(anim_t * 1.7) * 12.0)
		var to_home := home + bob - global_position
		velocity = velocity.lerp(to_home * 1.5, 1.0 - exp(-2.0 * delta))
	if d.x != 0.0:
		facing = 1 if d.x > 0 else -1
	position += velocity * delta
	if contact_cd <= 0.0 and hurt_rect().intersects(p.hurt_rect()):
		p.take_damage(dmg, global_position.x)
		contact_cd = 1.1
		velocity = -d.normalized() * 130.0

func _archer(delta: float, p, d: Vector2) -> void:
	velocity.y = min(velocity.y + GRAV * delta, 420.0)
	velocity.x = move_toward(velocity.x, 0, 500 * delta)
	var sees: bool = abs(d.x) < 260.0 and abs(d.y) < 56.0 and not p.dead
	match state:
		"patrol":
			if sees and _los(p):
				facing = 1 if d.x > 0 else -1
				state = "aim"
				t = 0.75 - 0.15 * tier
		"aim":
			facing = 1 if d.x > 0 else -1
			t -= delta
			if t <= 0.0:
				world.spawn_projectile({"kind": "arrow", "team": "enemy", "pos": global_position + Vector2(facing * 8, -11),
					"vel": Vector2(facing * (170.0 + 30.0 * tier), 0), "dmg": dmg})
				Sfx.play("bow", 0.1, -3.0)
				state = "cool"
				t = 1.7 - 0.3 * tier
		"cool":
			t -= delta
			if t <= 0.0:
				state = "patrol"
	move_and_slide()

func _visual() -> void:
	var n := ""
	match kind:
		"shambler":
			if state == "windup" or state == "swing":
				n = "shambler_wind_0"
			else:
				n = "shambler_walk_%d" % (int(anim_t * (6.0 if abs(velocity.x) > 5 else 2.0)) % 2)
			sprite.position = Vector2(0, -11)
		"wisp":
			n = "wisp_fly_%d" % (int(anim_t * 8.0) % 2)
			sprite.position = Vector2(0, -1)
		"archer":
			n = "archer_aim_1" if state == "aim" else "archer_aim_0"
			sprite.position = Vector2(0, -11)
	sprite.texture = Art.tex(n)
	sprite.flip_h = facing < 0
	if flash > 0.0:
		sprite.modulate = Color(4, 4, 4)
	elif state == "windup" or (kind == "archer" and state == "aim"):
		var k := 0.5 + 0.5 * sin(anim_t * 30.0)
		sprite.modulate = Color(1.0 + k, 1.0, 1.0 - 0.5 * k)
	else:
		sprite.modulate = Color(1.15, 0.9, 0.85) if tier > 0 else Color.WHITE
		if elite:
			sprite.modulate = Color(1.4, 1.0, 0.6) if int(anim_t * 4.0) % 2 == 0 else Color(1.2, 0.8, 0.5)
	queue_redraw()

func _draw() -> void:
	if kind == "shambler" and state == "swing":
		var c := Vector2(facing * 6, -12)
		var a0 := -1.6 if facing > 0 else PI + 1.6
		var a1 := 0.9 if facing > 0 else PI - 0.9
		draw_arc(c, 20.0, min(a0, a1), max(a0, a1), 10, Color(1, 0.35, 0.25, 0.85), 3.0)
	if hp < max_hp and kind != "boss":
		var w := 16.0
		draw_rect(Rect2(-w / 2.0, -size.y - 8.0 if kind != "wisp" else -14.0, w, 2), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, -size.y - 8.0 if kind != "wisp" else -14.0, w * hp / max_hp, 2), Color(1, 0.3, 0.3))
