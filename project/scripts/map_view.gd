extends Control
## Map of the current biome, built from the LDtk GridVania layout (room rects come straight from the levels'
## worldX/worldY/pxWid/pxHei). Rooms appear once visited; in the big (pause) map, unexplored rooms next to
## explored ones show as dim outlines. Used small in the HUD (minimap) and big in the pause menu.

var main
var big := false
var t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	t += delta
	if is_visible_in_tree():
		queue_redraw()

func map_size(w) -> Vector2:
	var bb := _bbox(w)
	var cell := _cell()
	return Vector2(bb.size.x / 512.0 * cell.x, bb.size.y / 288.0 * cell.y)

func _cell() -> Vector2:
	if big:
		var w = main.world
		if w != null:
			var bb := _bbox(w)
			var cols := bb.size.x / 512.0
			var rows := bb.size.y / 288.0
			var k: float = min((size.x - 8.0) / cols / 16.0, (size.y - 8.0) / rows / 9.0)
			return Vector2(16.0, 9.0) * max(1.0, k)
		return Vector2(48, 27)
	return Vector2(18, 10)

func _bbox(w) -> Rect2:
	var bb := Rect2()
	for r in w.rooms:
		bb = r["rect"] if bb.size == Vector2.ZERO else bb.merge(r["rect"])
	return bb

func _draw() -> void:
	var w = main.world if main != null else null
	if w == null or w.rooms.is_empty():
		return
	var bb := _bbox(w)
	var cell := _cell()
	var k := Vector2(cell.x / 512.0, cell.y / 288.0)
	var origin := Vector2.ZERO
	if big:
		origin = (size - Vector2(bb.size.x * k.x, bb.size.y * k.y)) / 2.0
	var visited: Dictionary = Game.run.get("visited", {})
	var fade := 1.0 if big else 0.85
	if not big:
		draw_rect(Rect2(origin - Vector2(2, 2), Vector2(bb.size.x * k.x, bb.size.y * k.y) + Vector2(4, 4)), Color(0, 0, 0, 0.45))
	var accent := Color(0.44, 0.75, 0.66) if w.biome == 0 else Color(1.0, 0.54, 0.24)
	for i in w.rooms.size():
		var rm: Dictionary = w.rooms[i]
		var r: Rect2 = rm["rect"]
		var mr := Rect2(origin + (r.position - bb.position) * k, r.size * k).grow(-1.0)
		var seen := visited.has(rm["slot"])
		if not seen:
			if big and _near_visited(w, i, visited):
				draw_rect(mr, Color(1, 1, 1, 0.12), false, 1.0)
				draw_string(ThemeDB.fallback_font, mr.get_center() + Vector2(-3, 3), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.3))
			continue
		var cur: bool = i == w.cur_room
		draw_rect(mr, Color(accent.r * 0.35, accent.g * 0.35, accent.b * 0.35, 0.9 * fade) if not cur else Color(accent.r * 0.6, accent.g * 0.6, accent.b * 0.6, 0.95))
		draw_rect(mr, Color(accent.r, accent.g, accent.b, fade), false, 1.0)
		# exits as little bridges
		var ex: String = rm["exits"]
		var bw: float = max(1.0, cell.x * 0.12)
		if "L" in ex: draw_rect(Rect2(mr.position.x - 2, mr.end.y - mr.size.y * 0.3, 3, bw), accent)
		if "R" in ex: draw_rect(Rect2(mr.end.x - 1, mr.end.y - mr.size.y * 0.3, 3, bw), accent)
		if "U" in ex: draw_rect(Rect2(mr.get_center().x - bw / 2.0, mr.position.y - 2, bw, 3), accent)
		if "D" in ex: draw_rect(Rect2(mr.get_center().x - bw / 2.0, mr.end.y - 1, bw, 3), accent)
		if big:
			draw_string(ThemeDB.fallback_font, mr.position + Vector2(3, 9), str(rm["name"]), HORIZONTAL_ALIGNMENT_LEFT, mr.size.x - 4, 7, Color(1, 0.95, 0.85, 0.85))
	# points of interest in visited rooms
	var rad: float = 2.5 if big else 1.5
	for it in w.interactables:
		if not is_instance_valid(it):
			continue
		var ri: int = w.room_at(it.global_position + Vector2(0, -8))
		if ri < 0 or not visited.has(w.rooms[ri]["slot"]):
			continue
		var p: Vector2 = origin + (it.global_position - bb.position) * k
		match it.kind:
			"ability":
				if not Game.has_ability(it.data["ability"]):
					draw_circle(p, rad + 1.0, Game.ABILITIES[it.data["ability"]]["color"])
			"door":
				var dk: String = it.data.get("kind", "")
				if dk in ["BiomeExit", "Victory"]:
					draw_rect(Rect2(p - Vector2(rad, rad * 1.6), Vector2(rad * 2, rad * 2)), Color(1, 0.85, 0.4))
				elif dk == "Passage":
					draw_rect(Rect2(p - Vector2(rad, rad * 1.6), Vector2(rad * 2, rad * 2)), Color(0.75, 0.6, 1.0))
			"brazier":
				if it.active:
					draw_circle(p, rad, Color(1, 0.6, 0.2))
	for g in w.gates:
		if is_instance_valid(g) and g.solid:
			var ri2: int = w.room_at(g.rect.get_center())
			if ri2 >= 0 and visited.has(w.rooms[ri2]["slot"]):
				var gr: Rect2 = g.rect
				draw_rect(Rect2(origin + (gr.position - bb.position) * k, (gr.size * k).max(Vector2(2, 2))), Color(1, 0.35, 0.2) if g.mode == "Breakable" else Color(0.6, 0.5, 1))
	if is_instance_valid(w.boss) and w.arena_room >= 0 and visited.has(w.rooms[w.arena_room]["slot"]):
		var bp: Vector2 = origin + (w.boss.global_position - bb.position) * k
		draw_circle(bp, rad + 1.0, Color(1, 0.25, 0.2))
	if is_instance_valid(w.player):
		var pp: Vector2 = origin + (w.player.global_position - bb.position) * k
		var blink := 0.6 + 0.4 * sin(t * 8.0)
		draw_circle(pp, rad + 0.5, Color(1, 1, 1, blink))
	if big:
		var y := size.y - 4.0
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(4, y), "Explored %d / %d rooms" % [_count_visited(w, visited), w.rooms.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.85, 0.8, 0.75))

func _count_visited(w, visited: Dictionary) -> int:
	var n := 0
	for rm in w.rooms:
		if visited.has(rm["slot"]): n += 1
	return n

func _near_visited(w, i: int, visited: Dictionary) -> bool:
	var r: Rect2 = w.rooms[i]["rect"].grow(4.0)
	for j in w.rooms.size():
		if j != i and visited.has(w.rooms[j]["slot"]) and r.intersects(w.rooms[j]["rect"]):
			return true
	return false
