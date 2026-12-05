extends Node2D
## Embers, ember caches, food, chests, weapon/skill items and exit doors.

var world
var kind := "ember"
var data := {}
var vel := Vector2.ZERO
var t := 0.0
var active := true
var collected := false

func _ready() -> void:
	z_index = 0 if kind == "door" else 1
	if kind == "chest" and not data.has("loot"):
		data["loot"] = "any"

func can_interact() -> bool:
	return active and kind in ["chest", "item", "door"]

func interact_rect() -> Rect2:
	if kind == "door":
		return Rect2(global_position + Vector2(-12, -32), Vector2(24, 32))
	return Rect2(global_position + Vector2(-12, -22), Vector2(24, 24))

func label() -> String:
	match kind:
		"chest": return "Open chest"
		"door": return "Leave the %s" % Game.BIOMES[world.biome]["name"]
		"item":
			var tbl: Dictionary = Game.WEAPONS if data["type"] == "weapon" else Game.SKILLS
			var it: Dictionary = tbl[data["id"]]
			return "Take %s - %s" % [it["name"], it["desc"]]
	return ""

func interact() -> void:
	match kind:
		"chest":
			Sfx.play("pickup")
			var loot := _roll_loot()
			world.spawn_item(loot[0], loot[1], global_position)
			world.fx_burst(global_position + Vector2(0, -8), Color(1, 0.85, 0.4), 16, 100)
			if randf() < 0.5:
				world.spawn_embers(global_position + Vector2(0, -8), 3)
			world.interactables.erase(self)
			queue_free()
		"item":
			Sfx.play("pickup")
			var key := "weapon" if data["type"] == "weapon" else "skill"
			var old: String = Game.run[key]
			Game.run[key] = data["id"]
			world.float_text(global_position + Vector2(0, -28), Game.WEAPONS[data["id"]]["name"] if key == "weapon" else Game.SKILLS[data["id"]]["name"], Color(1, 0.9, 0.5))
			if old != "":
				data["id"] = old     # drop the old one in its place
				t = 0.0
				queue_redraw()
			else:
				world.interactables.erase(self)
				queue_free()
		"door":
			Sfx.play("door")
			world.finish("exit" if world.biome == 0 else "victory")

func _roll_loot() -> Array:
	var cur_w: String = Game.run["weapon"]
	var cur_s: String = Game.run["skill"]
	var want_skill: bool = data["loot"] == "skill" or (data["loot"] == "any" and randf() < 0.4)
	if want_skill:
		var opts := Game.SKILLS.keys().filter(func(k): return k != cur_s)
		return ["skill", opts[randi() % opts.size()]]
	var wopts := Game.WEAPONS.keys().filter(func(k): return k != cur_w)
	return ["weapon", wopts[randi() % wopts.size()]]

func _process(delta: float) -> void:
	t += delta
	var p = world.player
	match kind:
		"ember":
			if t < 0.35:
				vel.y += 700.0 * delta
				position += vel * delta
			elif is_instance_valid(p):
				var target: Vector2 = p.global_position + Vector2(0, -10)
				var sp := 120.0 + 500.0 * (t - 0.35)
				position = position.move_toward(target, sp * delta)
				if position.distance_to(target) < 6.0:
					Game.add_embers(1)
					Sfx.play("ember", 0.15, -6.0)
					queue_free()
					return
		"cache", "food":
			if is_instance_valid(p) and not collected and Rect2(global_position + Vector2(-8, -14), Vector2(16, 16)).intersects(p.hurt_rect()):
				collected = true
				if kind == "cache":
					world.spawn_embers(global_position + Vector2(0, -6), randi_range(5, 9))
					Sfx.play("pickup", 0.0, -3.0)
				else:
					p.heal(30.0)
					Sfx.play("heal")
				queue_free()
				return
	queue_redraw()

func _draw() -> void:
	var bob := sin(t * 3.0) * 2.0
	match kind:
		"ember":
			draw_texture_rect(Art.tex("icon_ember"), Rect2(-4, -4, 8, 8), false)
		"cache":
			draw_circle(Vector2(0, -8), 8.0 + sin(t * 4.0), Color(1, 0.6, 0.2, 0.25))
			draw_texture(Art.tex("icon_ember"), Vector2(-8, -16 + bob))
		"food":
			draw_texture(Art.tex("icon_heart"), Vector2(-8, -16 + bob))
		"chest":
			draw_texture(Art.tex("icon_chest"), Vector2(-8, -16))
		"item":
			draw_texture(Art.tex("altar"), Vector2(-10, -12))
			var icon: String = (Game.WEAPONS if data["type"] == "weapon" else Game.SKILLS)[data["id"]]["icon"]
			draw_circle(Vector2(0, -22 + bob), 9.0, Color(1, 0.8, 0.4, 0.2))
			draw_texture(Art.tex(icon), Vector2(-8, -30 + bob))
		"door":
			draw_texture(Art.tex("door"), Vector2(-12, -32), Color.WHITE if active else Color(0.35, 0.3, 0.35))
			if active:
				draw_circle(Vector2(0, -14), 10.0 + sin(t * 3.0) * 2.0, Color(1, 0.6, 0.25, 0.18))
