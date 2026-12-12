# Acquaintances – people remember you

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.0.*

The stalkers you deal with remember you, and their deaths mean something.

- **Becoming an acquaintance.** Talk to a stalker, trade with them, take them along as a
  companion, or get them back on their feet when they are wounded. Each one is remembered:
  name, faction, rank, where and when you met, how often, what you did together.
- **Reunions.** When you come close to someone you know on another day, they greet you by
  name with a line that fits your history: the trader you always deal with, the comrade you
  walked with, the one you saved, someone you have not seen for weeks, or a faction that has
  turned hostile since. It also notices when you look half dead, or when it is the middle of
  the night. At most once a day per person, with a pause between any two greetings.
- **Death notices.** When an acquaintance dies anywhere in the Zone, even on another level,
  you get a PDA message with the cause and the place, and a line about how you met. By
  default only for people you met more than once, so an emission does not flood your PDA.
- **Contacts.** A window (hotkey) and a PDA tab with everyone you know, alive or dead:
  relationship ("Met once", "Trading partner", "Comrade", "Owes you their life"...), first
  meeting, last seen, what you did together, and how they died.
- **Together with the other addons.** With **The Zone Remembers**, deaths of acquaintances go into
  the timeline. With **Last Words**, an acquaintance always leaves a note, partly written to
  you.

## Requirements

- S.T.A.L.K.E.R. Anomaly 1.5.3 (G.A.M.M.A. works). No DXML, no file overrides.
- **MCM** for options (works with defaults without it).
- The PDA tab needs modded exes with dynamic PDA tabs (G.A.M.M.A. has them). Without it,
  use the hotkey.

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It
overrides no existing file. Works on an existing save: you start with no contacts.

## MCM options

| Option | Default | What it does |
|---|---|---|
| Greetings | on | Acquaintances greet you when you meet again |
| Greeting chance | 75 % | Chance that they say something (once a day at most) |
| Greeting distance | 8 m | How close you must come |
| They call you by | first name | First name, last name or full name |
| New contact message | on | A short PDA note when someone is added |
| Death notices | on | PDA message when an acquaintance dies |
| Death notices for | people met more than once | Everyone / people met more than once / friends, traders, comrades and people you saved |
| The Zone Remembers timeline | on | Deaths go into The Zone Remembers timeline (if installed) |
| Contacts window key | none | Opens the Contacts window |
| Contacts tab in the PDA | on | Needs dynamic PDA tabs |

## Uninstall

Remove the addon. Saves keep a small extra table that the game ignores.

## Known limits (0.1.0)

- Built and unit-tested outside the game (mock engine, every callback guarded). **Not yet
  tested in a running game** – please report errors from the log (lines start with `!BAC`).
- Greetings arrive as PDA messages with the stalker's portrait; NPCs do not speak them aloud.
- "Helped when wounded" counts when you give a wounded stalker a medkit through the dialog.
- At most 300 people are kept; the least important go first.

## For modders

Lines are in `configs/text/eng/st_bac_lines.xml` (numbered variants `_1.._N`). Other addons
can ask `bac_tracker.knows(id, name)` and `bac_tracker.player_name()`. Tests:
`luajit tests/acquaintances/run_tests.lua`.
