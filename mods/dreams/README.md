# Dreams & Nightmares

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.0.*

Sleep is more than a time skip. The last few days follow you into it.

- **Dreams from what happened.** After a real sleep (3 hours or more) there is a chance to
  wake up remembering a dream: a black screen with a few lines of text, closed by a click
  or a key, or by itself after half a minute.
- **Woven from the last three days.** The mutants and people you killed, the thing that
  nearly killed you, a companion who died, the places you were, an emission, an artefact
  you found, the money you made, the rain.
- **Moods.** A *nightmare* after a near-death, a dead companion, low psy health, a bloody
  day, an emission or a boss mutant. A *quiet dream* after quiet days. A *strange* one now
  and then, because it is the Zone. Otherwise a *memory*.
- **Nightmares cost something.** Waking from one takes a little psy health (option).
- **With The Zone Remembers installed** dreams are written into your journal, and you may dream of
  your own fallen characters from Past Runs, without knowing why the face is familiar.

## Requirements

- S.T.A.L.K.E.R. Anomaly 1.5.3 (G.A.M.M.A. works). No DXML, no file overrides.
- **MCM** for options (works with defaults without it).

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It
overrides no existing file. Works on an existing save; dreams need a few days of memories
to get interesting.

## MCM options

| Option | Default | What it does |
|---|---|---|
| Dream chance | 60 % | Chance to remember a dream after a real sleep |
| Minimum sleep | 3 h | Shorter naps are dreamless |
| Nightmares cost psy health | on | A small psy hit when you wake from a nightmare |
| Nightmare psy cost | 10 % | How hard it hits |
| Dream of fallen characters | on | Needs The Zone Remembers |
| Fallen characters | 30 % | How often a dream may reach back to them |
| Write dreams in the journal | on | Needs The Zone Remembers |
| Last dream key | none | Shows the last dream again |

## Uninstall

Remove the addon. Saves keep a small extra table that the game ignores.

## Known limits (0.1.0)

- Built and unit-tested outside the game (mock engine, every callback guarded). **Not yet
  tested in a running game** – please report errors from the log (lines start with `!BDR`).
- The dream is shown about a second and a half after the sleep screen closes. If another
  addon opens a window at the same moment, the dream may appear behind or above it.
- The black screen uses stock textures; if it looks grey rather than black on your setup,
  please report it.

## For modders

Text is in `configs/text/eng/st_bdr_dreams.xml` (openings, motifs and wakings per mood,
numbered `_1.._N`). The catalogue is `docs/dreams/templates.md` in the repository. Tests:
`luajit tests/dreams/run_tests.lua`.
