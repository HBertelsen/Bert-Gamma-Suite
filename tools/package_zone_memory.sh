#!/usr/bin/env bash
# Builds dist/Zone_Memory_<version>.zip with gamedata/ at the root (MO2 ready).
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(grep -m1 -oE 'Version [0-9]+\.[0-9]+\.[0-9]+' mods/zone_memory/README.md | cut -d' ' -f2)
mkdir -p dist
OUT="dist/Zone_Memory_${VERSION}.zip"
rm -f "$OUT"
(cd mods/zone_memory && zip -qr "../../$OUT" gamedata README.md CHANGELOG.md)
echo "$OUT"
