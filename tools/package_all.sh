#!/usr/bin/env bash
# Builds one MO2-ready zip per addon in dist/ (gamedata/ at the root, README and CHANGELOG).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
for pair in "zone_memory:The_Zone_Remembers" "last_words:Last_Words" "acquaintances:Acquaintances" "dreams:Dreams_and_Nightmares" "gamma60:GAMMA_60" "pda_chat:Modern_PDA_Chat" "loot_popups:Lightweight_Loot_Popups" "wide_minimap:Wide_Minimap" "persistent_favorites:Persistent_Favorites"; do
	m=${pair%%:*}; name=${pair##*:}
	v=$(grep -m1 -oE 'Version [0-9]+\.[0-9]+\.[0-9]+' mods/$m/README.md | cut -d' ' -f2)
	out="dist/${name}_${v}.zip"
	rm -f "$out"
	(cd mods/$m && zip -qr "../../$out" gamedata README.md CHANGELOG.md)
	echo "$out"
done
