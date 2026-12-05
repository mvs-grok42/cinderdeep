extends RefCounted
## Runtime LDtk loader (LDtk 1.5.3 JSON, GridVania). Reads res://levels/cinderdeep.ldtk at startup, so a level
## edited in LDtk is picked up by simply re-running / re-exporting the game: no editor import step, no plugin,
## identical behaviour in the editor, on desktop and in the web build.
##
## Output (plain Dictionaries, cheap to keep around):
##   levels[i] = {id, iid, slot, biome, music, difficulty, room_name, depth, rect: Rect2 (world px), cw, ch,
##                grid: PackedByteArray (IntGrid, row-major), tiles: Array[[cx, cy, src_col, src_row]],
##                bg: Array[...same...], entities: Array[{id, iid, pos: Vector2 (world px, pivot point),
##                rect: Rect2 (world px), fields: Dictionary}] }
##   slots[slot] = Array[int] (level indices = the slot's variants, in file order)
##   entity_index[iid] = [level index, entity index]

const PATH := "res://levels/cinderdeep.ldtk"

var levels: Array = []
var slots: Dictionary = {}
var entity_index: Dictionary = {}
var grid_size := Vector2i(512, 288)
var tile_size := 16
var ok := false
var error := ""

func load_project(path: String = PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		error = "cannot open %s" % path
		push_error(error)
		return false
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		error = "%s is not valid JSON" % path
		push_error(error)
		return false
	if str(d.get("worldLayout", "")) != "GridVania":
		push_warning("LDtk world layout is %s, expected GridVania" % d.get("worldLayout"))
	grid_size = Vector2i(int(d.get("worldGridWidth", 512)), int(d.get("worldGridHeight", 288)))
	tile_size = int(d.get("defaultGridSize", 16))
	var raw: Array = d.get("levels", [])
	if raw.is_empty():
		for w in d.get("worlds", []):
			raw.append_array(w.get("levels", []))
	for lv in raw:
		_add_level(lv)
	ok = not levels.is_empty()
	return ok

static func _fields(arr) -> Dictionary:
	var out := {}
	if arr is Array:
		for fi in arr:
			out[str(fi["__identifier"])] = fi["__value"]
	return out

func _add_level(lv: Dictionary) -> void:
	var fields := _fields(lv.get("fieldInstances", []))
	var wx := float(lv["worldX"])
	var wy := float(lv["worldY"])
	var L := {
		"id": str(lv["identifier"]), "iid": str(lv["iid"]), "depth": int(lv.get("worldDepth", 0)),
		"rect": Rect2(wx, wy, float(lv["pxWid"]), float(lv["pxHei"])),
		"biome": str(fields.get("biome", "Crypt")) if fields.get("biome") != null else "Crypt",
		"music": str(fields.get("music", "")).to_lower() if fields.get("music") != null else "",
		"difficulty": int(fields.get("difficulty", 1)) if fields.get("difficulty") != null else 1,
		"slot": str(fields.get("slot", "")) if fields.get("slot") != null else "",
		"room_name": str(fields.get("room_name", "")) if fields.get("room_name") != null else "",
		"cw": 0, "ch": 0, "grid": PackedByteArray(), "tiles": [], "bg": [], "entities": [],
	}
	if L["slot"] == "":   # fall back to the GridVania cell
		L["slot"] = "%d_%d" % [int(wx) / grid_size.x, int(wy) / grid_size.y]
	if L["room_name"] == "":
		L["room_name"] = L["id"]
	var idx := levels.size()
	for li in lv.get("layerInstances", []):
		var ident := str(li["__identifier"])
		match str(li["__type"]):
			"IntGrid":
				if ident == "Collision" or L["cw"] == 0:
					L["cw"] = int(li["__cWid"])
					L["ch"] = int(li["__cHei"])
					var csv: Array = li["intGridCsv"]
					var g := PackedByteArray()
					g.resize(csv.size())
					for i in csv.size():
						g[i] = int(csv[i])
					L["grid"] = g
			"AutoLayer", "Tiles":
				var src: Array = li["autoLayerTiles"] if str(li["__type"]) == "AutoLayer" else li["gridTiles"]
				var ts := float(li["__gridSize"])
				var out := []
				for t in src:
					out.append([int(t["px"][0] / ts), int(t["px"][1] / ts), int(t["src"][0] / ts), int(t["src"][1] / ts)])
				L["bg" if ident == "Background" else "tiles"] = out
			"Entities":
				for e in li["entityInstances"]:
					var pv: Array = e["__pivot"]
					var pos := Vector2(wx + float(e["px"][0]), wy + float(e["px"][1]))
					var sz := Vector2(float(e["width"]), float(e["height"]))
					var r := Rect2(pos - Vector2(float(pv[0]) * sz.x, float(pv[1]) * sz.y), sz)
					entity_index[str(e["iid"])] = [idx, L["entities"].size()]
					L["entities"].append({"id": str(e["__identifier"]), "iid": str(e["iid"]), "pos": pos, "rect": r,
						"fields": _fields(e.get("fieldInstances", []))})
	levels.append(L)
	if not slots.has(L["slot"]):
		slots[L["slot"]] = []
	slots[L["slot"]].append(idx)

func level_by_id(id: String) -> int:
	for i in levels.size():
		if levels[i]["id"] == id or levels[i]["iid"] == id:
			return i
	return -1

func slots_for_biome(biome: String) -> Array:
	var out := []
	for s in slots:
		if levels[slots[s][0]]["biome"] == biome:
			out.append(s)
	out.sort()
	return out

## IntGrid value at a cell of level i (0 outside).
func cell(i: int, cx: int, cy: int) -> int:
	var L: Dictionary = levels[i]
	if cx < 0 or cy < 0 or cx >= L["cw"] or cy >= L["ch"]:
		return 0
	return L["grid"][cy * L["cw"] + cx]

## Resolve a Door target to the door actually present in this run: same level if it was picked, otherwise the
## door with the same door_id in whichever variant of the target slot was picked. Returns {} if none.
func resolve_door(target, chosen: Dictionary) -> Dictionary:
	if not (target is Dictionary) or not entity_index.has(str(target.get("entityIid", ""))):
		return {}
	var at: Array = entity_index[str(target["entityIid"])]
	var L: Dictionary = levels[at[0]]
	var e: Dictionary = L["entities"][at[1]]
	var want := str(e["fields"].get("door_id", ""))
	var slot: String = L["slot"]
	var li: int = chosen.get(slot, at[0])
	for e2 in levels[li]["entities"]:
		if e2["id"] == "Door" and str(e2["fields"].get("door_id", "")) == want:
			return {"level": li, "slot": slot, "door_id": want, "pos": e2["pos"], "biome": levels[li]["biome"]}
	return {"level": at[0], "slot": slot, "door_id": want, "pos": e["pos"], "biome": L["biome"]}
