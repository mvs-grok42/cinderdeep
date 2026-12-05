# Cinderdeep: Game Guide

*Working title. Version 0.1, vertical slice, December 5, 2026.*

Cinderdeep is an original 2D roguelite action-platformer in the style of the "roguelite Metroidvania" genre.
Every run assembles its levels from hand-made rooms in a new random order. Death sends you back to the start, and
embers you collect can be spent between biomes on permanent unlocks. All art, sound, music, names and text are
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
| **JUMP** | | Jump. Hold longer to jump higher. Press again in the air to double-jump, or press it while sliding down a wall to wall-jump. |
| **ROLL** | | Dodge-roll. You're invulnerable while rolling. |
| **SKILL** | Shows the skill icon and a cooldown ring | Use your secondary skill (bow or firebomb). |
| **HEAL** | Number = flasks left | Drink a health flask (restores 50% of max health). |
| **USE** | Appears only next to a chest, item or door | Open a chest, pick up or swap an item, or go through the exit door. |
| **Pause** | Top right | Pause, resume or abandon the run. |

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
| Pause | Start/Options |

Menus work with taps, the mouse, arrow keys + Enter, or the D-pad + A.

---

## 2. How a run works

1. **Tap to begin**: this first tap also unlocks audio, because iOS only lets sound start after a tap.
2. **Title**: Begin Run, Unlocks (shows what you've bought and has a two-tap *Reset progress*), and stats.
3. **Biome 1, the Sunken Crypt**: a start room, **5 random rooms**, then the exit room with a door.
4. **The Ember Sanctum** (between biomes): flasks refill and you can spend embers on **permanent unlocks**.
   Embers you don't spend here are lost.
5. **Biome 2, the Ember Ramparts**: tougher enemies (+50% health, +40% damage), 5 random rooms, then the
   arena of the **mini-boss, the Cinder Warden**. Beat it and its exit door lights up; go through it to win.
6. **Death** at any point ends the run and shows the run summary (time, kills, embers found and spent,
   your gear). The next run starts again from the Crypt, keeping only your permanent unlocks.

### Level generation
Rooms ("chunks") are 32x18 tiles (the boss arena is 48x18). Each biome draws its own rooms plus "any" rooms, shuffles
them with the run seed, and chains them in a random walk that goes **right** or **down** (never down twice in a
row). Every room has four standard doorways (left, right, top, bottom). The generator opens the two each room needs
and walls off the rest, so every room connects to any neighbour. Enemy spots in a room spawn with an 80% chance,
and `r` spots pick a random enemy type.

### The player (the Wick)
- Run with acceleration, **variable-height jump** (release early for a short hop), coyote time and jump buffering.
- **Double jump**, **wall-slide** (slows your fall against a wall) and **wall-jump**.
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
time, total kills) is saved to `user://cinderdeep_save.json`. In a browser that maps to **IndexedDB** for that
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
- **Performance**: everything is simple 2D (one 256x128 sprite atlas, one 112x32 tileset, no lights or
  shaders), rooms far from the player stop updating, and the camera only shows the current room. It's designed
  for 60 fps on an iPad 10th gen. The headless test used software rendering, so its fps numbers aren't meaningful;
  check a real device.

---

## 4. Editing levels

Rooms live in **`project/levels/chunks.txt`**, a plain-text file that's easy to edit in any editor:

```
@chunk crypt_galleries biome=0 kind=normal
################################
#..............................#
...18 rows total, 32 columns (48 for the boss arena)...
```

| Char | Meaning | Char | Meaning |
|---|---|---|---|
| `#` | wall/floor | `.` | air |
| `=` | one-way platform (jump up through it, down+jump to drop) | `^` | spikes (15 dmg) |
| `e` | Shambler | `f` | Wisp |
| `a` | Bonebow archer | `r` | random enemy |
| `c` | chest with a random weapon or skill | `k` | chest with a guaranteed skill (start room) |
| `$` | ember cache | `+` | food (heal 30) |
| `P` | player start (start room) | `X` | exit door |
| `B` | boss spawn | `t` / `w` | torch / window decoration |

Header fields: `biome=0` (Crypt), `1` (Ramparts) or `any`; `kind=normal|start|exit|boss`.

Rules that keep every room connected:
- Rows 0, 16 and 17 and columns 0 and 31 are forced to wall. The loader opens the doorways it needs:
  left/right doors are **rows 12 to 15** at the edges, and top/bottom holes are the **middle 4 columns** (14 to 17).
- Keep rows 12 to 15 near both edges clear, and keep the middle columns above the floor free of walls, so
  falling into or out of a room works.
- The player is 1 tile wide and 1 tile tall, jumps about 3.5 tiles and about 6 tiles with the double jump.
- Run `python3 tools/check_chunks.py` after editing. It simulates every entrance and exit combination and
  flags rooms that can't be crossed or items that can't be reached.
- Add as many rooms as you like. The generator picks up new `@chunk` blocks automatically. The number of
  random rooms per biome is `chunks` in `Game.BIOMES` in `project/scripts/game.gd`.

**LDtk (optional, not used yet):** LDtk 1.5.3 and the godot-ldtk-importer are in the GameDev Drive folder.
The importer targets Godot 4.3, so this slice uses the text format above. That avoids a plugin dependency and
keeps the web export small. A later step could export LDtk levels and convert their IntGrid layers into this
same text format with a small script.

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
$G --headless --path project -- --autotest                 # scripted 33 s smoke test: biome 1, forced exit, Sanctum buy, biome 2, boss, save
$G --headless --path project --export-release "Web" ../web-export/index.html
$G --headless --path project --export-release "Linux" ../linux-export/Cinderdeep.x86_64
```

Export templates (`web_nothreads_*` and `linux_*`) are taken from the Drive's
`Godot_v4.7.2-stable_export_templates.tpz` and installed into
`~/.local/share/godot/export_templates/4.7.2.stable/`.

Testing in a browser:
```bash
python3 -m http.server 8765 --bind 127.0.0.1 --directory web-export &
python3 tools/web_test.py        # iPhone + iPad viewports, touch emulation, screenshots into test-shots/
```
Debug URL parameters (for testing only): `?debug=boss` starts in biome 2 at the boss arena, `?debug=biome2`
starts in biome 2, and `?debug=sanctum` opens the Sanctum with 45 embers. The page exposes `window.__cinder`
(scene, player position, HP, fps) for the automated tests.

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

## 7. What's in this vertical slice and what's stubbed

**Works:** random room assembly (14 rooms: 1 start, 5 Crypt, 5 Ramparts, 1 shared, the Crypt exit room and
the boss arena), 2 biomes, exit doors, the Sanctum shop, 3 weapons and 2 skills, 3 enemy types plus the
mini-boss, flasks, food, embers, 5 permanent unlocks with saving, death, the run summary, pause (also on
app switch), the title screen, touch, keyboard and gamepad, safe areas, the PWA, generated art, SFX and music.

**Stubbed or simplified:**
- One mini-boss and no final boss. The win comes after the Warden.
- No in-run shops, item rarities or scaling, mutations or curse system. Unlocks are only bought at the Sanctum.
- No branching paths or secret rooms. The level is a right-and-down chain of rooms (no backtracking map), and
  there's no minimap.
- Sound volume and settings menu, control remapping and button-size options aren't implemented.
- Art is simple procedural pixel art with a basic animation set; there's no death or hit animation beyond
  flashes and particles.
- LDtk authoring isn't wired up (see section 4).
