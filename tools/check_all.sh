#!/usr/bin/env bash
# Static checks + tests for every Living Zone addon. Usage: tools/check_all.sh
set -euo pipefail
cd "$(dirname "$0")/.."
MODS="zone_memory last_words acquaintances dreams gamma60 pda_chat loot_popups wide_minimap persistent_favorites task_list"
echo "== Lua syntax (luajit -bl)"
for m in $MODS; do
	for f in mods/$m/gamedata/scripts/*.script; do
		luajit -bl "$f" > /dev/null || { echo "syntax error: $f"; exit 1; }
	done
done
echo "ok"
echo "== only functions the game's Lua has (no os.remove, os.rename, os.execute, os.exit, io.popen)"
python3 tools/check_engine_lua.py $MODS
echo "ok"
echo "== XML well-formed + ASCII, LTX ASCII"
python3 - $MODS <<'PY'
import glob, sys, xml.etree.ElementTree as E
bad = 0
for m in sys.argv[1:]:
    root = f"mods/{m}/gamedata"
    for f in glob.glob(root + '/configs/**/*.xml', recursive=True):
        data = open(f, 'rb').read()
        try:
            E.fromstring(data)
        except Exception as e:
            print("parse error", f, e); bad += 1
        if any(b > 126 or (b < 32 and b not in (9, 10, 13)) for b in data):
            print("non-ascii", f); bad += 1
    for f in glob.glob(root + '/configs/**/*.ltx', recursive=True):
        if any(b > 126 for b in open(f, 'rb').read()):
            print("non-ascii", f); bad += 1
sys.exit(1 if bad else 0)
PY
echo "ok"
echo "== font atlases (Modern PDA Chat)"
python3 tools/fontgen/check_font.py > /dev/null || { python3 tools/fontgen/check_font.py; exit 1; }
echo "ok"
echo "== no file is shipped by two addons"
python3 - $MODS <<'PY'
import os, sys
seen = {}
bad = 0
for m in sys.argv[1:]:
    for d, _, files in os.walk(f"mods/{m}/gamedata"):
        for f in files:
            rel = os.path.relpath(os.path.join(d, f), f"mods/{m}/gamedata")
            if rel in seen:
                print("same file in", seen[rel], "and", m, ":", rel); bad += 1
            seen[rel] = m
sys.exit(1 if bad else 0)
PY
echo "ok"
echo "== every addon has an up-to-date mod page with its version history"
python3 tools/modpages/build_pages.py --check || { echo "rebuild: python3 tools/modpages/build_pages.py"; exit 1; }
echo "ok"
echo "== tests"
for t in $MODS integration; do
	printf "%-14s" "$t"
	luajit tests/$t/run_tests.lua | tail -1
done
