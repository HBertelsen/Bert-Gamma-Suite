# Changelog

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
