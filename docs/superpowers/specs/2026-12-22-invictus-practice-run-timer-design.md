# Invictus Practice 0.2.0: run timer and stats page – design

## Intent

The owner wants the run timer from The Zone Remembers ("it was nice") in Invictus Practice,
to see how long the run takes while practising. Loading saves is normal here, so one clock is
not enough: other run timers roll back with the save, and the time really played gets lost.
The owner's answer: two times. The clock on the HUD rolls back, the real one is on a stats page.

Goals: the old clock back on the HUD; the real play time never lost; one page with the numbers.
Non-goals: the old timer's 13 optional lines, splits, sessions, Past Runs, an OBS file.
Anti-goals: a real play time that goes back; time counted while paused, in the main menu or
loading; a crash or a changed inventory for players who only want the counters.

## Approaches (where the stats page lives)

1. **A tab in the PDA** (picked by the owner). Found where the player already looks, no key to
   remember. Needs modded exes with dynamic PDA tabs, which G.A.M.M.A. has.
2. An own window on a hotkey: works on any exe, but needs a free key and is easy to forget.
3. More lines in the inventory: no room, the two lines there already reach the line above the
   grid in G.A.M.M.A.'s panel. Dropped.

## What the player gets

**HUD clock ("Run time")**, `5:50:12`, top right, muted grey, no box: the old one. Hours go on
past 24. Hidden whenever the game hides its own HUD (inventory, PDA, talk, scope, `hud_draw 0`).
It lives in the save, so loading a save takes it back to that save's time.

**PDA tab "Practice"**, updated while it is open:

    INVICTUS PRACTICE

    Run time             5:50:12
    Real play time       9:14:37
    Replayed             3:24:25

    Deaths                     3
    Quickloads                14

- Real play time: all play in this playthrough. In the counter file, never goes back.
- Replayed: real play time minus run time.

**MCM "Invictus Practice"**, the old timer's options and defaults: Show the run timer (on),
hotkey to hide or show it (none), Corner (top right; also top left, bottom right, bottom left,
top centre), Nudge sideways / up or down (0), Size (medium; small, large), Show seconds (on),
Colour (grey; white, amber, green). Works without MCM on the defaults.

The deaths and quickloads in the inventory stay as they are.

## How it works

- **Counting:** `actor_on_update` adds the change in `time_global()`, which stands still while
  the game is paused or in the main menu. A gap over 5 seconds is a hitch, not play. Nothing is
  counted while the actor is dead. Whole milliseconds, so nothing is lost to rounding.
- **Run time** goes in the save as `m_data.bip_time_ms`.
- **Real play time** goes in the run's counter file as `played_ms=N`, written on every save, on
  death, after a load and when the level is left (`actor_on_net_destroy`: quickload, quit to
  menu, level change). A crash loses only the time since the last of these.
- A file without `played_ms` (0.1.0) and a save without `bip_time_ms` start at 0. Real play time
  is never less than the run time: a deleted or lost counter file starts at the save's time.
- **HUD window** and **PDA page** only read the numbers; text is set when it changes, at most five
  times a second. The page's work runs only while the engine shows it.
- **PDA tab:** `pda_dynamic_tabs.register`, called in `actor_on_first_update` and not before:
  earlier the engine has no PDA and crashes (The Zone Remembers 0.3.1). Without dynamic tabs
  there is no page and everything else works.
- Callbacks run in `pcall` and log `!BIP`, as before.

## Limits (README)

- Runs already going start both times at 0 at the update. Loading a save from before the update
  starts the run time at 0 again.
- The inventory and the PDA do not pause the game, so time there counts.
- The page has one layout for 4:3 and 16:9.
- "Nothing runs every frame" is no longer true: a small addition runs every frame.

## Left to the builder

File and function names (prefix `bip_`), exact offsets, the mockup for the mod page.
