# Bert-Gamma-Suite
A collection of mods for Stalker G.A.M.M.A. by Bert

## The Living Zone addons

Four immersion addons that make the Zone remember. Each one works on its own; installed
together they talk to each other (all integrations switch on only when the other addon is
there).

| Mod | What it does | Page |
|---|---|---|
| **Zone Memory** 0.1.1 | Your character keeps a diary of every day in the Zone, and a new *Past Runs* screen in the main menu keeps every run you played: story, journal, timeline, nerd stats per faction/mutant/weapon, gear, and a graveyard across runs. Built for ironman. | [mod page](modpages/zone_memory/README.md), [details](mods/zone_memory/README.md) |
| **Last Words** 0.1.0 | Some of the dead carry a note, written from what really happened to them: their squad, the mates they lost, where they were heading and what killed them. Some notes lead to a real stash. | [mod page](modpages/last_words/README.md), [details](mods/last_words/README.md) |
| **Acquaintances** 0.1.0 | People you talk to, trade with, walk with or save remember you, greet you by name when you meet again, and you get word when one of them dies. Contacts window and PDA tab. | [mod page](modpages/acquaintances/README.md), [details](mods/acquaintances/README.md) |
| **Dreams & Nightmares** 0.1.0 | After a real sleep you may wake up remembering a dream woven from your last three days: nightmares after a near-death or a lost companion, quiet dreams after quiet days. | [mod page](modpages/dreams/README.md), [details](mods/dreams/README.md) |

How they work together:

- **Last Words + Acquaintances:** someone who knew you always leaves a note, partly written to you.
- **Last Words + Zone Memory:** notes you read go into your journal.
- **Acquaintances + Zone Memory:** deaths of people you knew go into the timeline.
- **Dreams + Zone Memory:** dreams go into the journal, and you may dream of your own fallen characters.

## Development

- All checks (syntax, XML, ASCII, tests for every addon and the integration test):
  `tools/check_all.sh`
- Build MO2-ready zips: `tools/package_all.sh` → `dist/`
- Tests for one addon (LuaJIT + mock engine): `luajit tests/<addon>/run_tests.lua`
- Mod pages and their images: see [`tools/modpages/`](tools/modpages/README.md)
- Research, designs, plans and text catalogues: [`docs/`](docs/)
