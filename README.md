# Cinderdeep

An original roguelite Metroidvania made in [Godot](https://godotengine.org) 4.7.2. Play it in the browser; it is built for iPhone and iPad Safari and can be added to the home screen as a full-screen app.

**[Play Cinderdeep](https://mvs-grok42.github.io/cinderdeep/)**

The playable build is published automatically to that address from the user Pages repo [mvs-grok42.github.io](https://github.com/mvs-grok42/mvs-grok42.github.io) (GitHub project Pages on this repo cannot be turned on with the Actions token).

Cinderdeep copies *gameplay ideas* from the roguelite-Metroidvania genre (hand-made rooms assembled in a new order each run, permadeath, a currency spent on permanent unlocks). It uses **no** names, characters, art, music, sound or text from any other game.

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
- **JUMP** — hold longer for a higher jump. Press again in the air to double-jump, or while sliding down a wall to wall-jump.
- **ROLL** — dodge-roll (briefly invulnerable).
- **SKILL** — secondary skill (bow or firebomb), with a cooldown ring.
- **HEAL** — drink a health flask (50% of max health). The number is how many flasks you have left.
- **USE** — appears next to a chest, item or door.
- **Pause** — top right.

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
| Pause | Esc or P |

A gamepad also works (A jump, X attack, B or RB roll, RT skill, LB heal, Y use, Start pause), including MFi / Xbox / PlayStation controllers in iOS Safari.

## What's in this version

Two biomes (the Sunken Crypt and the Ember Ramparts) built from 14 hand-made rooms; run, variable-height jump, double jump, wall-slide and wall-jump; a dodge-roll; three weapons (sword, spear, twin daggers) and two skills (bow, firebomb); three enemy types plus a mini-boss, the Cinder Warden; health flasks; embers spent between biomes on five permanent unlocks; death that sends you back to the start. See [GAME_GUIDE.md](GAME_GUIDE.md) for the full write-up, including how to edit rooms and how to make a native iOS (TestFlight) build later.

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
