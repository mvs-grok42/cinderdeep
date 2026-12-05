#!/usr/bin/env bash
# Rebuild Cinderdeep: regenerate assets (optional), validate the LDtk project, import, self-test,
# export Web (release, no debug hooks) + Web (test) (with the "testhooks" feature) [+ Linux].
# Usage: tools/build.sh [--assets] [--linux] [--test]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/home/box/gdrive-gamedev/Godot_v4.7.2-stable_linux.x86_64}"
TPL="$HOME/.local/share/godot/export_templates/4.7.2.stable"
if [[ "$GODOT" == /home/box/gdrive-gamedev/* ]] && ! mountpoint -q /home/box/gdrive-gamedev; then
  /home/box/bin/gamedev-mount.sh
fi
if [[ ! -f "$TPL/web_nothreads_release.zip" ]]; then
  echo "Installing web + linux export templates into $TPL"
  mkdir -p "$TPL"
  python3 - "$TPL" <<'PY'
import sys, zipfile, os
d = sys.argv[1]
z = zipfile.ZipFile('/home/box/gdrive-gamedev/Godot_v4.7.2-stable_export_templates.tpz')
for n in ['version.txt', 'web_nothreads_release.zip', 'web_nothreads_debug.zip', 'linux_release.x86_64', 'linux_debug.x86_64']:
    open(os.path.join(d, n), 'wb').write(z.read('templates/' + n))
PY
  chmod +x "$TPL"/linux_*
fi
for a in "$@"; do [[ "$a" == "--assets" ]] && python3 tools/gen_assets.py; done
python3 tools/check_ldtk.py || { echo "LDtk validation failed"; exit 1; }
"$GODOT" --headless --path project --import >/dev/null 2>&1 || true
for a in "$@"; do
  if [[ "$a" == "--test" ]]; then "$GODOT" --headless --path project -- --autotest 2>&1 | grep -E "autotest\] (PASS|FAIL|ALL|FAILED)|SCRIPT ERROR"; fi
done
rm -rf web-export web-export-test && mkdir -p web-export web-export-test
"$GODOT" --headless --path project --export-release "Web" ../web-export/index.html
"$GODOT" --headless --path project --export-release "Web (test)" ../web-export-test/index.html
for a in "$@"; do
  if [[ "$a" == "--linux" ]]; then mkdir -p linux-export && "$GODOT" --headless --path project --export-release "Linux" ../linux-export/Cinderdeep.x86_64; fi
done
du -sh web-export
