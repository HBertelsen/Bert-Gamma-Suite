![The Zone Remembers](img/banner.png)

# The Zone Remembers

A run timer and diary for Invictus runs. Every run is kept.

**[Download 0.3.2](https://github.com/HBertelsen/Bert-Gamma-Suite/releases/download/zone_memory-v0.3.2/Bert_The_Zone_Remembers_0.3.2.zip)** (zip for Mod Organizer 2)

- **Run timer.** Play time on the HUD, with splits.
- **Invictus watch.** A live check of every condition.
- **Past runs.** Every character: how far, and how it ended.

Needs Anomaly 1.5.3 with modded exes (G.A.M.M.A. has them). MCM optional. Install with Mod Organizer 2.

![The run timer on the HUD, and the run time with splits](img/mock_timer.png)

<details>
<summary>Version history (0.3.2 – 2026-12-13 – archive files)</summary>

**0.3.2 – 2026-12-13 – archive files** (current)

The game's scripts cannot rename or delete files, and 0.3.1 counted on that:
- The archive now keeps a `.bak` of every file again, and no longer leaves a `.tmp` next to
  each file. Old `*.bzm.tmp` files in the appdata folder can be deleted.
- A deleted run now stays deleted (its files are emptied), also when the list is rebuilt.
- The run timer's level-change mark is used once, not on every later load.

**0.3.1 – 2026-12-12 – crash fix**

- Fixed a crash to desktop while a game loads (access violation in `get_pda_menu`, from
  `pda_dynamic_tabs` via `ui_bzm_journal.on_game_start`). The Journal tab in the PDA is now
  added once you are in the game (`actor_on_first_update`), when the game's own HUD is
  built; before that the PDA menu does not exist yet.

**0.3.0 – 2026-12-12 – Run timer**

- Run timer on the HUD: play time as `H:MM:SS`, hours past 24, never resets, stored in the
  save. Counts only real play. Hidden with the HUD. MCM: on/off (on), hotkey, corner,
  nudge, size, seconds, colour.
- Thirteen optional lines under the clock (day, session, kills, headshots, accuracy,
  distance, money, artefacts, stashes, tasks, storyline steps, close calls, Invictus), all
  off by default.
- New records: sessions, longest session, saves (autosaves count, the level-change save
  does not), headshot kills (from 0.3.0 on), and the run time of every chapter, timeline
  event and daily snapshot (splits). A load right after a level change continues the
  session; loading that autosave again later, or after a crash, starts a new one.
- Past Runs: the Progress tab opens with Run time and the splits. The Discord card shows
  the run time.
- Play time: a frame gap over 5 seconds (was 60) is no longer counted.

**0.2.0 – 2026-12-12 – The Zone Remembers**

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

**0.1.1 – 2026-12-12**

Works together with the other Living Zone addons (all optional).

- New public API for other addons: `bzm_tracker.add_entry(kind, text)` (journal kinds
  `note`, `dream`, `found_note`) and `bzm_tracker.add_timeline(kind, fields)` (only
  `acquaintance_died`; core events cannot be faked).
- Journal shows "(dream)" and "(found note)" entries from Dreams & Nightmares and Last Words.
- Timeline shows "<name>, someone you knew, died in <level>." from Acquaintances.
- Dreams & Nightmares reads the Past Runs archive to dream of your fallen characters.

**0.1.0 – 2026-12-12**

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

</details>

[Details](../../mods/zone_memory/README.md)
