# Cinderdeep

An original roguelite GridVania made in [Godot](https://godotengine.org) 4.7.2, with every room authored in [LDtk](https://ldtk.io) 1.5.3. Play it in the browser; it is built for iPhone and iPad Safari and can be added to the home screen as a full-screen app.

**[Play Cinderdeep](https://mvs-grok42.github.io/cinderdeep/)**

The playable build is published automatically to that address from the user Pages repo [mvs-grok42.github.io](https://github.com/mvs-grok42/mvs-grok42.github.io) (GitHub project Pages on this repo cannot be turned on with the Actions token).

Cinderdeep copies *gameplay ideas* from the roguelite-Metroidvania genre (a fixed map whose rooms change between runs, abilities that open new routes, permadeath, a currency spent on permanent unlocks). It uses **no** names, characters, art, music, sound or text from any other game.

## Add to Home Screen (iPhone / iPad)

1. Open the [play link](https://mvs-grok42.github.io/cinderdeep/) in **Safari**.
2. Tap **Share**, then **Add to Home Screen**. If iOS shows an "Open as Web App" switch, leave it on, then tap **Add**.
3. Launch **Cinderdeep** from the home screen and hold the device **sideways**.
4. Tap **Tap to begin** (this also unlocks audio; iOS only starts sound after a tap).

Turn Portrait Orientation Lock off in Control Center so the phone can rotate. If you hear nothing, flip the ring/silent switch to ring and turn the volume up.

## Controls

### Touch (landscape)

- **Virtual stick** — touch anywhere on the left half of the screen (below the HUD). The stick appears under your thumb. Hold down and press JUMP to drop through a wooden platform.
- **ATK** — melee attack. Tap repeatedly for the combo.
- **JUMP** — hold longer for a higher jump. Press again in the air to double-jump. Once you have the Cinder Claws, press it while sliding down a wall to wall-jump.
- **DASH** — appears once you have the Ember Dash. A quick burst forward that also smashes cracked walls.
- **ROLL** — dodge-roll (briefly invulnerable).
- **SKILL** — secondary skill (bow or firebomb), with a cooldown ring.
- **HEAL** — drink a health flask (50% of max health). The number is how many flasks you have left.
- **USE** — appears next to a chest, item or door.
- **Pause** — top right. Opens the map of the biome.
- Hold the stick up or down on a ladder to climb.

All of these are multitouch, so you can keep moving while you attack, jump or roll.

### Keyboard

| Action | Keys |
|---|---|
| Move | A/D or Left/Right (S/Down + Jump drops through a platform) |
| Jump | Space or Z |
| Attack | J or X |
| Dodge-roll | L, C or Shift |
| Skill | K or V |
| Heal | Q or H |
| Use | E or F |
| Dash | I or N |
| Climb | W/S or Up/Down |
| Map | M or Tab |
| Pause | Esc or P |

A gamepad also works (A jump, X attack, B or RB roll, RT skill, LT dash, LB heal, Y use, Back map, Start pause), including MFi / Xbox / PlayStation controllers in iOS Safari.

## What's in this version

A fixed GridVania map of **15 rooms** in two biomes (the Sunken Crypt and the Ember Ramparts). Every room has 2-3 hand-made **variants** (32 in total), and each run picks one per room. Two **abilities** are found in the world and kept forever, even after death: the **Cinder Claws** (wall-slide and wall-jump), needed to climb out of the Crypt, and the **Ember Dash**, which smashes the cracked wall guarding the boss. They also open shortcuts and secret alcoves. You also get ladders, ember-brazier checkpoints, a minimap and a pause map that fills in as you explore, three weapons and two skills, three enemy types with elites, the Cinder Warden boss, health flasks, and embers spent between biomes on five permanent unlocks. Death sends you back to the start.

Rooms are edited in LDtk ([`project/levels/cinderdeep.ldtk`](project/levels/cinderdeep.ldtk)), and the game reads that file directly. See [LDTK_GODOT_WORKFLOW.md](LDTK_GODOT_WORKFLOW.md) for the editing workflow, and [GAME_GUIDE.md](GAME_GUIDE.md) for the full game write-up.

## Credits and licenses

- **Code** in this repository is under the [MIT License](LICENSE). Copyright (c) 2026 Charles Singer.
- **Art, sound and music** were procedurally generated for this project (`tools/gen_assets.py`) and are dedicated to the public domain under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). No third-party asset packs were used.
- The web and desktop builds bundle [Godot Engine](https://godotengine.org/license) 4.7.2 (MIT) and its third-party libraries.

A detailed inventory is in [CREDITS.md](CREDITS.md).

## Binary files in this repository

GitHub's file API (used to publish this repo) accepts text only, so art, sound, screenshots, the PDF guide and the web build's `.wasm` / `.pck` are stored as split base64 in `encoded/`. After a fresh clone, restore them with:

```bash
./tools/decode-binaries.sh
```

The GitHub Pages deploy workflow does this automatically before publishing `docs/`.

## Building from source

The Godot project lives in `project/`. Export presets target a single-threaded Web build (Compatibility renderer, no SharedArrayBuffer / COOP / COEP headers) and a Linux desktop build. See [GAME_GUIDE.md](GAME_GUIDE.md) section 5 for the exact commands. The playable build served by GitHub Pages is the contents of `docs/`.
