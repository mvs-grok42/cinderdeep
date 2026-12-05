extends CharacterBody2D
## The Cinder Warden: mini-boss at the end of the Ember Ramparts.
## Attacks: charge, leaping slam with floor shockwaves, ember volley. Phase 2 below 50% HP.

const GRAV := 900.0
var world
var kind := "boss"
var max_hp := 420.0
var hp := 420.0
var facing := -1
var active := false
var state := "sleep"
var t := 0.0
var flash := 0.0
var anim_t := 0.0
var phase := 1
var size := Vector2(34, 44)
var contact_cd := 0.0
var airborne := false
var last_attack := ""
var sprite: Sprite2D
var display_name := "The Cinder Warden"

func _ready() -> void:
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	cs.position = Vector2(0, -size.y / 2.0)
	add_child(cs)
	sprite = Sprite2D.new()
	sprite.position = Vector2(0, -24)
	add_child(sprite)
	z_index = 1

func activate() -> void:
	active = true
	state = "idle"
	t = 1.0

func hurt_rect() -> Rect2:
	return Rect2(global_position + Vector2(-size.x / 2.0, -size.y), size)

func take_hit(d: float, _dir: int) -> void:
	if hp <= 0.0:
		return
	if not active:
		world._start_arena()
	hp -= d
	flash = 0.1
	Sfx.play("hit", 0.05)
	world.float_text(global_position + Vector2(0, -size.y - 6), str(int(d)), Color(1, 0.9, 0.5))
	if phase == 1 and hp < max_hp * 0.5:
		phase = 2
		Sfx.play("roar", 0.0, 2.0)
		world.add_shake(6)
		world.fx_burst(global_position + Vector2(0, -24), Color(1, 0.5, 0.2), 30, 160)
	if hp <= 0.0:
		world.enemy_died(self)
		queue_free()

func _physics_process(delta: float) -> void:
	anim_t += delta
	flash = max(0.0, flash - delta)
	contact_cd = max(0.0, contact_cd - delta)
	velocity.y = min(velocity.y + GRAV * delta, 500.0)
	var p = world.player
	if not active or not is_instance_valid(p):
		move_and_slide()
		_visual()
		return
	var dx: float = p.global_position.x - global_position.x
	var spd := 1.0 if phase == 1 else 1.3
	match state:
		"idle":
			velocity.x = move_toward(velocity.x, sign(dx) * 30.0, 300 * delta)
			facing = 1 if dx > 0 else -1
			t -= delta * spd
			if t <= 0.0 and is_on_floor() and not p.dead:
				_pick_attack(dx)
		"charge_wind":
			velocity.x = 0
			t -= delta * spd
			if t <= 0.0:
				state = "charge"
				t = 1.5
				Sfx.play("roar", 0.2, -4.0)
		"charge":
			velocity.x = facing * (250.0 if phase == 1 else 300.0)
			t -= delta
			if is_on_wall() or t <= 0.0:
				world.add_shake(5)
				state = "stun"
				t = 0.8 if phase == 1 else 0.55
		"slam_wind":
			velocity.x = 0
			t -= delta * spd
			if t <= 0.0:
				var air := 0.9
				velocity = Vector2(clamp(dx / air, -260.0, 260.0), -GRAV * air / 2.0)
				airborne = true
				state = "slam"
				t = 2.0
		"slam":
			t -= delta
			if airborne and velocity.y > 0.0 and is_on_floor():
				airborne = false
				velocity.x = 0
				world.add_shake(7)
				Sfx.play("explode", 0.1, -2.0)
				for dir in [-1, 1]:
					world.spawn_projectile({"kind": "shockwave", "team": "enemy", "pos": global_position + Vector2(dir * 18, -7),
						"vel": Vector2(dir * (170.0 if phase == 1 else 210.0), 0), "dmg": 14.0})
				state = "stun"
				t = 0.7 if phase == 1 else 0.45
			elif t <= 0.0:
				state = "idle"
				t = 0.5
		"volley_wind":
			velocity.x = 0
			t -= delta * spd
			if t <= 0.0:
				var n := 5 if phase == 1 else 8
				var base := Vector2(p.global_position.x, p.global_position.y - 10) - (global_position + Vector2(0, -30))
				var ang := base.angle()
				for i in n:
					var a := ang + (i - (n - 1) / 2.0) * 0.16
					world.spawn_projectile({"kind": "fireball", "team": "enemy", "pos": global_position + Vector2(0, -30),
						"vel": Vector2.from_angle(a) * 135.0, "dmg": 10.0})
				Sfx.play("explode", 0.2, -8.0)
				state = "stun"
				t = 0.6
		"stun":
			velocity.x = move_toward(velocity.x, 0, 900 * delta)
			t -= delta
			if t <= 0.0:
				state = "idle"
				t = 0.9 if phase == 1 else 0.5
	move_and_slide()
	if contact_cd <= 0.0 and hurt_rect().grow(-4).intersects(p.hurt_rect()):
		p.take_damage(20.0 if state == "charge" else 10.0, global_position.x)
		contact_cd = 0.8
	_visual()

func _pick_attack(dx: float) -> void:
	var options := ["charge", "slam", "volley"]
	options.erase(last_attack)
	var pick: String = options[randi() % options.size()]
	if abs(dx) < 50.0 and last_attack != "slam":
		pick = "slam"
	last_attack = pick
	facing = 1 if dx > 0 else -1
	state = pick + "_wind"
	t = {"charge": 0.7, "slam": 0.5, "volley": 0.6}[pick]

func _visual() -> void:
	var winding := state.ends_with("_wind")
	sprite.texture = Art.tex("boss_wind_0" if winding else "boss_idle_%d" % (int(anim_t * 3.0) % 2))
	sprite.flip_h = facing < 0
	if flash > 0.0:
		sprite.modulate = Color(4, 4, 4)
	elif winding:
		var k := 0.5 + 0.5 * sin(anim_t * 28.0)
		sprite.modulate = Color(1.0 + k, 1.0, 1.0 - 0.4 * k)
	elif phase == 2:
		sprite.modulate = Color(1.3, 0.9, 0.8)
	else:
		sprite.modulate = Color.WHITE
