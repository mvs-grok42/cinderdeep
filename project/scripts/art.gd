extends Node
## Loads the generated sprite atlas (assets/atlas.png + atlas.json) and hands out AtlasTextures.

var atlas: Texture2D
var tiles: Texture2D
var rects := {}
var _cache := {}

func _ready() -> void:
	atlas = load("res://assets/atlas.png")
	tiles = load("res://assets/tiles.png")
	var f := FileAccess.open("res://assets/atlas.json", FileAccess.READ)
	if f:
		rects = JSON.parse_string(f.get_as_text())

func tex(sprite_name: String) -> Texture2D:
	if _cache.has(sprite_name):
		return _cache[sprite_name]
	if not rects.has(sprite_name):
		push_warning("missing sprite " + sprite_name)
		return null
	var r: Array = rects[sprite_name]
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = Rect2(r[0], r[1], r[2], r[3])
	_cache[sprite_name] = at
	return at

func frames(prefix: String) -> Array:
	var out := []
	var i := 0
	while rects.has("%s_%d" % [prefix, i]):
		out.append(tex("%s_%d" % [prefix, i]))
		i += 1
	return out
