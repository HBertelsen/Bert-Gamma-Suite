# Zone Memory – design

*2026-12-11. Decisions taken in conversation with Bert; Bert opted out of further
questions and asked for a one-shot build ("rather too much than too little").*

## Why

Bert plays ironman. When the character dies the saves are deleted and the run is gone
without a trace. Zone Memory keeps every run: a diary written by the character while
the run is alive, and an archive of past runs in the main menu with the story first and
"nerd stats" one click deeper.

## What

1. **Stalker's Journal** (in-run). The character writes a first-person diary entry per
   in-game day from what actually happened (kills, close calls, places, weather, trades,
   artefacts, tasks, emissions, sleep, companions). Tone shifts with state (low psy =
   fragmented, sleep deprived = short, badly hurt = pain, many kills = hardened, alone
   for long = lonely). Readable in a PDA tab (modded exes dynamic tabs) and/or a hotkey
   window. The player can add own notes. On death a last, unfinished entry is written.
2. **Past Runs** (main menu button). List of all runs (fallen, retired, still alive),
   newest first, with portrait, name, faction, days, cause of death and place. Detail view
   with tabs:
   - **Story** (default, first): obituary, how it ended (killer, place, time, weather,
     body state at death, gear carried, companions), editable epitaph.
   - **Journal**: all entries.
   - **Timeline**: milestones (first visits, first kill per mutant kind, near-death,
     emissions, rank-ups, achievements, lives lost …).
   - **Nerd stats**: per faction (kills, damage dealt, damage taken share, tasks done/
     failed, money traded, goodwill start→end, surrenders, wounded helped, companions),
     per mutant kind, per weapon (kills, shots, hit %, headshots, longest kill, jams),
     body (damage per type and body part, meds used, times under 10 % health), places
     and time (time per level, km walked, nights, emissions, psi storms, sleep),
     economy (earned, spent, per trader, best find, stashes), records, Anomaly's own
     counters snapshot, achievements. Highlights line: most blood on hands, best
     employer, worst enemy.
   - **Gear**: equipment at death / at last save.
   Plus a **Graveyard** view across runs: most common causes of death, average lifespan,
   best run per category (hall of fame).
3. **Ending a run**: ironman final death archives automatically (respecting ironman
   lives). Non-ironman runs show as "still in the Zone" and can be retired manually.
4. **Legacy hook**: store death level/position so later features can use it. Small
   built-in use: rumours of fallen former characters reach a new character.

## Constraints

- Lua scripts, LTX, XML only; reuse existing textures/fonts/sounds.
- Anomaly 1.5.3 + modded exes (GAMMA baseline). Feature-detect anything from modded exes.
- Data outside saves (ironman deletes saves): own files in `$app_data_root$`.
- Mirror to file on every save so a crash at death loses at most the time since last save.
- Must never crash the game: all callbacks guarded; UI handlers guarded.
- English text, all strings in translation XML (translatable). ASCII only in game text.
- All options in MCM, sensible defaults.
- Per-faction/per-weapon detail only exists from install time; Anomaly totals cover the
  whole run. Mid-run installs are marked as such.
