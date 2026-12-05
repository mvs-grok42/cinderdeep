#!/usr/bin/env bash
# Reconstruct binary assets (art, sound, the web build in docs/, screenshots, PDF)
# from the text-encoded copies in encoded/. Run from the repository root after a fresh clone.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -f encoded/binaries.tar.000.b64 ]]; then
  echo "encoded/binaries.tar.*.b64 not found; already decoded?" >&2
  exit 1
fi
cat encoded/binaries.tar.*.b64 | base64 -d | tar -xf -
echo "Binary files restored."
