extends Node
## Global state: input map, item tables, persistent save (user:// -> IndexedDB on web), run state.

const SAVE_PATH := "user://cinderdeep_save.json"
const TILE := 16
const CHUNK_H := 18

const BIOMES := [
	{"name": "Sunken Crypt", "music": "crypt", "clear": Color(0.07, 0.07, 0.11), "chunks": 5},
	{"name": "Ember Ramparts", "music": "ramparts", "clear": Color(0.10, 0.05, 0.05), "chunks": 5},
]

# Melee weapons. Each hit: damage, startup, active, recovery (seconds), hitbox size, forward lunge.
const WEAPONS := {
	"sword": {"name": "Ashen Sword", "icon": "icon_sword", "color": Color(1, 0.95, 0.8),
		"desc": "Balanced 3-hit combo. Last hit staggers.",
		"hits": [
			{"dmg": 10, "startup": 0.07, "active": 0.10, "recovery": 0.14, "size": Vector2(28, 22), "lunge": 50},
			{"dmg": 11, "startup": 0.07, "active": 0.10, "recovery": 0.14, "size": Vector2(28, 22), "lunge": 50},
			{"dmg": 20, "startup": 0.12, "active": 0.12, "recovery": 0.28, "size": Vector2(32, 26), "lunge": 90}]},
	"spear": {"name": "Wardens' Spear", "icon": "icon_spear", "color": Color(0.8, 0.9, 1.0),
		"desc": "Long reach, slower 2-hit thrusts.",
		"hits": [
			{"dmg": 15, "startup": 0.13, "active": 0.12, "recovery": 0.20, "size": Vector2(46, 12), "lunge": 70},
			{"dmg": 25, "startup": 0.16, "active": 0.14, "recovery": 0.32, "size": Vector2(52, 14), "lunge": 130}]},
	"daggers": {"name": "Twin Fangs", "icon": "icon_daggers", "color": Color(1, 0.6, 0.6),
		"desc": "Very fast. Double damage from behind.",
		"hits": [
			{"dmg": 6, "startup": 0.04, "active": 0.07, "recovery": 0.07, "size": Vector2(22, 18), "lunge": 40},
			{"dmg": 6, "startup": 0.04, "active": 0.07, "recovery": 0.07, "size": Vector2(22, 18), "lunge": 40},
			{"dmg": 13, "startup": 0.06, "active": 0.08, "recovery": 0.18, "size": Vector2(24, 20), "lunge": 80}]},
}

const SKILLS := {
	"bow": {"name": "Hunter's Bow", "icon": "icon_bow", "cooldown": 0.7, "desc": "Fires an arrow (12 dmg)."},
	"firebomb": {"name": "Firebomb", "icon": "icon_firebomb", "cooldown": 6.0, "desc": "Thrown blast (35 dmg area)."},
}

const UNLOCKS := [
	{"id": "flask2", "name": "Second Flask", "desc": "+1 health flask every run", "cost": 20, "req": ""},
	{"id": "vitality", "name": "Ember Heart", "desc": "+25 max health", "cost": 30, "req": ""},
	{"id": "start_spear", "name": "Spear Blueprint", "desc": "Start runs with the Wardens' Spear", "cost": 25, "req": ""},
	{"id": "start_bow", "name": "Bow Blueprint", "desc": "Start runs with the Hunter's Bow", "cost": 25, "req": ""},
	{"id": "flask3", "name": "Third Flask", "desc": "+1 more health flask", "cost": 45, "req": "flask2"},
]

var save := {"unlocks": {}, "runs": 0, "wins": 0, "best_time": 0.0, "total_kills": 0}
var run := {}
var chunks := []           # parsed chunk templates
var is_web := false
var safe := {"top": 0.0, "right": 0.0, "bottom": 0.0, "left": 0.0}
var touch_mode := false
var debug_param := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	is_web = OS.has_feature("web")
	touch_mode = DisplayServer.is_touchscreen_available()
	_setup_input()
	load_save()
	_load_chunks()
	if is_web:
		var q = JavaScriptBridge.eval("(new URLSearchParams(location.search)).get('debug') || ''")
		debug_param = str(q) if q != null else ""
	get_viewport().size_changed.connect(refresh_safe_area)
	refresh_safe_area()

# ------------------------------------------------------------------ input
func _key(action: String, keys: Array, joy_buttons: Array = [], joy_axis: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in joy_buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(action, j)
	if joy_axis.size() == 2:
		var a := InputEventJoypadMotion.new()
		a.axis = joy_axis[0]
		a.axis_value = joy_axis[1]
		InputMap.action_add_event(action, a)

func _setup_input() -> void:
	_key("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [JOY_AXIS_LEFT_X, -1.0])
	_key("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [JOY_AXIS_LEFT_X, 1.0])
	_key("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [JOY_AXIS_LEFT_Y, -1.0])
	_key("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [JOY_AXIS_LEFT_Y, 1.0])
	_key("jump", [KEY_SPACE, KEY_Z], [JOY_BUTTON_A])
	_key("attack", [KEY_J, KEY_X], [JOY_BUTTON_X])
	_key("roll", [KEY_L, KEY_C, KEY_SHIFT], [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER])
	_key("skill", [KEY_K, KEY_V], [], [JOY_AXIS_TRIGGER_RIGHT, 1.0])
	_key("heal", [KEY_Q, KEY_H], [JOY_BUTTON_LEFT_SHOULDER])
	_key("interact", [KEY_E, KEY_F], [JOY_BUTTON_Y])
	_key("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])

# ------------------------------------------------------------------ save
func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for k in d:
			save[k] = d[k]

func write_save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save))
		f.close()   # on web, closing the file syncs it to IndexedDB

func has_unlock(id: String) -> bool:
	return save["unlocks"].has(id)

func reset_save() -> void:
	save = {"unlocks": {}, "runs": 0, "wins": 0, "best_time": 0.0, "total_kills": 0}
	write_save()

# ------------------------------------------------------------------ run
func new_run() -> void:
	var flasks := 1 + (1 if has_unlock("flask2") else 0) + (1 if has_unlock("flask3") else 0)
	var max_hp := 100 + (25 if has_unlock("vitality") else 0)
	run = {
		"seed": randi(), "biome": 0, "hp": max_hp, "max_hp": max_hp,
		"flasks": flasks, "max_flasks": flasks, "embers": 0, "embers_total": 0,
		"weapon": "spear" if has_unlock("start_spear") else "sword",
		"skill": "bow" if has_unlock("start_bow") else "",
		"kills": 0, "time": 0.0, "victory": false, "spent": 0,
	}
	save["runs"] = int(save["runs"]) + 1
	write_save()

func add_embers(n: int) -> void:
	run["embers"] = int(run["embers"]) + n
	run["embers_total"] = int(run["embers_total"]) + n

# ------------------------------------------------------------------ level chunks
func _load_chunks() -> void:
	var f := FileAccess.open("res://levels/chunks.txt", FileAccess.READ)
	if f == null:
		push_error("chunks.txt missing")
		return
	var cur = null
	for raw in f.get_as_text().split("\n"):
		var line: String = raw.strip_edges(false, true)
		if line.begins_with(";"):
			continue
		if line.begins_with("@chunk"):
			var parts := line.split(" ", false)
			cur = {"name": parts[1], "biome": "any", "kind": "normal", "rows": []}
			for p in parts.slice(2):
				var kv := p.split("=")
				if kv.size() == 2:
					cur[kv[0]] = kv[1]
			chunks.append(cur)
		elif cur != null and line.length() > 0:
			cur["rows"].append(line)
	for c in chunks:
		var w := 0
		for r in c["rows"]:
			w = maxi(w, r.length())
		c["w"] = w

func chunks_for(biome: int, kind: String) -> Array:
	var out := []
	for c in chunks:
		if c["kind"] == kind and (c["biome"] == "any" or int(c["biome"]) == biome):
			out.append(c)
	return out

# ------------------------------------------------------------------ web helpers
func refresh_safe_area() -> void:
	if not is_web:
		return
	var js := "(function(){var d=document.createElement('div');d.style.cssText='position:fixed;top:0;left:0;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.appendChild(d);var s=getComputedStyle(d);var r=[s.paddingTop,s.paddingRight,s.paddingBottom,s.paddingLeft].map(parseFloat);d.remove();r.push(window.innerHeight);return JSON.stringify(r);})()"
	var res = JavaScriptBridge.eval(js)
	if res == null:
		return
	var a = JSON.parse_string(str(res))
	if not (a is Array) or a.size() < 5 or float(a[4]) <= 0.0:
		return
	var scale := get_viewport().get_visible_rect().size.y / float(a[4])
	safe = {"top": a[0] * scale, "right": a[1] * scale, "bottom": a[2] * scale, "left": a[3] * scale}

func publish_debug(d: Dictionary) -> void:
	if is_web:
		JavaScriptBridge.eval("window.__cinder=" + JSON.stringify(d) + ";")
