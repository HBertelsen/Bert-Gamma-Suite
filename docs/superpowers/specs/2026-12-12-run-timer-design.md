# The Zone Remembers 0.3.0: Run Timer - design

## Goal

A clean run timer for Invictus runs, inside The Zone Remembers. Keep what people like about
the existing run timer addons (the clock itself) and drop the rest: no clutter on screen, no
stats unless the player turns them on. Every stat is still recorded, so Past Runs can show it.

## What the existing addons get wrong (from their ModDB pages and comments)

- The clock starts from game time, so sleeping counts and old saves need a manual fix.
- The clock resets after 24 hours (the OBS version counts on).
- The clock lags or only updates on a key press.

## Design

### Clock on the HUD

- Shows the run's play time: `47:12:09`. Hours count past 24 and never reset.
- Play time is `RUN.playtime_s`, which already counts only active play (not menus, pause,
  loading or sleep), lives in the save and the archive, and stops at death.
- A frame gap over 5 seconds (was 60) is a pause or a hitch and is not counted.
- Muted colour, no box. Hidden whenever the HUD is (inventory, PDA, dialogs, scopes,
  `hud_draw 0`), like the game's own indicators.
- The text is set only when it changes, at most a few times a second: no lag, no key needed.

MCM (all under The Zone Remembers):

| Option | Default |
|---|---|
| Show the run timer | on |
| Hotkey to hide or show it | none |
| Corner: top right, top left, bottom right, bottom left, top centre | top right |
| Nudge X / Y | 0 / 0 |
| Size: small, medium, large | medium |
| Show seconds | on |
| Colour: grey, white, amber, green | grey |

### Optional lines under the clock (all off by default)

Day, session time, kills (people / mutants), headshots, accuracy, distance walked, money,
artefacts, stashes, tasks, storyline steps, close calls, Invictus status. Each has its own
MCM checkbox, off by default.

### New recordings

- `run.timer`: sessions (each time the run is started or loaded), the longest session,
  saves (autosaves count, the level-change save does not), and the start of the current
  session. A level change is not a new session: the transition save (`level_changing()` is
  true while the engine saves for it) carries a mark with a one-shot token that the archive
  also writes to disk. The first load after it takes the token away, so loading that
  autosave again later is a new session. The process clock (`os.clock`, time since the game
  started) must not have gone back, so a restart after a crash is a new session too, and
  the mark expires after 10 minutes.
- Headshot kills for the run are counted from 0.3.0 on.
- Splits: every chapter (start, new level, rank, storyline step, Invictus, death) and every
  timeline event stores the play time when it happened (`pt`).
- The daily snapshot stores the play time at the end of each Zone day.

### Past Runs and the card

- Progress tab: a Run time section first: run time, sessions, longest session, saves,
  real time per Zone day, then the splits (`3:12:40  Reached Yantar`).
- Discord card: the run time line.

## Out of scope

- OBS text file output.
- A manual "set the time" option for runs older than the addon (runs started before the
  install count from the install; the Progress tab says so via the existing mid-run note).

## Tests

- `bzm_timer`: clock format, sessions vs level changes, saves, longest session, HUD lines.
- Splits in chapters, timeline and snapshots; views Time section; card line.
- UI smoke: the HUD window builds, hides with the HUD, toggles with the hotkey, places
  itself in each corner.
