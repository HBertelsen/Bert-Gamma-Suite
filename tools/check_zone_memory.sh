#!/usr/bin/env bash
# Static checks + tests for Zone Memory. Usage: tools/check_zone_memory.sh
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=mods/zone_memory/gamedata
echo "== Lua syntax (luajit -bl)"
for f in "$ROOT"/scripts/*.script; do
	luajit -bl "$f" > /dev/null || { echo "syntax error: $f"; exit 1; }
done
echo "ok"
echo "== XML well-formed + ASCII"
python3 - "$ROOT" <<'PY'
import glob, sys, xml.etree.ElementTree as E
root = sys.argv[1]
bad = 0
for f in glob.glob(root + '/configs/**/*.xml', recursive=True):
    data = open(f, 'rb').read()
    try:
        E.fromstring(data)
    except Exception as e:
        print("parse error", f, e); bad += 1
    if any(b > 126 or (b < 32 and b not in (9, 10, 13)) for b in data):
        print("non-ascii", f); bad += 1
sys.exit(1 if bad else 0)
PY
echo "ok"
echo "== tests"
luajit tests/zone_memory/run_tests.lua | tail -1
