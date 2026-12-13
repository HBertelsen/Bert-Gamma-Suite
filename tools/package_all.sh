#!/usr/bin/env bash
# Builds one MO2-ready zip per addon in dist/ (gamedata/ at the root, README and CHANGELOG).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
for pair in "zone_memory:Bert_The_Zone_Remembers" "last_words:Bert_Last_Words" "acquaintances:Bert_Acquaintances" "dreams:Bert_Dreams_and_Nightmares" "gamma60:Bert_GAMMA_60" "pda_chat:Bert_Modern_PDA_Chat" "loot_popups:Bert_Lightweight_Loot_Popups" "wide_minimap:Bert_Wide_Minimap" "persistent_favorites:Bert_Persistent_Favorites" "task_list:Bert_Task_List"; do
	m=${pair%%:*}; name=${pair##*:}
	v=$(grep -m1 -oE 'Version [0-9]+\.[0-9]+\.[0-9]+' mods/$m/README.md | cut -d' ' -f2)
	out="dist/${name}_${v}.zip"
	rm -f "$out"
	(cd mods/$m && zip -qr "../../$out" gamedata README.md CHANGELOG.md)
	echo "$out"
done
