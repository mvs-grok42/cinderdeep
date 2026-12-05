#!/usr/bin/env python3
"""Bootstrap project/levels/cinderdeep.ldtk (LDtk 1.5.3 JSON, GridVania layout) from tools/ldtk_rooms.py
and the legacy levels/chunks.txt.

    python3 tools/gen_ldtk.py            # refuses to overwrite an existing .ldtk (LDtk owns it after bootstrap)
    python3 tools/gen_ldtk.py --force    # regenerate from scratch (DESTROYS hand edits made in LDtk)
    python3 tools/gen_ldtk.py --out X    # write somewhere else (e.g. to diff against the live file)

Every object is shaped after the samples bundled with LDtk 1.5.3 (extraFiles/samples/*.ldtk) so the
editor opens it without migration. Variants of one slot share worldX/worldY and are stacked on
worldDepth 0/1/2 (PageUp/PageDown in LDtk's world view switches between them).
"""
import json, os, sys, uuid
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ldtk_rooms as R

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
OUT = os.path.join(ROOT, 'project', 'levels', 'cinderdeep.ldtk')
CHUNKS = os.path.join(ROOT, 'project', 'levels', 'chunks.txt')
ATLAS = json.load(open(os.path.join(ROOT, 'project', 'assets', 'atlas.json')))
T = 16
CW, CH = 32, 18
GRID_W, GRID_H = CW * T, CH * T
NS = uuid.UUID('6b1c2a43-5d0e-4c55-9a39-0c1de2e0d7a1')

def iid(*parts):
    return str(uuid.uuid5(NS, '/'.join(str(p) for p in parts)))

_uid = [0]
def uid():
    _uid[0] += 1
    return _uid[0]

# ----------------------------------------------------------------------------- defs: tilesets
TS_TILES = uid(); TS_SPRITES = uid()
tilesets = [
    {"__cWid": 8, "__cHei": 2, "identifier": "Tiles", "uid": TS_TILES, "relPath": "../assets/tiles.png",
     "embedAtlas": None, "pxWid": 128, "pxHei": 32, "tileGridSize": 16, "spacing": 0, "padding": 0, "tags": [],
     "tagsSourceEnumUid": None, "enumTags": [], "customData": [], "savedSelections": [], "cachedPixelData": None},
    {"__cWid": 16, "__cHei": 8, "identifier": "Sprites", "uid": TS_SPRITES, "relPath": "../assets/atlas.png",
     "embedAtlas": None, "pxWid": 256, "pxHei": 128, "tileGridSize": 16, "spacing": 0, "padding": 0, "tags": [],
     "tagsSourceEnumUid": None, "enumTags": [], "customData": [], "savedSelections": [], "cachedPixelData": None},
]
def sprite_rect(name):
    x, y, w, h = ATLAS[name]
    return {"tilesetUid": TS_SPRITES, "x": x, "y": y, "w": w, "h": h}

# ----------------------------------------------------------------------------- defs: enums
enums = []
ENUM = {}
def enum(name, values, colors, tiles=None):
    u = uid()
    enums.append({"identifier": name, "uid": u, "values": [{"id": v, "tileRect": sprite_rect(tiles[i]) if tiles else None, "color": c}
                  for i, (v, c) in enumerate(zip(values, colors))],
                  "iconTilesetUid": TS_SPRITES if tiles else None, "externalRelPath": None, "externalFileChecksum": None, "tags": []})
    ENUM[name] = u
enum("Biome", ["Crypt", "Ramparts"], [0x6FC0A8, 0xFF8A3C])
enum("Music", ["Crypt", "Ramparts", "Title"], [0x6FC0A8, 0xFF8A3C, 0xB0A0C0])
ENEMY_TILES = ["shambler_walk_0", "wisp_fly_0", "archer_aim_0", "shambler_wind_0", "boss_idle_0"]
enum("EnemyKind", ["Shambler", "Wisp", "Archer", "Random", "CinderWarden"], [0x7A9A5A, 0x6FC0E8, 0xC8A050, 0xA0A0A0, 0xFF5A2A], ENEMY_TILES)
enum("LootTable", ["Any", "Weapon", "Skill", "Embers"], [0xFFD27A, 0xE0E0F0, 0x9AD0FF, 0xFF9A3C])
enum("DoorKind", ["Passage", "BiomeExit", "Arrival", "Victory"], [0xB08AE0, 0xFF9A3C, 0x8AB0E0, 0xFFE08A])
enum("Ability", ["WallJump", "Dash"], [0x5BE0B0, 0xFF6A3A])
enum("GateMode", ["Breakable", "Seal"], [0xC07040, 0x8060C0])
enum("DecorKind", ["Torch", "Window"], [0xFFB040, 0x404060])

# ----------------------------------------------------------------------------- defs: field template
FIELD_BASE = {"identifier": "", "doc": None, "__type": "", "uid": 0, "type": "", "isArray": False, "canBeNull": False,
    "arrayMinLength": None, "arrayMaxLength": None, "editorDisplayMode": "NameAndValue", "editorDisplayScale": 1,
    "editorDisplayPos": "Beneath", "editorLinkStyle": "StraightArrow", "editorDisplayColor": None,
    "editorAlwaysShow": False, "editorShowInWorld": True, "editorCutLongValues": True, "editorTextSuffix": None,
    "editorTextPrefix": None, "useForSmartColor": False, "exportToToc": False, "searchable": False, "min": None,
    "max": None, "regex": None, "acceptFileTypes": None, "defaultOverride": None, "textLanguageMode": None,
    "symmetricalRef": False, "autoChainRef": False, "allowOutOfLevelRef": True, "allowedRefs": "OnlySame",
    "allowedRefsEntityUid": None, "allowedRefTags": [], "tilesetUid": None}

def fdef(ident, kind, doc=None, default=None, **kw):
    d = dict(FIELD_BASE); d["identifier"] = ident; d["uid"] = uid(); d["doc"] = doc
    if kind.startswith("Enum:"):
        e = kind[5:]
        d["__type"] = "LocalEnum." + e; d["type"] = "F_Enum(%d)" % ENUM[e]
        if default is not None: d["defaultOverride"] = {"id": "V_String", "params": [default]}
    else:
        d["__type"] = kind
        d["type"] = {"Int": "F_Int", "Float": "F_Float", "Bool": "F_Bool", "String": "F_String", "EntityRef": "F_EntityRef"}[kind]
        if default is not None:
            vid = {"Int": "V_Int", "Float": "V_Float", "Bool": "V_Bool", "String": "V_String"}[kind]
            d["defaultOverride"] = {"id": vid, "params": [default]}
    d.update(kw)
    return d

def finst(fd, value):
    """Field instance, shaped like the samples (realEditorValues carries the raw editor value)."""
    t = fd["__type"]
    if value is None:
        rev = []
    elif t == "Bool":
        rev = [{"id": "V_Bool", "params": [True]}] if value else [None]
    elif t == "Int":
        rev = [{"id": "V_Int", "params": [value]}]
    elif t == "Float":
        rev = [{"id": "V_Float", "params": [value]}]
    elif t == "EntityRef":
        rev = [{"id": "V_String", "params": [value["entityIid"]]}]
    else:
        rev = [{"id": "V_String", "params": [value]}]
    tile = None
    if fd["editorDisplayMode"] == "EntityTile" and value is not None:
        e = [x for x in enums if t == "LocalEnum." + x["identifier"]][0]
        tile = [v["tileRect"] for v in e["values"] if v["id"] == value][0]
    return {"__identifier": fd["identifier"], "__type": t, "__value": value, "__tile": tile, "defUid": fd["uid"],
            "realEditorValues": rev}

# ----------------------------------------------------------------------------- defs: entities
ENT_BASE = {"identifier": "", "uid": 0, "tags": [], "exportToToc": False, "allowOutOfBounds": False, "doc": None,
    "width": 16, "height": 16, "resizableX": False, "resizableY": False, "minWidth": None, "maxWidth": None,
    "minHeight": None, "maxHeight": None, "keepAspectRatio": False, "tileOpacity": 1, "fillOpacity": 0.08,
    "lineOpacity": 1, "hollow": False, "color": "#FFFFFF", "renderMode": "Rectangle", "showName": True,
    "tilesetId": None, "tileRenderMode": "FitInside", "tileRect": None, "uiTileRect": None, "nineSliceBorders": [],
    "maxCount": 0, "limitScope": "PerLevel", "limitBehavior": "MoveLastOne", "pivotX": 0.5, "pivotY": 1, "fieldDefs": []}
entities = []
EDEF = {}
def edef(ident, color, w=16, h=16, sprite=None, fields=(), doc=None, **kw):
    d = dict(ENT_BASE); d.update(identifier=ident, uid=uid(), color=color, width=w, height=h, doc=doc, fieldDefs=list(fields))
    if sprite:
        d.update(renderMode="Tile", tilesetId=TS_SPRITES, tileRect=sprite_rect(sprite), fillOpacity=0, lineOpacity=0)
    d.update(kw)
    entities.append(d); EDEF[ident] = d
    return d

edef("PlayerStart", "#63C74D", 16, 24, "player_idle_0", maxCount=1, doc="Where a run (or a solo level test) begins.")
edef("Door", "#B08AE0", 24, 32, "door", doc="Door. 'target' links to another Door; 'door_id' lets the game re-target the same door in whichever variant was picked.", fields=[
    fdef("target", "EntityRef", "Door this one leads to (any level).", canBeNull=True, editorDisplayMode="RefLinkBetweenCenters",
         editorDisplayPos="Above", editorLinkStyle="CurvedArrow", editorAlwaysShow=True),
    fdef("door_id", "String", "Same id in every variant of the slot.", default="door", editorAlwaysShow=True),
    fdef("kind", "Enum:DoorKind", "Passage = teleport, BiomeExit = to the Sanctum then target, Arrival = spawn marker, Victory = ends the run.", default="Passage", editorAlwaysShow=True)])
edef("Enemy", "#E43B44", 16, 16, "shambler_walk_0", fields=[
    fdef("kind", "Enum:EnemyKind", default="Random", editorAlwaysShow=True, editorDisplayMode="EntityTile"),
    fdef("hp", "Int", "Override max HP (empty = default for kind/biome).", canBeNull=True, min=1),
    fdef("chance", "Float", "Spawn probability per run.", default=0.8, min=0, max=1),
    fdef("elite", "Bool", "Elite: +60% HP, +30% damage, glows.", default=False)])
edef("Chest", "#FFD27A", 16, 16, "icon_chest", fields=[fdef("loot", "Enum:LootTable", default="Any", editorAlwaysShow=True, editorDisplayMode="ValueOnly")])
edef("Checkpoint", "#FF9A3C", 16, 24, "icon_flask", doc="Ember brazier: refills flasks once per run.")
edef("AbilityGate", "#C07040", 16, 64, None, resizableX=True, resizableY=True, pivotX=0, pivotY=0, fillOpacity=0.45,
     doc="Blocks the way. Breakable: smash it with Ember Dash. Seal: dissolves once you own the ability.", fields=[
    fdef("ability", "Enum:Ability", default="Dash", editorAlwaysShow=True, editorDisplayMode="ValueOnly"),
    fdef("mode", "Enum:GateMode", default="Breakable", editorAlwaysShow=True, editorDisplayMode="ValueOnly")])
edef("AbilityPickup", "#5BE0B0", 16, 16, "altar", doc="Permanent ability (kept between runs).", fields=[
    fdef("ability", "Enum:Ability", default="WallJump", editorAlwaysShow=True, editorDisplayMode="ValueOnly")])
edef("BossArena", "#FF5A2A", 64, 64, None, resizableX=True, resizableY=True, pivotX=0, pivotY=0, hollow=True, fillOpacity=0,
     doc="Entering seals the room until every boss inside is dead.", fields=[fdef("boss_name", "String", default="The Cinder Warden")])
edef("EmberCache", "#FF8A3C", 16, 16, "icon_ember", fields=[fdef("amount", "Int", default=7, min=1)])
edef("Food", "#7AE07A", 16, 16, "icon_heart", fields=[fdef("heal", "Int", default=30, min=1)])
edef("Decor", "#806040", 16, 16, None, renderMode="Ellipse", fillOpacity=0.4, fields=[
    fdef("kind", "Enum:DecorKind", default="Torch", editorDisplayMode="ValueOnly")])

# ----------------------------------------------------------------------------- defs: level fields
LF = {}
level_fields = []
for fd in [fdef("biome", "Enum:Biome", "Which biome the room belongs to (also drives the biome auto-tile rules).", default="Crypt",
                editorAlwaysShow=True, useForSmartColor=True, editorDisplayPos="Above", editorDisplayMode="ValueOnly"),
           fdef("music", "Enum:Music", default="Crypt"),
           fdef("difficulty", "Int", "1-5. Scales enemy HP/damage a little.", default=1, min=1, max=5),
           fdef("slot", "String", "Map slot id. Levels with the same slot are variants: same footprint + exits.", default="",
                editorAlwaysShow=True, editorDisplayPos="Above", editorDisplayMode="ValueOnly", editorDisplayScale=2),
           fdef("room_name", "String", "Shown on the map.", default="")]:
    level_fields.append(fd); LF[fd["identifier"]] = fd

# ----------------------------------------------------------------------------- defs: layers
LAYER_BASE = {"__type": "", "identifier": "", "type": "", "uid": 0, "doc": None, "uiColor": None, "gridSize": 16,
    "guideGridWid": 0, "guideGridHei": 0, "displayOpacity": 1, "inactiveOpacity": 1, "hideInList": False,
    "hideFieldsWhenInactive": True, "canSelectWhenInactive": True, "renderInWorldView": True, "pxOffsetX": 0,
    "pxOffsetY": 0, "parallaxFactorX": 0, "parallaxFactorY": 0, "parallaxScaling": True, "requiredTags": [],
    "excludedTags": [], "autoTilesKilledByOtherLayerUid": None, "uiFilterTags": [], "useAsyncRender": False,
    "intGridValues": [], "intGridValuesGroups": [], "autoRuleGroups": [], "autoSourceLayerDefUid": None,
    "tilesetDefUid": None, "tilePivotX": 0, "tilePivotY": 0, "biomeFieldUid": None}
def ldef(ident, typ, **kw):
    d = dict(LAYER_BASE); d.update({"__type": typ, "identifier": ident, "type": typ, "uid": uid()}); d.update(kw)
    return d

RULE_BASE = {"uid": 0, "active": True, "size": 1, "tileRectsIds": [], "alpha": 1, "chance": 1, "breakOnMatch": True,
    "pattern": [], "flipX": False, "flipY": False, "xModulo": 1, "yModulo": 1, "xOffset": 0, "yOffset": 0,
    "tileXOffset": 0, "tileYOffset": 0, "tileRandomXMin": 0, "tileRandomXMax": 0, "tileRandomYMin": 0,
    "tileRandomYMax": 0, "checker": "None", "tileMode": "Single", "pivotX": 0, "pivotY": 0, "outOfBoundsValue": None,
    "invalidated": False, "perlinActive": False, "perlinSeed": 0, "perlinScale": 0.2, "perlinOctaves": 2}
def rule(size, pattern, tile, seed):
    r = dict(RULE_BASE); r.update(uid=uid(), size=size, pattern=pattern, tileRectsIds=[[tile]], perlinSeed=seed)
    return r

def group(name, biome, rules):
    return {"uid": uid(), "name": name, "color": None, "icon": None, "active": True, "isOptional": False, "rules": rules,
            "usesWizard": False, "requiredBiomeValues": [biome], "biomeRequirementMode": 0}

# IntGrid values: 1 solid, 2 one-way platform, 3 spikes, 4 ladder
INTGRID = ldef("Collision", "IntGrid", uiColor="#B86F50", displayOpacity=0.6, intGridValues=[
    {"value": 1, "identifier": "solid", "color": "#5F6C8C", "tile": None, "groupUid": 0},
    {"value": 2, "identifier": "platform", "color": "#C0A080", "tile": None, "groupUid": 0},
    {"value": 3, "identifier": "spikes", "color": "#E04040", "tile": None, "groupUid": 0},
    {"value": 4, "identifier": "ladder", "color": "#E0C060", "tile": None, "groupUid": 0}])
# Tile ids: id = col + row*8 in tiles.png. Row 0 = Crypt, row 1 = Ramparts.
# cols: 0 solid, 1 solid top, 2 platform, 3 spikes, 4/5 back wall, 6 torch wall, 7 ladder
TILE_RULES = {}   # biome -> [(rule_uid, kind)]
tiles_groups, bg_groups = [], []
for bi, b in enumerate(["Crypt", "Ramparts"]):
    o = bi * 8
    rs = [rule(1, [4], o + 7, 101 + bi), rule(1, [3], o + 3, 111 + bi), rule(1, [2], o + 2, 121 + bi),
          rule(3, [0, -1, 0, 0, 1, 0, 0, 0, 0], o + 1, 131 + bi), rule(1, [1], o + 0, 141 + bi)]
    TILE_RULES[b] = rs
    tiles_groups.append(group(b + " tiles", b, rs))
    bg_groups.append(group(b + " back wall", b, [rule(1, [-1], o + 4, 151 + bi)]))
LAYER_TILES = ldef("Tiles", "AutoLayer", uiColor="#5A6988", autoSourceLayerDefUid=INTGRID["uid"], tilesetDefUid=TS_TILES,
                   autoRuleGroups=tiles_groups, biomeFieldUid=LF["biome"]["uid"])
LAYER_BG = ldef("Background", "AutoLayer", uiColor="#3A3F58", autoSourceLayerDefUid=INTGRID["uid"], tilesetDefUid=TS_TILES,
                autoRuleGroups=bg_groups, biomeFieldUid=LF["biome"]["uid"], renderInWorldView=True)
LAYER_ENT = ldef("Entities", "Entities", uiColor="#0099DB", inactiveOpacity=0.8)
layers = [LAYER_ENT, INTGRID, LAYER_TILES, LAYER_BG]   # LDtk lists top-most first

# ----------------------------------------------------------------------------- legacy chunks
def load_chunks():
    chunks, cur = {}, None
    for line in open(CHUNKS):
        line = line.rstrip('\n')
        if line.startswith(';'): continue
        if line.startswith('@chunk'):
            cur = line.split()[1]; chunks[cur] = []
        elif cur and line: chunks[cur].append(line)
    return chunks

# ----------------------------------------------------------------------------- room shaping
def shape(rows, w, exits, mirror=False, patch=()):
    g = [list(r.ljust(w, '.')[:w]) for r in rows[:CH]]
    while len(g) < CH: g.append(['.'] * w)
    if mirror:
        g = [r[::-1] for r in g]
    for x, y, ch in patch:
        g[y][x] = ch
    for x in range(w):
        g[0][x] = g[16][x] = g[17][x] = '#'
    for y in range(CH):
        g[y][0] = g[y][w - 1] = '#'
    for y in range(12, 16):
        if 'L' in exits:
            g[y][0] = '.'
            if g[y][1] == '#': g[y][1] = '.'
        if 'R' in exits:
            g[y][w - 1] = '.'
            if g[y][w - 2] == '#': g[y][w - 2] = '.'
    if 'U' in exits:
        for y in range(0, 16):
            for x in range(14, 18):
                if g[y][x] in '#^' or (y >= 13 and g[y][x] not in '.=H'):
                    g[y][x] = '.'
            g[y][15] = g[y][16] = 'H'
        for x in range(13, 19):
            if g[15][x] == '^': g[15][x] = '.'
    if 'D' in exits:
        for x in range(14, 18):
            g[16][x] = g[17][x] = '.'
            for y in range(12, 16):
                if g[y][x] not in '.=H': g[y][x] = '.'
        for y in range(12, 18):
            g[y][15] = g[y][16] = 'H'
    return g

def intgrid(g):
    return [{'#': 1, '=': 2, '^': 3, 'H': 4}.get(c, 0) for row in g for c in row]

def auto_tiles(ig, w, biome):
    """Pre-compute what the AutoLayer rules produce, in LDtk's autoLayerTiles format, so the file is
    complete before LDtk ever opens it (LDtk re-runs the rules itself whenever they change)."""
    rs = TILE_RULES[biome]; o = 0 if biome == "Crypt" else 8
    tiles, bg = [], []
    bg_rule = [g for g in bg_groups if g["requiredBiomeValues"] == [biome]][0]["rules"][0]
    for cy in range(CH):
        for cx in range(w):
            v = ig[cy * w + cx]; cid = cx + cy * w
            def put(lst, r, t):
                lst.append({"px": [cx * T, cy * T], "src": [(t % 8) * T, (t // 8) * T], "f": 0, "t": t, "d": [r["uid"], cid], "a": 1})
            if v != 1: put(bg, bg_rule, o + 4)
            if v == 4: put(tiles, rs[0], o + 7)
            elif v == 3: put(tiles, rs[1], o + 3)
            elif v == 2: put(tiles, rs[2], o + 2)
            elif v == 1:
                above = ig[(cy - 1) * w + cx] if cy > 0 else 0
                if above != 1: put(tiles, rs[3], o + 1)
                else: put(tiles, rs[4], o + 0)
    return tiles, bg

# ----------------------------------------------------------------------------- build levels
CHUNK_SRC = load_chunks()
SLOT = {s[0]: dict(zip(("id", "name", "biome", "gx", "gy", "w", "exits", "diff"), s)) for s in R.SLOTS}
levels = []
door_index = {}     # (slot, variant_idx, door_id) -> (entity iid, layer iid, level iid)
pending_refs = []   # (field instance dict, target slot, door_id)
uid_level = [0]

def ent_inst(defn, cx, cy, level_iid, wx, wy, fields, w=None, h=None, key=None):
    w = w or defn["width"]; h = h or defn["height"]
    if defn["pivotY"] == 1:
        px = [cx * T + T // 2, (cy + 1) * T]
        grid = [px[0] // T, (px[1] - 1) // T]
    else:
        px = [cx * T, cy * T]; grid = [cx, cy]
    tile = defn["tileRect"]
    return {"__identifier": defn["identifier"], "__grid": grid, "__pivot": [defn["pivotX"], defn["pivotY"]], "__tags": [],
            "__tile": dict(tile) if tile else None, "__smartColor": defn["color"], "iid": iid(level_iid, key or (defn["identifier"], cx, cy)),
            "width": w, "height": h, "defUid": defn["uid"], "px": px, "fieldInstances": fields,
            "__worldX": wx + px[0], "__worldY": wy + px[1]}

def fields_for(defn, values):
    return [finst(fd, values.get(fd["identifier"], (fd["defaultOverride"] or {"params": [None]})["params"][0])) for fd in defn["fieldDefs"]]

for sid, variants in R.VARIANTS.items():
    s = SLOT[sid]
    w = CW * s["w"]
    for vi, v in enumerate(variants):
        letter = "ABC"[vi]
        if "rows" in v:
            rows = v["rows"]
            if v.get("mirror"): pass
        else:
            rows = CHUNK_SRC[v["src"]]
        for r in rows:
            assert len(r) == w, (sid, letter, len(r), r)
        g = shape(rows, w, s["exits"], mirror=v.get("mirror", False), patch=v.get("patch", ()))
        ident = "%s_%s_%s" % (sid, s["name"].replace("'", "").replace(" ", ""), letter)
        liid = iid("level", ident)
        wx, wy = s["gx"] * GRID_W, s["gy"] * GRID_H
        ig = intgrid(g)
        tiles, bg = auto_tiles(ig, w, s["biome"])
        ents = []
        gate_seen = set()
        for cy in range(CH):
            for cx in range(w):
                c = g[cy][cx]
                E = None; vals = {}
                if c == 'P': E = "PlayerStart"
                elif c in 'efarB':
                    E = "Enemy"; vals = {"kind": {"e": "Shambler", "f": "Wisp", "a": "Archer", "r": "Random", "B": "CinderWarden"}[c]}
                    if c == 'B': vals.update(chance=1.0, hp=None)
                    elif s["diff"] >= 4 and c == 'r': vals["elite"] = True
                elif c in 'ckm':
                    E = "Chest"; vals = {"loot": {"c": "Any", "k": "Skill", "m": "Weapon"}[c]}
                elif c == '$': E = "EmberCache"
                elif c == '+': E = "Food"
                elif c == 't': E = "Decor"; vals = {"kind": "Torch"}
                elif c == 'w': E = "Decor"; vals = {"kind": "Window"}
                elif c == 'K': E = "Checkpoint"
                elif c == 'A': E = "AbilityPickup"; vals = {"ability": v["ability"]}
                elif c in 'DX':
                    E = "Door"
                    door_id, kind, tgt = v["doors"][c]
                    vals = {"door_id": door_id, "kind": kind, "target": None}
                elif c == 'G' and (cx, cy) not in gate_seen:
                    x2, y2 = cx, cy
                    while x2 + 1 < w and g[cy][x2 + 1] == 'G': x2 += 1
                    while y2 + 1 < CH and g[y2 + 1][cx] == 'G': y2 += 1
                    for yy in range(cy, y2 + 1):
                        for xx in range(cx, x2 + 1): gate_seen.add((xx, yy))
                    ab, mode = v["gate"]
                    d = EDEF["AbilityGate"]
                    ents.append(ent_inst(d, cx, cy, liid, wx, wy, fields_for(d, {"ability": ab, "mode": mode}),
                                         (x2 - cx + 1) * T, (y2 - cy + 1) * T))
                if E:
                    d = EDEF[E]
                    if E == "Enemy":
                        d = dict(d); d["tileRect"] = sprite_rect(ENEMY_TILES[["Shambler", "Wisp", "Archer", "Random", "CinderWarden"].index(vals["kind"])])
                    e = ent_inst(d, cx, cy, liid, wx, wy, fields_for(EDEF[E], vals),
                                 32 if vals.get("kind") == "CinderWarden" else None, 32 if vals.get("kind") == "CinderWarden" else None)
                    if E == "Door":
                        door_index[(sid, vi, vals["door_id"])] = (e["iid"], iid(liid, "Entities"), liid)
                        if tgt: pending_refs.append((e["fieldInstances"][0], tgt, vals["door_id"] if tgt != "R1" or True else None))
                    ents.append(e)
        if v.get("arena"):
            d = EDEF["BossArena"]
            ents.append(ent_inst(d, 3, 1, liid, wx, wy, fields_for(d, {}), (w - 4) * T, 15 * T))
        if s["biome"] == "Ramparts" and sid != "R7":
            pass
        lvl_fields = [finst(LF["biome"], s["biome"]), finst(LF["music"], s["biome"]), finst(LF["difficulty"], s["diff"]),
                      finst(LF["slot"], sid), finst(LF["room_name"], s["name"])]
        def linst(defn, extra):
            base = {"__identifier": defn["identifier"], "__type": defn["type"], "__cWid": w, "__cHei": CH, "__gridSize": T,
                    "__opacity": defn["displayOpacity"], "__pxTotalOffsetX": 0, "__pxTotalOffsetY": 0,
                    "__tilesetDefUid": defn["tilesetDefUid"], "__tilesetRelPath": "../assets/tiles.png" if defn["tilesetDefUid"] else None,
                    "iid": iid(liid, defn["identifier"]), "levelId": uid_level[0], "layerDefUid": defn["uid"], "pxOffsetX": 0,
                    "pxOffsetY": 0, "visible": True, "optionalRules": [], "intGridCsv": [], "autoLayerTiles": [],
                    "seed": 1000 + uid_level[0] * 7 + defn["uid"], "overrideTilesetUid": None, "gridTiles": [], "entityInstances": []}
            base.update(extra); return base
        layer_insts = [linst(LAYER_ENT, {"entityInstances": ents}), linst(INTGRID, {"intGridCsv": ig}),
                       linst(LAYER_TILES, {"autoLayerTiles": tiles}), linst(LAYER_BG, {"autoLayerTiles": bg})]
        levels.append({"identifier": ident, "iid": liid, "uid": uid_level[0], "worldX": wx, "worldY": wy, "worldDepth": vi,
                       "pxWid": w * T, "pxHei": CH * T, "__bgColor": "#1E2233" if s["biome"] == "Crypt" else "#2A1716",
                       "bgColor": "#1E2233" if s["biome"] == "Crypt" else "#2A1716", "useAutoIdentifier": False,
                       "bgRelPath": None, "bgPos": None, "bgPivotX": 0.5, "bgPivotY": 0.5,
                       "__smartColor": "#B0DCCF" if s["biome"] == "Crypt" else "#FFBF94", "__bgPos": None,
                       "externalRelPath": None, "fieldInstances": lvl_fields, "layerInstances": layer_insts, "__neighbours": []})
        uid_level[0] += 1

# Door refs point at variant A's matching door of the target slot. Arrival <-> BiomeExit use their own ids.
TARGET_DOOR = {("C7", "exit"): "gate", ("R1", "gate"): "exit", ("C1", "lift"): "lift", ("C7", "lift"): "lift"}
WORLD_IID = iid("world")
for fi, tgt_slot, my_id in pending_refs:
    pass
# resolve: need source slot for TARGET_DOOR lookup -> rebuild from levels
for lv in levels:
    sid = [f["__value"] for f in lv["fieldInstances"] if f["__identifier"] == "slot"][0]
    for e in lv["layerInstances"][0]["entityInstances"]:
        if e["__identifier"] != "Door": continue
        f = {x["__identifier"]: x for x in e["fieldInstances"]}
        my = f["door_id"]["__value"]
        var = [v for v in R.VARIANTS[sid] if 'doors' in v][0]
        spec = [d for d in var["doors"].values() if d[0] == my][0]
        tgt_slot = spec[2]
        if not tgt_slot: continue
        tid = TARGET_DOOR.get((sid, my), my)
        ent, lay, lev = door_index[(tgt_slot, 0, tid)]
        val = {"entityIid": ent, "layerIid": lay, "levelIid": lev, "worldIid": WORLD_IID}
        f["target"].update(finst(EDEF["Door"]["fieldDefs"][0], val))

# neighbours (LDtk recomputes these on save; filled here for completeness)
def rect(l): return (l["worldX"], l["worldY"], l["worldX"] + l["pxWid"], l["worldY"] + l["pxHei"])
for a in levels:
    ax0, ay0, ax1, ay1 = rect(a)
    for b in levels:
        if a is b: continue
        bx0, by0, bx1, by1 = rect(b)
        d = None
        if abs(a["worldDepth"] - b["worldDepth"]) == 1:
            if ax0 < bx1 and bx0 < ax1 and ay0 < by1 and by0 < ay1:
                d = "<" if b["worldDepth"] < a["worldDepth"] else ">"
        elif a["worldDepth"] == b["worldDepth"]:
            hx = ax0 < bx1 and bx0 < ax1; vy = ay0 < by1 and by0 < ay1
            if hx and by1 == ay0: d = "n"
            elif hx and by0 == ay1: d = "s"
            elif vy and bx1 == ax0: d = "w"
            elif vy and bx0 == ax1: d = "e"
            elif bx1 == ax0 and by1 == ay0: d = "nw"
            elif bx0 == ax1 and by1 == ay0: d = "ne"
            elif bx1 == ax0 and by0 == ay1: d = "sw"
            elif bx0 == ax1 and by0 == ay1: d = "se"
        if d: a["__neighbours"].append({"levelIid": b["iid"], "dir": d})

project = {
    "__header__": {"fileType": "LDtk Project JSON", "app": "LDtk", "doc": "https://ldtk.io/json",
                   "schema": "https://ldtk.io/files/JSON_SCHEMA.json", "appAuthor": "Sebastien 'deepnight' Benard",
                   "appVersion": "1.5.3", "url": "https://ldtk.io"},
    "iid": iid("project"), "jsonVersion": "1.5.3", "appBuildId": 473702, "nextUid": _uid[0] + 1,
    "identifierStyle": "Capitalize", "toc": [], "worldLayout": "GridVania", "worldGridWidth": GRID_W,
    "worldGridHeight": GRID_H, "defaultLevelWidth": GRID_W, "defaultLevelHeight": GRID_H, "defaultPivotX": 0,
    "defaultPivotY": 0, "defaultGridSize": T, "defaultEntityWidth": 16, "defaultEntityHeight": 16,
    "bgColor": "#140C16", "defaultLevelBgColor": "#1E2233", "minifyJson": True, "externalLevels": False,
    "exportTiled": False, "simplifiedExport": False, "imageExportMode": "None", "exportLevelBg": True,
    "pngFilePattern": None, "backupOnSave": False, "backupLimit": 10, "backupRelPath": None,
    "levelNamePattern": "%world_Level_%idx",
    "tutorialDesc": "Cinderdeep GridVania. Each map slot (level field 'slot') has 2-3 variants stacked on world depths 0/1/2 "
                    "(PageUp/PageDown in world view). Variants of a slot must keep the same size and exit openings. "
                    "Run tools/check_ldtk.py after editing.",
    "customCommands": [], "flags": ["IgnoreBackupSuggest"],
    "defs": {"layers": layers, "entities": entities, "tilesets": tilesets, "enums": enums, "externalEnums": [],
             "levelFields": level_fields},
    "levels": levels, "worlds": [], "dummyWorldIid": WORLD_IID,
}

if __name__ == "__main__":
    out = OUT
    if "--out" in sys.argv: out = sys.argv[sys.argv.index("--out") + 1]
    if os.path.exists(out) and out == OUT and "--force" not in sys.argv:
        sys.exit("refusing to overwrite %s (LDtk owns it now). Use --force to regenerate from tools/ldtk_rooms.py." % out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w") as f:
        json.dump(project, f, separators=(",", ":"))
    nslots = len(R.VARIANTS)
    print("wrote %s: %d levels (%d slots), %d entity defs, %d enums" % (out, len(levels), nslots, len(entities), len(enums)))
