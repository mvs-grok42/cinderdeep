extends CharacterBody2D
## The Wick: run, variable jump, double jump, dodge-roll (i-frames), melee combos, a cooldown skill, flasks,
## ladders. Found abilities (kept between runs): Cinder Claws = wall-slide/wall-jump, Ember Dash = air dash
## that smashes Breakable AbilityGates.

const RUN := 125.0
const ACCEL := 1100.0
const GRAV := 900.0
const JUMP := 320.0
const MAX_FALL := 420.0
const ROLL_SPEED := 240.0
const ROLL_TIME := 0.32
const DASH_SPEED := 390.0
const DASH_TIME := 0.17
const CLIMB := 95.0

var world
var facing := 1
var dead := false
var coyote := 0.0
var jump_buf := 0.0
var air_jumps := 1
var wall_dir := 0
var sliding := false
var wall_lock := 0.0
var roll_t := 0.0
var roll_cd := 0.0
var iframes := 0.0
var hurt_lock := 0.0
var skill_cd := 0.0
var drop_t := 0.0
var anim_t := 0.0
# attack state
var atk_i := -1
var atk_t := 0.0
var atk_queued := false
var atk_hit := {}
var atk_lunged := false
var sprite: Sprite2D
var was_on_floor := true
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := 1
var air_dash := true
var climbing := false
var _ladder := Rect2()

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	floor_snap_length = 4.0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(10, 16)
	cs.shape = sh
	cs.position = Vector2(0, -8)
	add_child(cs)
	sprite = Sprite2D.new()
	sprite.position = Vector2(0, -12)
	add_child(sprite)
	z_index = 2

func hurt_rect() -> Rect2:
	return Rect2(global_position + Vector2(-5, -16), Vector2(10, 16))

func weapon() -> Dictionary:
	return Game.WEAPONS[Game.run["weapon"]]

func _physics_process(delta: float) -> void:
	anim_t += delta
	if dead:
		velocity.y = min(velocity.y + GRAV * delta, MAX_FALL)
		velocity.x = move_toward(velocity.x, 0, 300 * delta)
		move_and_slide()
		return
	for v in ["coyote", "jump_buf", "wall_lock", "roll_cd", "iframes", "hurt_lock", "skill_cd", "drop_t", "dash_cd"]:
		set(v, max(0.0, get(v) - delta))
	if drop_t <= 0.0 and not climbing and not get_collision_mask_value(2):
		set_collision_mask_value(2, true)
	var claws := Game.has_ability("WallJump")
	var ax := Input.get_axis("move_left", "move_right")
	if abs(ax) < 0.3:
		ax = 0.0
	var down := Input.get_action_strength("move_down") > 0.6
	var on_floor := is_on_floor()
	if on_floor:
		coyote = 0.1
		air_jumps = 1
		air_dash = true
		if not was_on_floor:
			sprite.scale = Vector2(1.25, 0.8)
	was_on_floor = on_floor
	wall_dir = 0
	if claws and not on_floor and is_on_wall():
		wall_dir = -int(sign(get_wall_normal().x))
	if Input.is_action_just_pressed("jump"):
		jump_buf = 0.12

	# ---- ember dash (ability)
	if Input.is_action_just_pressed("dash") and Game.has_ability("Dash") and dash_cd <= 0.0 and dash_t <= 0.0 \
			and hurt_lock <= 0.0 and (on_floor or air_dash or climbing):
		if ax != 0.0:
			facing = int(sign(ax))
		dash_dir = facing
		dash_t = DASH_TIME
		dash_cd = 0.45
		iframes = max(iframes, DASH_TIME + 0.05)
		air_dash = on_floor
		climbing = false
		atk_i = -1
		Sfx.play("roll", 0.0, 2.0)
		world.fx_burst(global_position + Vector2(0, -8), Color(1, 0.5, 0.2, 0.9), 10, 70)
	if dash_t > 0.0:
		dash_t -= delta
		velocity = Vector2(dash_dir * DASH_SPEED, 0.0)
		_smash_gates()
		move_and_slide()
		if dash_t <= 0.0:
			velocity.x *= 0.45
		if int(dash_t * 60.0) % 2 == 0:
			world.fx_burst(global_position + Vector2(-dash_dir * 6, -9), Color(1, 0.6, 0.25, 0.6), 2, 20)
		_check_hazards()
		_animate()
		return

	# ---- ladders
	var up := Input.get_action_strength("move_up") > 0.6
	_ladder = world.ladder_at(global_position + Vector2(0, -1 if climbing else -6))
	if _ladder.size == Vector2.ZERO and down:
		_ladder = world.ladder_at(global_position + Vector2(0, 4))
	if not climbing and _ladder.size != Vector2.ZERO and (up or (down and not on_floor) or (down and _ladder.end.y > global_position.y + 2)):
		climbing = true
		set_collision_mask_value(2, false)
	if climbing:
		if _ladder.size == Vector2.ZERO or jump_buf > 0.0:
			climbing = false
			set_collision_mask_value(2, true)
			if jump_buf > 0.0 and hurt_lock <= 0.0:
				_jump(JUMP * 0.8)
				velocity.x = ax * RUN
		else:
			var vy := 0.0
			if up: vy = -CLIMB
			elif down: vy = CLIMB
			# stop at the top of the ladder instead of floating above it
			if vy < 0.0 and global_position.y - 2.0 <= _ladder.position.y and world.ladder_at(_ladder.position + Vector2(_ladder.size.x / 2.0, -4)).size == Vector2.ZERO:
				vy = 0.0
			velocity = Vector2(ax * RUN * 0.5, vy)
			position.x = move_toward(position.x, _ladder.get_center().x, 120.0 * delta)
			move_and_slide()
			if is_on_floor() and down:
				climbing = false
				set_collision_mask_value(2, true)
			air_jumps = 1
			air_dash = true
			_update_attack(delta)
			_check_hazards()
			_animate()
			return

	# ---- roll
	if Input.is_action_just_pressed("roll") and roll_cd <= 0.0 and roll_t <= 0.0 and hurt_lock <= 0.0:
		if ax != 0.0:
			facing = int(sign(ax))
		roll_t = ROLL_TIME
		roll_cd = 0.5
		iframes = max(iframes, 0.3)
		atk_i = -1
		Sfx.play("roll")
	if roll_t > 0.0:
		roll_t -= delta
		velocity.x = facing * ROLL_SPEED
		velocity.y = min(velocity.y + GRAV * delta, MAX_FALL)
		move_and_slide()
		_check_hazards()
		_animate()
		return

	# ---- actions
	if Input.is_action_just_pressed("attack") and hurt_lock <= 0.0:
		if atk_i < 0:
			_start_hit(0)
		else:
			atk_queued = true
	if Input.is_action_just_pressed("skill"):
		_use_skill()
	if Input.is_action_just_pressed("heal"):
		_heal()

	# ---- horizontal
	var attacking := atk_i >= 0
	if hurt_lock > 0.0 or wall_lock > 0.0:
		pass
	elif attacking:
		velocity.x = move_toward(velocity.x, ax * RUN * 0.2, 700 * delta)
	else:
		velocity.x = move_toward(velocity.x, ax * RUN, ACCEL * delta)
		if ax != 0.0:
			facing = int(sign(ax))

	# ---- vertical
	velocity.y = min(velocity.y + GRAV * delta, MAX_FALL)
	sliding = wall_dir != 0 and velocity.y > 0.0 and ax * wall_dir > 0.0
	if sliding:
		velocity.y = min(velocity.y, 55.0)
	if jump_buf > 0.0 and hurt_lock <= 0.0:
		if on_floor and down and _on_platform():
			drop_t = 0.25
			set_collision_mask_value(2, false)
			position.y += 2
			jump_buf = 0.0
		elif on_floor or coyote > 0.0:
			_jump(JUMP)
		elif wall_dir != 0:
			_jump(JUMP * 0.95)
			velocity.x = -wall_dir * 170.0
			facing = -wall_dir
			wall_lock = 0.16
			air_jumps = 1
		elif air_jumps > 0:
			air_jumps -= 1
			_jump(JUMP * 0.85)
			world.fx_burst(global_position, Color(1, 0.7, 0.3, 0.8), 6, 50)
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.45   # variable jump height
	move_and_slide()
	_update_attack(delta)
	_check_hazards()
	_animate()

func _smash_gates() -> void:
	var r := hurt_rect().grow(2.0)
	r.position.x += dash_dir * 6.0
	for g in world.gates:
		if is_instance_valid(g) and g.solid and g.mode == "Breakable" and g.rect.intersects(r):
			g.smash()
			world.hitstop(0.06)

func _jump(v: float) -> void:
	velocity.y = -v
	jump_buf = 0.0
	coyote = 0.0
	sprite.scale = Vector2(0.8, 1.2)
	Sfx.play("jump")

func _on_platform() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var col = c.get_collider()
		if col is CollisionObject2D and (col as CollisionObject2D).collision_layer == 2:
			return true
	return false

# ------------------------------------------------------------------ combat
func _start_hit(i: int) -> void:
	atk_i = i
	atk_t = 0.0
	atk_queued = false
	atk_hit.clear()
	atk_lunged = false
	Sfx.play("swing", 0.15)

func _update_attack(delta: float) -> void:
	if atk_i < 0:
		return
	var hits: Array = weapon()["hits"]
	if atk_i >= hits.size():
		atk_i = -1
		return
	var h: Dictionary = hits[atk_i]
	atk_t += delta
	var s: float = h["startup"]
	var a: float = h["active"]
	var r: float = h["recovery"]
	if atk_t >= s and not atk_lunged:
		atk_lunged = true
		if is_on_floor():
			velocity.x = facing * float(h["lunge"])
	if atk_t >= s and atk_t < s + a:
		_apply_hitbox(h)
	var done := atk_t >= s + a + r
	var can_chain := atk_queued and atk_t >= s + a + r * 0.35
	if done or can_chain:
		if atk_queued:
			_start_hit((atk_i + 1) % hits.size())
		else:
			atk_i = -1
	queue_redraw()

func attack_rect(h: Dictionary) -> Rect2:
	var size: Vector2 = h["size"]
	var x0 := global_position.x + (2.0 if facing > 0 else -2.0 - size.x)
	return Rect2(x0, global_position.y - 9.0 - size.y / 2.0, size.x, size.y)

func _apply_hitbox(h: Dictionary) -> void:
	var r := attack_rect(h)
	for e in world.enemies.duplicate():
		if not is_instance_valid(e) or atk_hit.has(e.get_instance_id()):
			continue
		if r.intersects(e.hurt_rect()):
			var dmg: float = h["dmg"]
			if Game.run["weapon"] == "daggers" and e.facing == facing:
				dmg *= 2.0
			atk_hit[e.get_instance_id()] = true
			e.take_hit(dmg, facing)
			world.hitstop()
			world.add_shake(2.0)

func _use_skill() -> void:
	var sk: String = Game.run["skill"]
	if sk == "" or skill_cd > 0.0 or hurt_lock > 0.0:
		return
	skill_cd = Game.SKILLS[sk]["cooldown"]
	if sk == "bow":
		world.spawn_projectile({"kind": "arrow", "team": "player", "pos": global_position + Vector2(facing * 8, -10),
			"vel": Vector2(facing * 380, 0), "dmg": 12})
		Sfx.play("bow")
	elif sk == "firebomb":
		world.spawn_projectile({"kind": "bomb", "team": "player", "pos": global_position + Vector2(facing * 6, -14),
			"vel": Vector2(facing * 170 + velocity.x * 0.3, -210), "grav": 700.0, "dmg": 35, "radius": 46.0})
		Sfx.play("swing", 0.0, -3.0)

func _heal() -> void:
	if int(Game.run["flasks"]) <= 0 or float(Game.run["hp"]) >= float(Game.run["max_hp"]):
		return
	Game.run["flasks"] = int(Game.run["flasks"]) - 1
	heal(float(Game.run["max_hp"]) * 0.5)
	Sfx.play("heal")

func heal(amount: float) -> void:
	Game.run["hp"] = min(float(Game.run["max_hp"]), float(Game.run["hp"]) + amount)
	world.float_text(global_position + Vector2(0, -26), "+%d" % int(amount), Color(0.5, 1, 0.5))
	world.fx_burst(global_position + Vector2(0, -10), Color(0.5, 1, 0.5), 10, 60)

func take_damage(dmg: float, from_x: float) -> void:
	if dead or iframes > 0.0 or roll_t > 0.0 or dash_t > 0.0:
		return
	Game.run["hp"] = max(0.0, float(Game.run["hp"]) - dmg)
	iframes = 0.9
	hurt_lock = 0.22
	atk_i = -1
	var dir := 1.0 if global_position.x >= from_x else -1.0
	velocity = Vector2(dir * 150.0, -170.0)
	world.add_shake(4.0)
	world.float_text(global_position + Vector2(0, -26), "-%d" % int(dmg), Color(1, 0.4, 0.4))
	Sfx.play("hurt")
	if float(Game.run["hp"]) <= 0.0:
		_die()

func _die() -> void:
	dead = true
	Sfx.play("death")
	world.fx_burst(global_position + Vector2(0, -10), Color(1, 0.6, 0.2), 30, 160)
	get_tree().create_timer(1.6).timeout.connect(func(): world.finish("died"))

func _check_hazards() -> void:
	if iframes > 0.0:
		return
	var r := hurt_rect()
	for hz in world.hazards:
		if hz.intersects(r):
			var keep_roll := roll_t
			roll_t = 0.0
			take_damage(15.0, global_position.x - facing)
			velocity.y = -260.0
			if dead:
				return
			roll_t = min(keep_roll, 0.0)
			return
	if global_position.y > world.bounds.end.y + 64:
		take_damage(9999.0, global_position.x)

# ------------------------------------------------------------------ visuals
func _animate() -> void:
	var n := ""
	var rot := 0.0
	if dead:
		n = "player_fall_0"
		rot = 1.4 * facing
	elif roll_t > 0.0:
		n = "player_roll_0"
		rot = (ROLL_TIME - roll_t) / ROLL_TIME * TAU * facing
	elif dash_t > 0.0:
		n = "player_jump_0"
		rot = 0.25 * facing
	elif climbing:
		n = "player_wall_0" if int(position.y / 8.0) % 2 == 0 else "player_jump_0"
	elif atk_i >= 0:
		n = "player_attack_0"
	elif not is_on_floor():
		if sliding:
			n = "player_wall_0"
		else:
			n = "player_jump_0" if velocity.y < 0 else "player_fall_0"
	elif abs(velocity.x) > 15.0:
		n = "player_run_%d" % (int(anim_t * 10.0) % 4)
	else:
		n = "player_idle_%d" % (int(anim_t * 2.0) % 2)
	sprite.texture = Art.tex(n)
	sprite.flip_h = facing < 0
	sprite.rotation = rot
	sprite.position = Vector2(0, -8) if n == "player_roll_0" else Vector2(0, -12)
	sprite.scale = sprite.scale.lerp(Vector2.ONE, 0.25)
	if iframes > 0.0 and roll_t <= 0.0 and not dead:
		sprite.visible = int(anim_t * 20.0) % 2 == 0
	else:
		sprite.visible = true
	queue_redraw()

func _draw() -> void:
	if atk_i < 0 or dead:
		return
	var hits: Array = weapon()["hits"]
	if atk_i >= hits.size():
		return
	var h: Dictionary = hits[atk_i]
	var s: float = h["startup"]
	var a: float = h["active"]
	var wcol: Color = weapon()["color"]
	var icon: Texture2D = Art.tex(weapon()["icon"])
	var p: float = clamp((atk_t - s) / a, 0.0, 1.0)
	var size: Vector2 = h["size"]
	if Game.run["weapon"] == "spear":
		var reach := 8.0 + size.x * (0.4 + 0.6 * p)
		draw_line(Vector2(facing * 4, -10), Vector2(facing * reach, -10), Color(0.55, 0.36, 0.18), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(facing * reach, -13), Vector2(facing * (reach + 7), -10),
			Vector2(facing * reach, -7)]), wcol)
		if atk_t >= s and atk_t < s + a:
			draw_line(Vector2(facing * 10, -10), Vector2(facing * (reach + 6), -10), Color(1, 1, 1, 0.5), 5.0)
	else:
		var start := -2.2 if (atk_i % 2 == 0) else 1.2
		var end := 1.0 if (atk_i % 2 == 0) else -1.6
		var ang: float = lerp(start, end, p)
		var center := Vector2(facing * 3, -10)
		var dir := Vector2(cos(ang) * facing, sin(ang))
		draw_set_transform(center + dir * 9.0, dir.angle() + PI / 4.0 if facing > 0 else dir.angle() + PI / 4.0, Vector2.ONE)
		draw_texture(icon, Vector2(-8, -8))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if atk_t >= s and atk_t < s + a + 0.05:
			var radius: float = size.x * 0.7
			var a0: float = start if facing > 0 else PI - start
			var a1: float = ang if facing > 0 else PI - ang
			draw_arc(center, radius, min(a0, a1), max(a0, a1), 12, Color(wcol.r, wcol.g, wcol.b, 0.85), 3.0)
			draw_arc(center, radius - 4, min(a0, a1), max(a0, a1), 12, Color(1, 0.7, 0.3, 0.5), 2.0)
