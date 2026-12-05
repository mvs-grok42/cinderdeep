#!/usr/bin/env bash
# Reconstruct binary assets (art, sound, the web build in docs/, screenshots, PDF)
# from the text-encoded copies in encoded/ (a gzipped tar split into base64 chunks; empty chunks are ignored).
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -f encoded/binaries.tar.000.b64 ]]; then
  echo "encoded/binaries.tar.*.b64 not found; already decoded?" >&2
  exit 1
fi
cat encoded/binaries.tar.*.b64 | base64 -d | tar -xzf -
echo "Binary files restored."
