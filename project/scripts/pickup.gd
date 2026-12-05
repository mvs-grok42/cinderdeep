extends Node2D
## Embers, ember caches, food, chests, weapon/skill items, doors (LDtk Door entities), ember braziers
## (Checkpoint) and ability shrines (AbilityPickup).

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
	if kind == "ability":
		return not Game.has_ability(data["ability"])
	return active and kind in ["chest", "item", "door", "brazier"]

func interact_rect() -> Rect2:
	if kind == "door":
		return Rect2(global_position + Vector2(-12, -32), Vector2(24, 32))
	return Rect2(global_position + Vector2(-12, -22), Vector2(24, 24))

func label() -> String:
	match kind:
		"chest": return "Open chest"
		"door":
			match str(data.get("kind", "")):
				"BiomeExit": return "Leave the %s" % Game.BIOMES[world.biome]["name"]
				"Victory": return "Escape the Ramparts"
				_: return "Take the passage"
		"brazier": return "Rekindle at the brazier (refill flasks)"
		"ability":
			var ab: Dictionary = Game.ABILITIES[data["ability"]]
			return "Take %s - %s" % [ab["name"], ab["desc"]]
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
			if loot[0] == "embers":
				world.spawn_embers(global_position + Vector2(0, -8), 12)
			else:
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
			world.use_door(self)
		"brazier":
			active = false
			Game.run["braziers"][data["key"]] = true
			Game.run["flasks"] = Game.run["max_flasks"]
			world.player.heal(20.0)
			world.float_text(global_position + Vector2(0, -30), "Flasks refilled", Color(1, 0.8, 0.4))
			world.fx_burst(global_position + Vector2(0, -14), Color(1, 0.6, 0.2), 20, 90)
			Sfx.play("heal")
		"ability":
			var a: String = data["ability"]
			if Game.grant_ability(a):
				Sfx.play("roar", 0.0, -2.0)
				world.fx_burst(global_position + Vector2(0, -20), Game.ABILITIES[a]["color"], 30, 140)
				world.float_text(global_position + Vector2(0, -40), Game.ABILITIES[a]["name"] + "!", Game.ABILITIES[a]["color"])
				world.got_ability(a)
				if world.get_parent().has_method("announce_ability"):
					world.get_parent().call_deferred("announce_ability", a)

func _roll_loot() -> Array:
	var cur_w: String = Game.run["weapon"]
	var cur_s: String = Game.run["skill"]
	if data["loot"] == "embers":
		return ["embers", ""]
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
					var n: int = int(data.get("amount", 7))
					world.spawn_embers(global_position + Vector2(0, -6), randi_range(maxi(1, n - 2), n + 2))
					Sfx.play("pickup", 0.0, -3.0)
				else:
					p.heal(float(data.get("heal", 30)))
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
			var tint := Color.WHITE if active else Color(0.35, 0.3, 0.35)
			if str(data.get("kind", "")) == "Passage": tint = Color(0.8, 0.7, 1.0)
			draw_texture(Art.tex("door"), Vector2(-12, -32), tint)
			if active:
				var gc := Color(0.7, 0.55, 1.0, 0.18) if str(data.get("kind", "")) == "Passage" else Color(1, 0.6, 0.25, 0.18)
				draw_circle(Vector2(0, -14), 10.0 + sin(t * 3.0) * 2.0, gc)
		"brazier":
			draw_rect(Rect2(-7, -8, 14, 8), Color(0.3, 0.22, 0.2))
			draw_rect(Rect2(-9, -10, 18, 3), Color(0.45, 0.33, 0.28))
			draw_line(Vector2(-4, 0), Vector2(-6, -8), Color(0.3, 0.22, 0.2), 2.0)
			if active:
				var fl := 1.0 + 0.15 * sin(t * 9.0)
				draw_circle(Vector2(0, -14), 9.0 * fl, Color(1, 0.5, 0.15, 0.25))
				draw_colored_polygon(PackedVector2Array([Vector2(-5, -10), Vector2(0, -22 * fl), Vector2(5, -10)]), Color(1, 0.6, 0.2))
				draw_colored_polygon(PackedVector2Array([Vector2(-2.5, -10), Vector2(0, -16 * fl), Vector2(2.5, -10)]), Color(1, 0.95, 0.6))
			else:
				draw_circle(Vector2(0, -11), 2.0, Color(0.5, 0.25, 0.15))
		"ability":
			var owned := Game.has_ability(data["ability"])
			var col: Color = Game.ABILITIES[data["ability"]]["color"]
			draw_texture(Art.tex("altar"), Vector2(-10, -12), Color.WHITE if not owned else Color(0.5, 0.5, 0.55))
			if not owned:
				draw_circle(Vector2(0, -24 + bob), 10.0 + sin(t * 4.0), Color(col.r, col.g, col.b, 0.25))
				if data["ability"] == "WallJump":
					for i in 3:
						draw_line(Vector2(-5 + i * 5, -30 + bob), Vector2(-7 + i * 5, -18 + bob), col, 2.0)
				else:
					draw_colored_polygon(PackedVector2Array([Vector2(-7, -28 + bob), Vector2(6, -24 + bob), Vector2(-7, -20 + bob)]), col)
					draw_line(Vector2(-10, -24 + bob), Vector2(-3, -24 + bob), Color(1, 0.9, 0.6), 1.0)
