#!/usr/bin/env python3
"""Fails when an addon script uses a function the game's Lua does not have.

The modded exes (xray-monolith, src/xrServerEntities/script_storage.cpp, disable_os_funcs)
remove os.execute, os.rename, os.remove, os.exit and io.popen. A call to one of them is an
error in the game ("attempt to call field 'remove' (a nil value)"), even when the tests pass.
Comments are ignored. Usage: python3 tools/check_engine_lua.py <mod> [<mod> ...]
"""
import glob
import re
import sys

PATTERN = re.compile(r"\b(os\s*\.\s*(remove|rename|execute|exit)|io\s*\.\s*popen)\b")


def main(mods):
    bad = 0
    for m in mods:
        for f in sorted(glob.glob(f"mods/{m}/gamedata/scripts/*.script")):
            for n, line in enumerate(open(f, encoding="latin-1"), 1):
                code = line.split("--", 1)[0]
                if PATTERN.search(code):
                    print(f"{f}:{n}: not in the game's Lua: {line.strip()}")
                    bad += 1
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
