# The Zone Remembers – Journal, Past Runs & Invictus

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.3.2 (formerly Zone
Memory).*

An Invictus attempt is one life of a hundred hours or more, and when it ends, everything is
gone. The Zone Remembers keeps it: what you lived through, how far you got, how the run grew,
what you carried, and the last minute before it ended. A former life is never forgotten.

**New in 0.3: a clean run timer.**

- **Run timer on the HUD.** The run's play time in a corner, `47:12:09`, in a muted colour
  with no box. It counts only real play (not menus, pause, loading or sleep), the hours go
  on past 24, it never resets, and it lives in your save. Hidden whenever the HUD is.
  Corner, size, colour, seconds and a hotkey to hide it are in MCM.
- **Nothing else on screen unless you want it.** Thirteen optional lines can go under the
  clock (day, session, kills, headshots, accuracy, distance, money, artefacts, stashes,
  tasks, storyline steps, close calls, Invictus), all **off by default**. Everything is
  recorded either way.
- **Run time in Past Runs.** The Progress tab starts with the run time, sessions, the
  longest session, saves (autosaves too) and time per Zone day, then the **splits**: the run time at every
  chapter of the road ("3:12:40  Day 5  Reached Yantar"). The Discord card shows the time.

**From 0.2: built for Invictus.**

- **Invictus watch.** Shows while you play whether your run still meets every condition of
  G.A.M.M.A.'s Invictus achievement: story mode, ironman from day 1, never died twice,
  hardest gameplay and progression difficulty, never changed, no debug. The moment one is
  lost you get a message, and the day, time and reason are kept. Read-only: the addon never
  changes anything in your game, so it cannot cost you the achievement.
- **Lost to the Zone progress.** Living Legend (20 steps), Mortal Sin (20) and Operation
  Afterglow (10), each step with the day you reached it and the game's own task title for
  the next one. Correct even when installed mid-run.
- **Growth.** A snapshot of every in-game day (rank, money, carried value, kills, story
  steps, distance) shown as bar rows from day 1 to now.
- **The road.** The run split into chapters at rank-ups, story steps, first visits and
  Invictus moments, each with the loadout you carried when it changed.
- **Ghost of your best run.** Compares you with your furthest former character on the same
  day, and tells you when you outlive them or get further in the story.
- **Where they fell.** Stand where a former character died and the Zone reminds you.
- **The last minute.** For a dead run: every hit, heal, kill and health drop of the final two
  minutes, and what was still in the backpack ("Medkit x2").
- **Memorial and records** in the Graveyard, an **Invictus badge** on every run, a short
  **Discord card** next to the text export, and **backups** of every archive file.

**Still here from 0.1:**

- **Stalker's Journal.** Your character writes a diary entry for every day in the Zone,
  in first person, from what actually happened: the bandits at the car park, the
  bloodsucker in the tunnel, the emission you sat out in a cellar, the artefact you sold too
  cheap. The tone follows your state: low psy health makes the entries fragmented and
  whispering, exhaustion makes them short, wounds make them hurt. Read it in the PDA
  (Journal tab) or on a hotkey, and write your own notes into it.
- **Past Runs.** A new main-menu button. Every character you ever played is kept here, the
  fallen, the retired and the ones still out there. Open one and you get:
  - **Story**: obituary, epitaph (write your own), how it ended (killer, place, time,
    weather, body state, what you carried, who was with you), lives lost.
  - **Journal**: every entry, including the last unfinished one.
  - **Timeline**: first visits, first kill of each mutant kind, near-deaths, emissions,
    rank-ups, achievements, companions, jobs, finds.
  - **Nerd stats**: per faction (killed, damage dealt, share of damage taken, jobs done and
    failed, money traded, goodwill start→end, surrenders, companions), per mutant kind,
    per weapon (kills, shots, hit %, headshots, longest kill, jams), body (damage by type
    and body part, medicine, food, times under 10 % health), places and time, money and
    traders, records, and the game's own counters and achievements.
  - **Gear**: what you carried at the end, and what you started with.
  - **Graveyard**: across all runs – what kills you most, deadliest places, average
    lifespan, hall of fame.
  - **Export text**: writes the whole run to a `.txt` file you can share.
- **Rumours of the fallen.** When a new character reaches a place where one of your former
  characters died, stalkers tell the story.

## Requirements

- S.T.A.L.K.E.R. Anomaly 1.5.3 with **modded exes** (xray-monolith) – G.A.M.M.A. has them.
  DXML is needed for the main-menu button; `actor_on_death`, buy/sell and task callbacks are
  used when present.
- **MCM** for options (works with defaults without it).
- The PDA tab needs a modded exes build with dynamic PDA tabs (`pda_dynamic_tabs`). Without
  it, use the hotkey (set it in MCM).

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root) and
put it **at the bottom** of the left pane. Zone Memory overrides no existing file, so the
order does not matter for conflicts.

Starting a new game is best. Installing mid-run works: the run is marked as such, detailed
numbers start from that day, and the game's own counters still cover everything.

## How runs end

- **Ironman:** when your last life is gone, the run is archived as *fallen* with its last
  journal entry and obituary – before the game deletes your saves. If ironman gives you
  extra lives, each death is remembered as a lost life and the run goes on.
- **Normal game:** the run stays *still out there*. Deaths are remembered as lost lives
  (MCM option). Use **Retire character** (Journal window or Past Runs) to close the story.
  Loading an older save brings a retired character back; the save is always the truth.

## Where the data lives

In the game's `appdata` folder (with MO2: usually the *overwrite* folder):

- `zone_memory_index.bzm` – the list shown in Past Runs
- `zone_memory_run_<id>.bzm` – one file per run (plain Lua table, readable)
- `zone_memory_<name>_<id>.txt` – text exports, and `..._card.txt` – the short card
- `*.bak` – the previous version of each archive file (used if a file is damaged)
- A deleted run's files are emptied, not removed (the game's scripts cannot delete files);
  empty files are ignored. `*.bzm.tmp` files left by 0.3.1 and older can be deleted.
- `zone_memory_transition.bzm` – a short-lived mark between a level change and the next
  load, so the run timer knows it is the same session

The run is also stored inside your save. The archive is written on every save, on level
changes, at death and every 10 minutes (MCM).

## MCM options

Write a journal, Write quiet days too, Notify on new entry, Events per entry, Journal
hotkey, Journal tab in the PDA, Count deaths in normal runs, Rumours of the fallen, Archive
interval, Invictus watch, Ghost of your best run, Where they fell, Last minute.

Run timer: Show the run timer (on), Hide or show hotkey, Corner (top right), Nudge
sideways / up or down, Size (medium), Show seconds (on), Colour (grey). Lines under the
timer: one checkbox per line, all off. Debug log last.

## Uninstall

Remove the addon. Your archive files stay in `appdata` and are picked up again if you
reinstall. Saves made with Zone Memory keep a small extra table that the game ignores.

## Invictus, honestly

The watch reads the same flags G.A.M.M.A. checks when it unlocks the achievement
(`game_achievements.invictus_requirements`). It never gives or removes them and never
touches difficulty, ironman state or debug mode. Nothing from a former character is given
back to the next one: no gear, no stash. The Zone remembers; it does not help.

## Works with the Living Zone addons

All optional; each addon switches its part on only when the other one is installed.

- **Last Words** – notes you read on the dead are copied into your journal as "(found note)".
- **Acquaintances** – when someone you know dies, the timeline says so.
- **Dreams & Nightmares** – dreams are written into the journal as "(dream)", and you may
  dream of your own fallen characters from Past Runs.

## Known limits (0.3.2)

- Built and unit-tested outside the game (mock engine + the real DXML parser against
  G.A.M.M.A.'s main menu). **Not yet tested in a running game** – please report errors
  from the log (lines start with `!BZM`). Every callback is guarded: a bug logs once and the
  game carries on.
- One UI layout for 4:3 and 16:9 (slightly wide on widescreen).
- Per-faction surrender and wounded-helped counts come from the game's totals, so they
  are listed under "Strangers".
- Hit % counts bullets (shotgun pellets one by one when modded exes reports them).
- The run timer counts from the moment the addon first saw the run: a run started before
  the install counts from the install (Past Runs says so).
- A frame that takes more than 5 seconds (a pause or a hitch) is not counted as play.

## For modders

All text is in `configs/text/eng/st_bzm_journal.xml`, `st_bzm_obituary.xml`,
`st_bzm_nouns.xml` and `ui_st_bzm.xml`. Journal variants are numbered `_1.._N`; add more
and the engine picks them up. See `docs/zone_memory/templates.md` in the repository for the
catalogue and placeholders. Tests: `luajit tests/zone_memory/run_tests.lua`.
