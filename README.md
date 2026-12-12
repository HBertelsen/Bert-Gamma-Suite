# Bert-Gamma-Suite
A collection of mods for Stalker G.A.M.M.A. by Bert

## Mods

| Mod | What it does | Folder |
|---|---|---|
| **Zone Memory** 0.1.1 | Your character keeps a diary of every day in the Zone, and a new *Past Runs* screen in the main menu keeps every run you played: story, journal, timeline, nerd stats per faction/mutant/weapon, gear, and a graveyard across runs. Built for ironman. | [`mods/zone_memory`](mods/zone_memory/README.md) |

## Development

- Tests (LuaJIT + mock engine): `luajit tests/zone_memory/run_tests.lua`
- All checks (syntax, XML, tests): `tools/check_zone_memory.sh`
- Build an MO2-ready zip: `tools/package_zone_memory.sh` → `dist/`
- Research and design notes: [`docs/`](docs/)
