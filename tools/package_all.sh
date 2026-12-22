#!/usr/bin/env bash
# Builds one MO2-ready zip per addon in dist/ (gamedata/ at the root, README and CHANGELOG).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
for pair in "invictus_practice:Bert_Invictus_Practice" "loot_popups:Bert_Lightweight_Loot_Popups" "minimal_chat:Bert_Minimal_Chat"; do
	m=${pair%%:*}; name=${pair##*:}
	v=$(grep -m1 -oE 'Version [0-9]+\.[0-9]+\.[0-9]+' mods/$m/README.md | cut -d' ' -f2)
	out="dist/${name}_${v}.zip"
	rm -f "$out"
	(cd mods/$m && zip -qr "../../$out" gamedata README.md CHANGELOG.md)
	echo "$out"
done
