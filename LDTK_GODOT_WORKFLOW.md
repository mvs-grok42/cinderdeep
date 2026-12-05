# Cinderdeep: the LDtk + Godot GridVania workflow

*Version 0.2, December 5, 2026. LDtk 1.5.3, Godot 4.7.2.*

Cinderdeep's world is authored in **LDtk** and played in **Godot**. LDtk is where you edit rooms. Godot reads
the `.ldtk` file directly when the game starts, so the loop is: **edit in LDtk, press Ctrl+S, run the game.**
You don't need an import step, a plugin, or any regenerated scenes.

| What | Where |
|---|---|
| LDtk project (the one source of truth for rooms) | `project/levels/cinderdeep.ldtk` |
| Tilesets used by LDtk *and* the game | `project/assets/tiles.png` (8x2 tiles of 16 px), `project/assets/atlas.png` (sprites/icons) |
| Runtime loader | `project/scripts/ldtk_loader.gd` |
| Builds rooms, doors, gates, map from loaded levels | `project/scripts/world.gd`, `gate.gd`, `map_view.gd` |
| Validator (structure, variants, links, reachability) | `tools/check_ldtk.py` |
| One-time bootstrap generator (old chunks to LDtk) | `tools/gen_ldtk.py` + `tools/ldtk_rooms.py` |
| Play one level | `tools/play_level.sh <LevelIdentifier>` |
| Build, test, export | `tools/build.sh [--test] [--linux] [--assets]` |

LDtk 1.5.3 and Godot 4.7.2 both run from the GameDev Google Drive folder (`/home/box/gdrive-gamedev`). Nothing
is installed into `/workspace`.

---

## Why a custom loader instead of godot-ldtk-importer

I tried godot-ldtk-importer **v2.0.1** on Godot 4.7.2 with this project. It imported all 32 levels as `.scn`
scenes with TileMapLayers, but:

- every level load warned `invalid UID ... tileset_16px.res`;
- entities aren't instantiated unless you write per-entity post-import scripts;
- it's an editor-only import plugin that targets Godot 4.3, so every LDtk save means another reimport;
- variants are baked into separate scenes, but Cinderdeep picks a variant **per slot per run** at runtime.

The custom loader (`ldtk_loader.gd`, about 150 lines) reads the JSON at startup. It's the same code path in the
editor, the desktop export and the web export. It needs no reimport, it handles `EntityRef` door links, and it
uses LDtk's own `autoLayerTiles` for the visuals. If that layer is missing, it computes tiles from the IntGrid.
The `.ldtk` file ships inside the export (export filter `*.json,*.txt,*.ldtk`) and adds about 1.6 MB to the
pack, or about 0.2 MB gzipped.

---

## Step 1: open the project

```bash
/tmp/ldtk-x/squashfs-root/ldtk --no-sandbox /workspace/roguelite/project/levels/cinderdeep.ldtk
# (the LDtk AppImage from Drive, extracted with --appimage-extract; on a desktop just double-click the AppImage)
```

The project uses the **GridVania** world layout. The world grid is **512x288 px**, so one cell is exactly one
screen-sized room of **32x18 tiles** at 16 px. Press **W** (or the globe button) for the world view, and use
the *World layers* widget (top left) or **PageUp/PageDown** to switch between **depth 0/1/2**. All variants of a
slot sit on top of each other at different depths.

![LDtk world view, depth 0: both biomes, 15 slots](screenshots-shared/ldtk_world.png)

## Step 2: layer and entity definitions

### Layers (top to bottom)

| Layer | Type | Contents |
|---|---|---|
| **Entities** | Entities | Everything the game spawns (table below). |
| **Collision** | IntGrid, 16 px | `1 solid`, `2 platform` (one-way; down+jump drops through), `3 spikes` (15 dmg), `4 ladder` (climb with up/down; jumping off works). |
| **Tiles** | AutoLayer (source: Collision) | Biome-specific auto-tiling. Rule groups are tied to the level field `biome` (*Crypt* uses tileset row 0, *Ramparts* row 1): ladder, spikes, platform, solid-with-air-above (top edge), solid. |
| **Background** | AutoLayer (source: Collision) | Back wall wherever Collision is empty. |

Tileset `Tiles` = `../assets/tiles.png` (columns: 0 solid, 1 solid top, 2 platform, 3 spikes, 4 back wall, 5-6
detail, 7 ladder; row 0 Crypt, row 1 Ramparts). Tileset `Sprites` = `../assets/atlas.png` is used only for entity
and enum icons in the editor.

### Entities

| Entity | Size | Fields | In game |
|---|---|---|---|
| **PlayerStart** | 16x24 | (none) | Run start (only in C1) or the spawn point for a solo level test. Max 1 per level. |
| **Door** | 24x32 | `target` EntityRef (nullable), `door_id` String, `kind` DoorKind | `Passage`: teleport to the target door. `BiomeExit`: go to the Ember Sanctum, then the next biome starts at the target. `Arrival`: where you appear (a target only). `Victory`: ends the run once the boss is dead. |
| **Enemy** | 16x16 | `kind` EnemyKind (Shambler/Wisp/Archer/Random/CinderWarden), `hp` Int? (override), `chance` Float 0-1 (default 0.8), `elite` Bool | Elites have +60% HP, +30% damage and a glow. CinderWarden is the boss. |
| **Chest** | 16x16 | `loot` LootTable (Any/Weapon/Skill/Embers) | Weapon or skill chest; Embers gives an ember burst. |
| **Checkpoint** | 16x24 | (none) | Ember brazier: refills your flasks once per run and is shown on the map. |
| **AbilityGate** | resizable | `ability` Ability (WallJump/Dash), `mode` GateMode | `Breakable`: cracked wall that a **dash** smashes. `Seal`: opens on its own once you own the ability. |
| **AbilityPickup** | 16x16 | `ability` Ability | Shrine that grants the ability **permanently** (kept between runs). |
| **BossArena** | resizable | `boss_name` String | Walking in seals the room's open borders until every boss in it is dead. |
| **EmberCache** | 16x16 | `amount` Int (default 7) | Embers. |
| **Food** | 16x16 | `heal` Int (default 30) | Heals. |
| **Decor** | 16x16 | `kind` DecorKind (Torch/Window) | Background decoration. |

Enums: `Biome`, `Music`, `EnemyKind` (with sprite icons, so enemies show their portraits in LDtk), `LootTable`,
`DoorKind`, `Ability`, `GateMode`, `DecorKind`. **The enum value names are used by the game code**, so if you
rename a value, rename it in `project/scripts/*.gd` too.

![One level in LDtk: R6 Gate Hall, variant A, with a Dash-breakable AbilityGate, a ladder and enemies](screenshots-shared/ldtk_level_R6.png)

## Step 3: field reference

### Level fields (Level panel, *Custom fields*)

| Field | Type | Meaning |
|---|---|---|
| `biome` | Biome | Which biome the room belongs to. It also picks the auto-tile rule group. |
| `music` | Music | Track played in this biome. |
| `difficulty` | Int 1-5 | Enemy HP and damage scale by +6% per step above 1 (on top of the Ramparts biome bonus). |
| `slot` | String | **Map slot id** (C1...C7, R1...R8). Levels with the same slot are *variants* of one room. |
| `room_name` | String | Name shown on the minimap and pause map, and as the room title. |

### Conventions the game relies on

- Level identifiers are `<slot>_<Name>_<A|B|C>`, for example `R6_GateHall_A`. The game doesn't parse the name,
  but `play_level.sh` and the debug level select list levels by identifier.
- `door_id` must be **the same in every variant** of a slot. A door's `target` points at a door in *one* level
  (by convention, variant A). At runtime the game finds the door with the same `door_id` in whichever variant
  was picked for that slot this run.
- An Enemy `hp` left empty (null) means the default HP for that kind and biome.

## Step 4: the macro map and variant rules

The map is **fixed**. The slots are always in the same place, so the minimap and pause map make sense. What
changes per run is **which variant** of each slot you get. The variant is picked at random per slot when the run
starts and is kept for the whole run (`Game.run.variants`).

| Grid row | x = 0 | x = 1 | x = 2 | x = 3 | x = 4-5 |
|---|---|---|---|---|---|
| gy 0 (Crypt) | C1 Ash Gate | C2 Galleries | C3 Bone Chapel | C4 Claw Shrine | |
| gy 1 (Crypt) | | C5 Sealed Ossuary | C6 Spike Gallery | C7 Ember Shaft | |
| gy 3 (Ramparts) | R1 Gatehouse | R2 Burning Bridge | R3 Dash Shrine | R8 Watchtower | |
| gy 4 (Ramparts) | | R4 Battlements | R5 Furnace | R6 Gate Hall | R7 Warden's Arena (2 cells wide) |


| Slot | Room | Exits | Variants | Role |
|---|---|---|---|---|
| C1 | Ash Gate | R | 2 | Run start (PlayerStart, skill chest), **lift door** to C7 (shortcut back) |
| C2 | Galleries | L R D | **3** | |
| C3 | Bone Chapel | L R D | 2 | |
| C4 | Claw Shrine | L | 2 | **Cinder Claws (WallJump) pickup**, checkpoint |
| C5 | Sealed Ossuary | U R | 2 | Dash-breakable **secret alcove** with loot |
| C6 | Spike Gallery | L U R | 2 | |
| C7 | Ember Shaft | L | 2 | **Wall-jump shaft** up to the BiomeExit door; lift door to C1 |
| R1 | Gatehouse | R | 2 | Arrival door from the Sanctum, checkpoint |
| R2 | Burning Bridge | L R D | **3** | |
| R3 | Dash Shrine | L R | 2 | **Ember Dash pickup**; Dash-breakable gate before the right exit |
| R8 | Watchtower | L D | 2 | Ladder down into R6 |
| R4 | Battlements | U R | 2 | |
| R5 | Furnace | L R | 2 | Wall-jump chimney to a secret ledge |
| R6 | Gate Hall | L U R | 2 | Dash-breakable gate at the left entrance, ladder up to R8 |
| R7 | Warden's Arena | L | 2 | BossArena, Cinder Warden, Victory door, checkpoint |

**Totals: 15 slots and 32 levels (variants).** C2 and R2 have 3 variants; every other slot has 2.

### Variant rules (checked by `tools/check_ldtk.py`)

1. Same `slot`, `biome`, **world position** and **size**; only `worldDepth` differs (0, 1, 2).
2. **Identical border cells.** Exits are fixed holes in the border, so every variant connects to its neighbours:
   - left/right exits = **rows 12-15** at x = 0 or x = last column;
   - up/down exits = **columns 14-17** of the top or bottom row (a ladder in columns 15-16 runs through them).
3. **The same `door_id`s, the same AbilityPickups and the same Checkpoint/BossArena roles** in every variant. The
   inside layout, enemies, chests and secrets are free to change.
4. Exits must match the neighbour's exits (C2 has a D exit, so C5 below it needs a U exit).
5. Every variant must be **crossable with the abilities you can have at that point**. The checker simulates
   movement (run, jump, double jump, ladders, platforms, plus WallJump/Dash when owned) over the worst-case
   combination of variants:
   - Crypt: PlayerStart → WallJump shrine → C7 BiomeExit, and the exit must be **unreachable without WallJump**.
   - Ramparts: Arrival → Dash shrine → boss → Victory, and the boss must be **unreachable without Dash**.

## Step 5: add a room variant or a new room

### A new variant of an existing slot (the common case)

1. In the world view, select the slot's A level and click **Duplicate** (Level panel), or right-click it and
   choose *Duplicate*.
2. Set the copy's **World depth** to the next free depth (1 or 2). Keep the world coords the same.
3. Rename it `<slot>_<Name>_<next letter>`. The `slot` field is copied with the level, so leave it alone.
4. Edit the inside: paint `Collision` (the Tiles and Background layers redraw themselves) and move or add entities.
   **Don't touch the border cells** and **keep every door's `door_id`**.
5. Ctrl+S, then run `python3 tools/check_ldtk.py`. It reports `OK` or names the rule that failed.
6. Run `tools/play_level.sh <NewLevel>`, or `--full` to play the whole biome with that variant forced.

### A new slot (map room)

1. Pick an empty grid cell next to an existing room. Create a level there (512x288 px, or a multiple of 512 wide
   for big rooms) at depth 0, and name it `<slot>_<Name>_A`.
2. Fill in `biome`, `music`, `difficulty`, `slot` (a new id such as `R9`) and `room_name`.
3. Open the matching border cells in **both** rooms (rows 12-15 or columns 14-17). For a vertical connection, put
   a ladder (IntGrid value 4) in columns 15-16 so the player can climb up.
4. Add at least one variant (B) as described above, because every slot needs at least 2.
5. Ctrl+S, check, play. The game, minimap and pause map pick up the new slot automatically. Rooms are placed at
   their LDtk world coordinates.

## Step 6: add an ability gate (or a new ability)

**Gate with an existing ability.** In the room, place an `AbilityGate` entity over the opening it should block,
and resize it to cover the gap. A 1-tile-wide, 4-tile-high gate covers a side exit.
- `ability = Dash`, `mode = Breakable`: a cracked wall that a dash smashes. Hitting it with a weapon doesn't work.
- `ability = WallJump`, `mode = Seal`: a sealed door that opens as soon as you own the Claws. Use this to gate
  backtracking routes; most WallJump gating is done with level geometry instead (tall shafts, as in C7 and R5).
- Put the gate in **every variant** of the slot if it gates the main route. A secret can be in just one variant.
- Ctrl+S and run the checker. If the gate blocks the critical path before the ability is reachable, the
  reachability step fails.

**New ability** (for example a double-jump upgrade):
1. LDtk: *Enums* panel > `Ability` > add a value (the color and icon are optional).
2. `project/scripts/game.gd`: add an entry to `ABILITIES` (name, description, color).
3. `project/scripts/player.gd`: check it with `Game.has_ability("NewThing")` wherever the movement changes.
4. `project/scripts/gate.gd`: decide how a gate for it opens (Seal works with no code).
5. `tools/check_ldtk.py`: teach the movement simulation what the ability lets you reach.
6. Place an `AbilityPickup` with the new value. Abilities are saved in `user://cinderdeep_save.json` under
   `"abilities"` the moment they're picked up. **They persist through death and between runs**, and are only
   cleared by *Reset progress* on the Unlocks screen.

## Step 7: test one level fast

```bash
tools/play_level.sh R6_GateHall_A                   # just that room (solo), debug build, no export
tools/play_level.sh R6_GateHall_A --full            # whole Ramparts biome with this variant, spawn in it
tools/play_level.sh C7_EmberShaft_B --abilities=all # start with every ability
```

In any debug build (the editor, `play_level.sh` or the *Web (test)* export):
- **Title > Level select (debug)** lists every LDtk level by slot. Tap one to play it solo.
- **F2** jumps to the next room of the biome, **F3** grants every ability, **F4** reveals the whole map.
- Web (test) URL parameters: `?level=R6_GateHall_A&solo=1&abilities=all`, plus the older `?debug=boss`,
  `?debug=biome2` and `?debug=sanctum`.

The release *Web* export (the one on GitHub Pages) has **none** of these hooks.

## Step 8: the rebuild loop

```bash
# 1. edit in LDtk, Ctrl+S
python3 tools/check_ldtk.py          # 2. validate (also run automatically by build.sh and play_level.sh)
tools/play_level.sh <Level>          # 3. try it
tools/build.sh --test --linux        # 4. headless playthrough + export Web, Web (test), Linux
python3 -m http.server 8766 --bind 127.0.0.1 --directory web-export-test &
python3 tools/web_test.py http://127.0.0.1:8766/index.html test-shots   # 5. iPhone/iPad touch test
git add -A && git commit -m "rooms: ..."  # 6. commit (the .ldtk is source)
# 7. push to mvs-grok42/cinderdeep; the publish workflow in mvs-grok42.github.io republishes /cinderdeep/
```

`--test` runs `--autotest`: a scripted playthrough with real physics. It loads both biomes, checks that the C7
shaft can't be climbed without the Claws, picks up the Claws, wall-jumps out, crosses the Sanctum, picks up the
Dash, climbs the R8 → R6 ladder, checks that the gate blocks the player and that a dash smashes it, kills the
Warden, takes the Victory door, and checks the map and the save. It exits with code 1 on any failure.

### About tools/gen_ldtk.py

`gen_ldtk.py` was used **once** to turn the old `levels/chunks.txt` rooms (plus new handmade ones from
`ldtk_rooms.py`) into a valid LDtk 1.5.3 project. It writes the full schema: definitions, enums, IntGrid,
precomputed auto-layer tiles, `EntityRef` values, `__neighbours` and deterministic IIDs. After a load-and-save in
LDtk 1.5.3, the result is identical except for the editor's pixel cache and build id. **LDtk is now the editor of
record.** The generator refuses to overwrite the project unless you pass `--force`, and `--out <file>` writes
somewhere else. Only use it to start over.

---

## Validation done on December 5, 2026

- Opened `cinderdeep.ldtk` in real **LDtk 1.5.3** (Linux AppImage, under Xvfb): it loaded with no errors and the
  world view showed all 15 slots, with variants on depths 0/1/2. Then I saved it with Ctrl+S. The only changes
  LDtk made were editor caches and metadata (`cachedPixelData`, `appBuildId`, `__smartColor`, the backup-prompt
  flag, and two `1.0` values written as `1`). Its auto-layer tiles matched the generator's exactly. The saved
  file is the one in the repo.
- `tools/check_ldtk.py`: OK (15 slots and 32 variants; neighbours, door links, gating and reachability all pass).
- The headless autotest passes, and the iPhone and iPad touch tests pass (including dashing through the gate
  and opening the pause map).

![Depth 1: the B variants of every slot](screenshots-shared/ldtk_world_depth1.png)
