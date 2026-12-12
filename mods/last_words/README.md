# Last Words – notes on the dead

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.0.*

Some of the stalkers who die in the Zone carry a note. It is not a random line from a list:
it is written from what really happened to them.

- **Written from the facts.** The note knows the stalker's faction and rank, the mates
  still alive in their squad, the ones the squad lost on the way, where the squad came from
  and where it was heading, the place and the time, the weather, and what killed them: a
  bloodsucker, a Duty patrol, an Electro, the emission, a psi storm or bleeding out.
- **Many voices.** About 200 hand-written lines: Duty writes reports to headquarters,
  Monolith writes prayers, Sin talks about the Zone as a mouth, bandits curse, loners joke.
  The note is written on whatever was at hand (a vodka label, a map, a cigarette packet).
- **Some notes point to a real stash.** Reading such a note for the first time puts the
  stash on your PDA (25 % of notes by default).
- **Notes from people you knew.** With **Acquaintances** installed, a stalker who knew you
  always leaves a note, and part of it is written to you, by name.
- **Into the journal.** With **The Zone Remembers** installed, a note you read is copied into your
  journal.

Notes appear in the body as an item (*Crumpled note*). Use it to read it. The text lives in
your save, so it is the same every time you read it.

## Requirements

- S.T.A.L.K.E.R. Anomaly 1.5.3 (G.A.M.M.A. works). No DXML, no file overrides.
- **MCM** for options (works with defaults without it).

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It
overrides no existing file, so its place in the load order does not matter. Works on an
existing save.

## MCM options

| Option | Default | What it does |
|---|---|---|
| Chance of a note | 20 % | How often a dead stalker carries a note |
| Veterans write more | on | +15 % for veterans and up |
| Notes with a stash | 25 % | Share of notes that point to a real stash |
| Copy notes to the journal | on | Read notes go into The Zone Remembers journal (if installed) |

## Uninstall

Remove the addon. Notes already in bodies become plain items without text; the game
carries on. Saves keep a small extra table that the game ignores.

## Known limits (0.1.0)

- Built and unit-tested outside the game (mock engine, every callback guarded). **Not yet
  tested in a running game** – please report errors from the log (lines start with `!BLW`).
- Story characters, traders and zombified stalkers never carry notes.
- Stalkers killed by an anomaly carry no note: the game only reports deaths with a stalker
  or mutant as the killer. Emission and psi-storm deaths do get notes.
- Place names come from the game's own smart terrain names ("Rookie Village"); a place
  without a name is left out of the note.
- The note item uses the stock letter icon.

## For modders

All text is in `configs/text/eng/st_blw_notes.xml` (numbered variants `_1.._N`; add more and
they are picked up) and `st_blw_nouns.xml`. The catalogue with placeholders is
`docs/last_words/templates.md` in the repository. Tests: `luajit tests/last_words/run_tests.lua`.
