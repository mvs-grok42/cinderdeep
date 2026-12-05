# Cinderdeep: Game Guide

*Working title. Version 0.2, the LDtk GridVania build, December 5, 2026.*

Cinderdeep is an original 2D roguelite action-platformer in the style of the "roguelite Metroidvania" genre.
The world is a **fixed GridVania map** of 15 rooms across two biomes. Each room has 2 or 3 hand-made
**variants**, and every run picks one variant per room, so the map stays readable while the rooms change. Death sends
you back to the start. Embers you collect can be spent between biomes on permanent unlocks, and the two **abilities**
you find in the world (wall-jump and dash) stay with you forever. All art, sound, music, names and text are
original (see `CREDITS.md`).

It's built with **Godot 4.7.2** (Compatibility renderer) and exported as a **single-threaded Web build** that runs in
Safari on iPhone and iPad and can be added to the home screen as a full-screen app.

**Play it now:** [https://mvs-grok42.github.io/cinderdeep/](https://mvs-grok42.github.io/cinderdeep/)


---

## 1. Controls

### Touch (iPhone / iPad, landscape)

| Control | Where | What it does |
|---|---|---|
| Virtual stick | Touch anywhere on the **left half** (below the HUD). The stick appears under your thumb. | Move left and right. Hold **down** and press JUMP to drop through a wooden platform. |
| **ATK** (big, bottom right) | Shows your weapon icon | Melee attack. Tap repeatedly for the combo. |
| **JUMP** | | Jump. Hold longer to jump higher. Press again in the air to double-jump. With the **Cinder Claws** ability, press it while sliding down a wall to wall-jump. |
| **DASH** | Above ROLL; appears once you own **Ember Dash** | Quick burst forward (one in the air). It smashes cracked walls. |
| **ROLL** | | Dodge-roll. You're invulnerable while rolling. |
| **SKILL** | Shows the skill icon and a cooldown ring | Use your secondary skill (bow or firebomb). |
| **HEAL** | Number = flasks left | Drink a health flask (restores 50% of max health). |
| **USE** | Appears only next to a chest, item or door | Open a chest, pick up or swap an item, or go through the exit door. |
| **Pause** | Top right | Pause and open the **map** of the biome. Resume or abandon the run from there. |
| Stick up / down | On a ladder | Climb. Jump to let go. |

All controls are multitouch, so you can keep moving with the stick while you tap ATK, JUMP or ROLL. You can also
slide a finger from one button to another, for example from ATK to JUMP. Controls and HUD stay clear of the notch
and home indicator (safe-area insets).

### Keyboard

| Action | Keys |
|---|---|
| Move | A/D or Left/Right (S/Down + Jump = drop through platform) |
| Jump | Space or Z |
| Attack | J or X |
| Dodge-roll | L, C or Shift |
| Skill | K or V |
| Heal (flask) | Q or H |
| Use / interact | E or F |
| Dash (once owned) | I or N |
| Climb ladder | W/S or Up/Down |
| Map (pause screen with the big map) | M or Tab |
| Pause | Esc or P |

### Gamepad (MFi / Xbox / PlayStation controllers also work in iOS Safari)

| Action | Button |
|---|---|
| Move | Left stick or D-pad |
| Jump | A (Cross) |
| Attack | X (Square) |
| Dodge-roll | B (Circle) or RB/R1 |
| Skill | RT/R2 |
| Heal | LB/L1 |
| Use | Y (Triangle) |
| Dash | LT/L2 |
| Map | Back/Select (Share) |
| Pause | Start/Options |

Menus work with taps, the mouse, arrow keys + Enter, or the D-pad + A.

---

## 2. How a run works

1. **Tap to begin**: this first tap also unlocks audio, because iOS only lets sound start after a tap.
2. **Title**: Begin Run, Unlocks (shows what you've bought and has a two-tap *Reset progress*), and stats.
3. **Biome 1, the Sunken Crypt** (7 rooms): find the **Cinder Claws** shrine in the Claw Shrine (C4), then climb
   the Ember Shaft (C7) with wall-jumps to the exit door. Without the Claws the shaft can't be climbed.
4. **The Ember Sanctum** (between biomes): flasks refill and you can spend embers on **permanent unlocks**.
   Embers you don't spend here are lost.
5. **Biome 2, the Ember Ramparts** (8 rooms): tougher enemies (+50% health, +40% damage). You arrive in the
   Gatehouse (R1). The **Ember Dash** shrine is in the Dash Shrine (R3), and a cracked wall that only a dash can
   break guards the way to the **Cinder Warden**'s arena (R7). Beat the Warden and its Victory door lights up; go
   through it to win.
6. **Death** at any point ends the run and shows the run summary (time, kills, embers found and spent,
   your gear). The next run starts again from the Crypt, keeping only your permanent unlocks.

### The world map
| | Column 0 | Column 1 | Column 2 | Column 3 | Columns 4-5 |
|---|---|---|---|---|---|
| **Crypt, top row** | C1 Ash Gate (start) | C2 Galleries | C3 Bone Chapel | C4 Claw Shrine | |
| **Crypt, lower row** | | C5 Sealed Ossuary | C6 Spike Gallery | C7 Ember Shaft (exit) | |
| **Ramparts, top row** | R1 Gatehouse (arrival) | R2 Burning Bridge | R3 Dash Shrine | R8 Watchtower | |
| **Ramparts, lower row** | | R4 Battlements | R5 Furnace | R6 Gate Hall | R7 Warden's Arena |

- Rooms are one screen each (32x18 tiles); the Warden's arena is two screens wide. Rooms connect through openings
  in their edges, and through ladders for up and down links.
- **Variants:** C2 and R2 have 3 variants; every other room has 2 (32 in total). A variant is picked per room when
  the run starts and stays the same for the whole run.
- **Shortcuts and secrets:** a lift door in Ash Gate (C1) links to the top of the Ember Shaft (C7). A
  dash-breakable wall hides a loot alcove in the Sealed Ossuary (C5), and a wall-jump chimney in the Furnace
  (R5) leads to a secret ledge. These are easier to reach on later runs, because you keep your abilities.
- **Checkpoints:** ember braziers (C4, R1, R7) refill your flasks once per run.
- Enemy spots spawn with their LDtk `chance` (usually 80%). Some enemies are **elites** (they glow, with +60%
  health and +30% damage), and each room's `difficulty` adds a little health.

### Map
- The **minimap** (top right) shows the rooms around you.
- **Pause** (or M/Tab) shows the whole biome. Visited rooms are filled in with their names, exits, braziers and
  shrines. Unexplored rooms next to them appear as "?" outlines. The counter shows *Explored n / total rooms*.
- Visited rooms are remembered for the current run only.

### Abilities (found in the world, kept forever)
| Ability | Where | What it does |
|---|---|---|
| **Cinder Claws** (WallJump) | Claw Shrine (C4), Crypt | Wall-slide and wall-jump. Needed for the Ember Shaft exit and the Furnace secret. |
| **Ember Dash** (Dash) | Dash Shrine (R3), Ramparts | Fast dash (one in the air) with brief invulnerability. Smashes cracked walls, including the one guarding the Warden. |

Abilities are saved the moment you pick them up, like Dead Cells runes. **They survive death and carry over to
every later run**, and only *Reset progress* removes them. Their icons appear under your weapon slots. On later runs
the shrine for an ability you already own can't be used again.

### The player (the Wick)
- Run with acceleration, **variable-height jump** (release early for a short hop), coyote time and jump buffering.
- **Double jump**. **Wall-slide** and **wall-jump** need the Cinder Claws ability.
- **Ember Dash** (once owned): 0.17 s burst at high speed, one in the air, with invulnerability frames.
- **Ladders**: hold up or down to climb. Wooden platforms are ignored while you're climbing.
- **Dodge-roll**: 0.32 s, about 0.3 s of invulnerability, passes through enemies, 0.5 s cooldown. Spikes still hurt.
- **Melee combo** using the current weapon's hit table (startup, active and recovery frames, lunge), with
  hit-stop and screen shake.
- **Health flasks**: 1 at the start (2 or 3 with unlocks), each heals 50%; refilled at the Sanctum.
- Food (red hearts) found in rooms heals 30.

### Weapons (found in chests; take one with USE and your old one is dropped in its place)
| Weapon | Combo | Notes |
|---|---|---|
| Ashen Sword | 3 hits (10 / 11 / 20) | Balanced; last hit lunges further. Default starting weapon. |
| Wardens' Spear | 2 thrusts (15 / 25) | Long reach, slower. Can be unlocked as the starting weapon. |
| Twin Fangs | 3 fast hits (6 / 6 / 13) | **Double damage from behind.** |

### Skills (secondary slot, with cooldowns)
| Skill | Cooldown | Effect |
|---|---|---|
| Hunter's Bow | 0.7 s | Fast arrow, 12 damage. Can be unlocked as a starting skill. |
| Firebomb | 6 s | Lobbed bomb, 35 damage in an area. |

The start room always has a chest with a skill in it.

### Enemies
| Enemy | Behaviour |
|---|---|
| **Shambler** | Patrols and turns at ledges and walls, chases you, then flashes before a lunging swipe (watch for the red flash, then roll or back off). |
| **Wisp** | Flies and drifts through walls, homes in on you, hits on contact, then backs off. |
| **Bonebow** (skeleton archer) | Draws its bow when it can see you (flashes), then fires a horizontal arrow. Hitting it while it aims interrupts the shot. |
| **The Cinder Warden** (mini-boss) | 420 HP. Three telegraphed attacks: **charge** across the arena, **leaping slam** that sends shockwaves along the floor (jump them), and an **ember volley** fan of fireballs. Below 50% HP it enters phase 2, getting faster and firing more fireballs. Entering the arena seals the door behind you. |

Enemies drop **embers** that fly to you. Ember caches (glowing embers in rooms) give 5 to 9.

### Permanent unlocks (bought at the Ember Sanctum)
| Unlock | Cost | Effect |
|---|---|---|
| Second Flask | 20 | +1 flask every run |
| Third Flask | 45 (needs Second Flask) | +1 more flask |
| Ember Heart | 30 | +25 max health |
| Spear Blueprint | 25 | Start runs with the Wardens' Spear |
| Bow Blueprint | 25 | Start runs with the Hunter's Bow |

Bought unlocks also take effect right away for the rest of the current run. Progress (unlocks, runs, wins, best
time, total kills, and abilities) is saved to `user://cinderdeep_save.json`. In a browser that maps to **IndexedDB** for that
website's address, so it survives reloads and home-screen launches. Clearing Safari website data erases it, and
a different host or URL starts a fresh save.

---

## 3. Playing on iPhone and iPad

The live game is at **[https://mvs-grok42.github.io/cinderdeep/](https://mvs-grok42.github.io/cinderdeep/)**. Open that address in Safari on an iPhone or iPad.

It is served from the user Pages repo [mvs-grok42/mvs-grok42.github.io](https://github.com/mvs-grok42/mvs-grok42.github.io), which publishes automatically. A workflow there rebuilds the web export from [mvs-grok42/cinderdeep](https://github.com/mvs-grok42/cinderdeep) and puts it under `/cinderdeep/`. (GitHub would not let the Actions token turn on project Pages on the `cinderdeep` repo itself; a `username.github.io` repo does not need that step.)

### Hosting requirements (read before hosting)
- **HTTPS is required** for the home-screen app's offline support, the service worker and the manifest
  (plain `http://` only works on `localhost`).
- **No special headers are needed.** This is a single-threaded build (no SharedArrayBuffer), so you do not
  need COOP/COEP (cross-origin isolation) headers. The PWA option to inject them is turned off.
- Serve `.wasm` as `application/wasm`. Most static hosts do this already. Python's `http.server` does too.
- **Turn on gzip or Brotli compression.** `index.wasm` is about 39.5 MB uncompressed, about 10.1 MB gzipped
  and about 7.1 MB with Brotli. The game data (`index.pck`) is only about 0.5 MB. The total download is about
  39 MB uncompressed and about 11 MB gzipped. Expect the first load to take a few seconds on LTE. After that the
  service worker caches it.
- Any static host works, for example GitHub Pages, Netlify, Cloudflare Pages, itch.io (HTML5 project, upload
  the zip) or a home server. Upload the *contents* of `web-export/`, and keep the file names together.
- Updates: the service worker caches aggressively. After uploading a new build, close the home-screen app
  fully and reopen it, sometimes twice, to pick up the update.

### Add to Home Screen
1. Open the game's URL in **Safari** (on iOS 16.4+ other browsers can do this too, but Safari is the reference).
2. Tap the **Share** button and choose **Add to Home Screen**. If iOS shows an "Open as Web App" switch, leave it on. Then tap **Add**.
3. Launch **Cinderdeep** from the home screen. It opens full screen with no browser bars, using the game's icon.
4. Hold the device **sideways**. In portrait a "Turn your device sideways" screen is shown.
5. Tap **Tap to begin** to start the audio.

### iOS and Safari quirks to know
- **Sound and the ring/silent switch**: Web Audio in Safari follows the silent switch on iPhone. If you hear
  nothing, flip the switch to ring, turn the volume up, and make sure you tapped "Tap to begin".
- **Audio after switching apps**: if sound stops after you leave and come back, tap the screen once. The page
  resumes audio on the next tap. The game also pauses itself when it loses focus.
- **Rotation lock**: iOS ignores the manifest's "landscape" setting for web apps. Turn Portrait Orientation Lock
  off in Control Center, or the phone won't rotate into landscape.
- **Saves are per website and per container**: the home-screen web app keeps its own storage, which may be
  separate from the same URL opened in a Safari tab, so play from the home-screen icon. Safari can also clear
  storage for websites that haven't been used for weeks. Installed home-screen apps are much less likely to lose it.
- **Memory**: the single-threaded build is the most memory-friendly option for iOS. Avoid keeping many other
  heavy Safari tabs open on older iPhones.
- **Performance**: everything is simple 2D (one 256x128 sprite atlas, one 128x32 tileset, no lights or
  shaders), rooms far from the player stop updating, and the camera only shows the current room. It's designed
  for 60 fps on an iPad 10th gen. The headless test used software rendering, so its fps numbers aren't meaningful;
  check a real device.

---

## 4. Editing levels (LDtk)

All rooms live in **`project/levels/cinderdeep.ldtk`**, an **LDtk 1.5.3** project. Open it in LDtk (it's on the
GameDev Drive), edit, press Ctrl+S, and run the game. Godot reads the file at startup, so there's no import step.
The full workflow, including layer and entity definitions, field reference, variant rules, adding rooms,
variants and ability gates, and the rebuild loop, is in **`LDTK_GODOT_WORKFLOW.md`** (and its PDF).

Quick reference:
- Layers: **Collision** (IntGrid: 1 solid, 2 one-way platform, 3 spikes, 4 ladder), **Tiles** and **Background**
  (auto-tiled per biome from Collision), and **Entities** (PlayerStart, Door, Enemy, Chest, Checkpoint, AbilityGate,
  AbilityPickup, BossArena, EmberCache, Food, Decor).
- Level fields: `biome`, `music`, `difficulty`, `slot`, `room_name`. Levels with the same `slot` are variants of
  one map room. They sit at the same world position on different depths and must have identical borders and
  exits.
- Validate with `python3 tools/check_ldtk.py`. It checks variants, neighbour exits, door links, and that the
  biome can be finished only with the right abilities.
- Try a room right away with `tools/play_level.sh R6_GateHall_A` (add `--full` for the whole biome).

The old `levels/chunks.txt` is kept only as the source the one-time converter `tools/gen_ldtk.py` used for the
first variants. The game no longer reads it.

Art and sound are regenerated by `python3 tools/gen_assets.py` (Pillow, numpy and ffmpeg). Change colours,
shapes or notes there and rebuild.

---

## 5. Rebuilding

Everything runs on pixΩ's box with Godot run straight from the Google Drive mount (`/home/box/gdrive-gamedev`).

```bash
cd /workspace/roguelite
tools/build.sh --test --linux      # (re)mount Drive if needed, install templates if needed, self-test, export Web + Linux
#  options: --assets  regenerate art/sfx/music first
```

Manual equivalent:
```bash
G=/home/box/gdrive-gamedev/Godot_v4.7.2-stable_linux.x86_64
$G --headless --path project --import
$G --headless --path project -- --autotest                 # scripted ~25 s playthrough: Claws, wall-jump shaft, Sanctum, Dash, gate, ladder, boss, Victory, map, save
$G --headless --path project --export-release "Web" ../web-export/index.html
$G --headless --path project --export-release "Linux" ../linux-export/Cinderdeep.x86_64
```

Export templates (`web_nothreads_*` and `linux_*`) are taken from the Drive's
`Godot_v4.7.2-stable_export_templates.tpz` and installed into
`~/.local/share/godot/export_templates/4.7.2.stable/`.

Testing in a browser:
```bash
python3 -m http.server 8766 --bind 127.0.0.1 --directory web-export-test &
python3 tools/web_test.py http://127.0.0.1:8766/index.html test-shots   # iPhone + iPad touch tests incl. dash gate + pause map
```
Debug hooks exist only in debug builds and in the **Web (test)** export (`web-export-test/`, custom feature
`testhooks`). The release Web export that goes to GitHub Pages has none. In those builds:
`?level=R6_GateHall_A&solo=1` plays one LDtk level, `?abilities=all|none` sets abilities, and `?debug=boss`,
`?debug=biome2` and `?debug=sanctum` still work. The title screen gets **Level select (debug)**, and in-game **F2**
goes to the next room, **F3** grants all abilities, and **F4** reveals the map. `window.__cinder` exposes the scene,
room, position, HP, visited rooms and abilities for the automated tests.

Export settings worth knowing (`project/export_presets.cfg`): Web preset, **thread support off**, extensions
off, PWA on (fullscreen display, landscape, icons 144/180/512, no cross-origin-isolation headers), and a custom
HTML shell `project/web/shell.html`. The shell adds the Apple web-app meta tags, `viewport-fit=cover`, blocks
page scrolling, pinch zoom and double-tap zoom, shows the rotate-device screen, and resumes Web Audio on the
first gesture.

---

## 6. Path to a native iOS app later (App Store / TestFlight)

The same Godot project can be exported as a real iOS app. Nothing in the gameplay code is web-specific
(the web-only parts are behind `OS.has_feature("web")`).

What's needed:
1. **A Mac with Xcode** (current Xcode from the Mac App Store). Godot's iOS export produces an Xcode project;
   signing and uploading happen in Xcode.
2. **An Apple Developer Program membership** ($99/year) for TestFlight and the App Store. A free Apple ID can
   only sideload to your own device for 7 days.
3. **Godot 4.7.2 for macOS plus the iOS export template** (`ios.zip` is already inside the `.tpz` on Drive).

Steps:
1. In Godot on the Mac, open Project > Export > Add > **iOS**. Set the **App Store Team ID**, a **Bundle
   Identifier** (for example `com.<you>.cinderdeep`), app icons (1024x1024 required; regenerate a larger one with
   `tools/gen_assets.py`) and the launch screen. Set orientation to **landscape** in Project Settings > Display >
   Window > Handheld.
2. Export the project as an Xcode project, open it in Xcode, pick your team for signing, and run it on a cable-
   connected iPhone or iPad.
3. **Product > Archive**, then **Distribute App > App Store Connect**. The build appears in App Store Connect
   under **TestFlight**. Add yourself and testers by email. Internal testers need no Apple review; external
   testers need a short Beta App Review.
4. For the App Store: fill in the store listing, privacy details (the game collects nothing), age rating and
   screenshots, then submit for review.

Native-build tweaks to make at that point: use `DisplayServer.get_display_safe_area()` for notch insets (the web
build reads CSS `env(safe-area-inset-*)`), add Game Center or iCloud saves if wanted, and test MFi controllers.
The Compatibility renderer is supported on iOS. Switching to the Mobile renderer (Metal) is optional.

---

## 7. What's in this build and what's stubbed

**Works:** the LDtk-authored GridVania (15 map rooms and 32 variants), 2 biomes, 2 persistent world abilities
with gates, shortcuts and secrets, ladders, the minimap and pause map, checkpoints, door links, the Sanctum shop,
3 weapons and 2 skills, 3 enemy types plus elites, the Cinder Warden boss, flasks, food, embers, 5 permanent
unlocks with saving, death, the run summary, pause (also on app switch), the title screen, touch, keyboard and
gamepad, safe areas, the PWA, a Linux desktop build, and generated art, SFX and music.

**Stubbed or simplified:**
- One boss and no final boss. The win comes after the Warden.
- No in-run shops, item rarities or scaling, mutations or curse system. Unlocks are only bought at the Sanctum.
- The macro map is fixed. Variety comes from room variants, not from rearranging the map.
- Visited rooms aren't saved between runs, and abilities can't be turned off for a "fresh" run except with
  *Reset progress*.
- Sound volume and settings menu, control remapping and button-size options aren't implemented.
- Art is simple procedural pixel art with a basic animation set; there's no death or hit animation beyond
  flashes and particles.
