#!/usr/bin/env bash
# Fast iteration: play one LDtk level straight away (debug build of the project, no export needed).
#   tools/play_level.sh R6_GateHall_A            # just that room ("solo")
#   tools/play_level.sh R6_GateHall_A --full     # the whole biome, with that variant forced, spawning in it
#   tools/play_level.sh C7_EmberShaft_B --abilities=all
# Edit the room in LDtk, Ctrl+S, re-run this script: the game reads levels/cinderdeep.ldtk at startup.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/home/box/gdrive-gamedev/Godot_v4.7.2-stable_linux.x86_64}"
LEVEL="${1:?usage: tools/play_level.sh <LevelIdentifier> [--full] [--abilities=all|none]}"; shift
ARGS=(--level="$LEVEL" --solo)
for a in "$@"; do
  case "$a" in
    --full) ARGS=(--level="$LEVEL") ;;
    *) ARGS+=("$a") ;;
  esac
done
python3 tools/check_ldtk.py >/dev/null || python3 tools/check_ldtk.py | grep -E "ERROR|WARN" || true
exec "$GODOT" --path project -- "${ARGS[@]}"
