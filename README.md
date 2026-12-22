# Bert-Gamma-Suite
A collection of mods for Stalker G.A.M.M.A. by Bert

## Mods

| Mod | What it does | Page |
|---|---|---|
| **Invictus Practice** 0.2.0 | Practise Invictus on a normal save: a run timer on the HUD that rolls back with your save, and a page in the PDA with the time you really played, deaths, quickloads, your best streak and what killed you. The counts are kept outside the save, so loading an older save never takes them back. | [mod page](modpages/invictus_practice/README.md), [details](mods/invictus_practice/README.md) |
| **Lightweight Loot Popups** 1.4.0 | See what you looted: each item with its icon and count as a short popup, or as one PDA chat message per loot that looks like the game's own *Item received:* messages. Disassembled and field-stripped items show with their parts. Names are coloured by rarity. | [mod page](modpages/loot_popups/README.md), [details](mods/loot_popups/README.md) |
| **Minimal Chat** 0.4.0 | The game's messages (stalkers, tasks, items received, other addons) as small grey text in the lower left corner: the sender, a small clock and the text. Under them small bars for health, stamina and each part of the body, in place of G.A.M.M.A.'s health panel; they hide when you are fully healed. A bar shows up for some seconds when your reputation or the goodwill of a faction changes, with how far it is to the next step; another one, with a tick and a sound, when all objectives of a task are done. The PDA keeps its message log. | [mod page](modpages/minimal_chat/README.md), [details](mods/minimal_chat/README.md) |

## Development

- All checks (syntax, XML, ASCII, tests for every addon): `tools/check_all.sh`
- Build MO2-ready zips: `tools/package_all.sh` → `dist/`
- Publish the downloads the mod pages point to: Actions → **Publish downloads** → Run workflow
  on `main` (every addon, or the ones you name; releases that exist are skipped), or locally
  `python3 tools/release.py --publish [mod]` (GitHub releases `<mod>-v<version>`; without
  `--publish` a dry run)
- Tests for one addon (LuaJIT + mock engine): `luajit tests/<addon>/run_tests.lua`
- Mod pages and their images: see [`tools/modpages/`](tools/modpages/README.md). Every addon has
  one, with a browsable version history read from its `CHANGELOG.md`; `tools/check_all.sh`
  fails when a page is missing or out of date
- Research, designs and plans: [`docs/`](docs/)
