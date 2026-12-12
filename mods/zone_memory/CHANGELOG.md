# Changelog

## 0.2.0 – 2026-12-12 – The Zone Remembers

Renamed from Zone Memory and built for Invictus players. Old archives and saves keep working.

- Invictus watch: live checklist of the achievement conditions, message and record when one
  is lost, badge on every run (standing, lost, fallen, achieved). Read-only.
- Lost to the Zone progress: Living Legend 20, Mortal Sin 20, Operation Afterglow 10 steps,
  with the day of each step; works after a mid-run install.
- Growth: one snapshot per day, shown as bar rows; the road: chapters with loadouts.
- Ghost of the best former life (same-day comparison, messages when you pass it).
- Where they fell: message at the death spot of a former character.
- The last minute: hits, heals, kills and health of the final two minutes, plus unused
  medicine.
- Graveyard: memorial wall, "furthest in the story" record. Discord card export.
- Archive: `.bak` of every run file and the index; damaged files fall back to it.
- New Progress tab in Past Runs and in the journal window / PDA tab.

## 0.1.1 – 2026-12-12

Works together with the other Living Zone addons (all optional).

- New public API for other addons: `bzm_tracker.add_entry(kind, text)` (journal kinds
  `note`, `dream`, `found_note`) and `bzm_tracker.add_timeline(kind, fields)` (only
  `acquaintance_died`; core events cannot be faked).
- Journal shows "(dream)" and "(found note)" entries from Dreams & Nightmares and Last Words.
- Timeline shows "<name>, someone you knew, died in <level>." from Acquaintances.
- Dreams & Nightmares reads the Past Runs archive to dream of your fallen characters.

## 0.1.0 – 2026-12-12

First build.

- Stalker's Journal: daily first-person entries from tracked events, mood-dependent tone,
  last unfinished entry at death, own notes, "today so far" preview. PDA tab + hotkey.
- Past Runs main-menu screen: Story, Journal, Timeline, Nerd stats, Gear, Graveyard,
  epitaph, text export, delete.
- Tracking: kills, damage dealt/taken per faction and mutant kind, weapons (shots, hits,
  headshots, longest kill, jams), body damage by type and part, medicine and food, trades
  per trader, jobs per faction, goodwill, artefacts, stashes, emissions, psi storms,
  companions, rank-ups, achievements, places and time, distance walked, sleep, records.
- Ironman-aware archiving (extra lives = lost lives), retire for normal runs.
- Rumours of fallen former characters.
- MCM options.
