# Bert-Gamma-Suite
A collection of mods for Stalker G.A.M.M.A. by Bert

## The Living Zone addons

Four immersion addons that make the Zone remember. Each one works on its own; installed
together they talk to each other (all integrations switch on only when the other addon is
there).

| Mod | What it does | Page |
|---|---|---|
| **The Zone Remembers** 0.3.2 (formerly Zone Memory) | A former life is never forgotten. Your character keeps a diary of every day, and the main menu keeps every run you played: story, journal, timeline, nerd stats, gear, graveyard. Built for Invictus: a clean run timer on the HUD with splits, live check of the achievement conditions, progress through the three Lost to the Zone storylines, day-by-day growth, loadouts, the ghost of your best run, and the last minute before death. | [mod page](modpages/zone_memory/README.md), [details](mods/zone_memory/README.md) |
| **Last Words** 0.1.0 | Some of the dead carry a note, written from what really happened to them: their squad, the mates they lost, where they were heading and what killed them. Some notes lead to a real stash. | [mod page](modpages/last_words/README.md), [details](mods/last_words/README.md) |
| **Acquaintances** 0.1.1 | People you talk to, trade with, walk with or save remember you, greet you by name when you meet again, and you get word when one of them dies. Contacts window and PDA tab. | [mod page](modpages/acquaintances/README.md), [details](mods/acquaintances/README.md) |
| **Dreams & Nightmares** 0.1.0 | After a real sleep you may wake up remembering a dream woven from your last three days: nightmares after a near-death or a lost companion, quiet dreams after quiet days. | [mod page](modpages/dreams/README.md), [details](mods/dreams/README.md) |

How they work together:

- **Last Words + Acquaintances:** someone who knew you always leaves a note, partly written to you.
- **Last Words + The Zone Remembers:** notes you read go into your journal.
- **Acquaintances + The Zone Remembers:** deaths of people you knew go into the timeline.
- **Dreams + The Zone Remembers:** dreams go into the journal, and you may dream of your own fallen characters.

## Tools

| Mod | What it does | Page |
|---|---|---|
| **GAMMA 60%** 0.1.0 | G.A.M.M.A. on a 60% keyboard: moves the bindings that sit on the numpad and arrows to keys you have, and puts the Quick Action Wheel on the middle mouse button. Never takes a key you use. | [mod page](modpages/gamma60/README.md), [details](mods/gamma60/README.md) |
| **Modern PDA Chat** 0.1.2 | A cleaner PDA message feed: a modern font (Roboto Condensed, sharp at every resolution), less room, sender and time on one line, a see-through panel behind each message. The PDA log gets the same look. Replaces no file. | [mod page](modpages/pda_chat/README.md), [details](mods/pda_chat/README.md) |
| **Lightweight Loot Popups** 1.4.0 | See what you looted: each item with its icon and count as a short popup, or as one PDA chat message per loot that looks like the game's own *Item received:* messages. Disassembled and field-stripped items show with their parts. Names are coloured by rarity. | [mod page](modpages/loot_popups/README.md), [details](mods/loot_popups/README.md) |
| **Wide Minimap** 0.1.0 | A bigger, rectangular minimap along the bottom edge, shaped like the PDA. Width, height, opacity, position and north up in MCM. | [mod page](modpages/wide_minimap/README.md), [details](mods/wide_minimap/README.md) |
| **Persistent Favorites** 0.1.1 | Your inventory favorites and junk marks in one list shared by every run, so a new character has them from the start. | [mod page](modpages/persistent_favorites/README.md), [details](mods/persistent_favorites/README.md) |
| **Task List** 0.1.1 | Your PDA tasks as a very small list right above the minimap: the active task first and bright, the others dimmer. Follows Wide Minimap's size and place. | [mod page](modpages/task_list/README.md), [details](mods/task_list/README.md) |

## Development

- All checks (syntax, XML, ASCII, tests for every addon and the integration test):
  `tools/check_all.sh`
- Build MO2-ready zips: `tools/package_all.sh` → `dist/`
- Publish the downloads the mod pages point to: Actions → **Publish downloads** → Run workflow
  on `main` (every addon, or the ones you name; releases that exist are skipped), or locally
  `python3 tools/release.py --publish [mod]` (GitHub releases `<mod>-v<version>`; without
  `--publish` a dry run)
- Tests for one addon (LuaJIT + mock engine): `luajit tests/<addon>/run_tests.lua`
- Mod pages and their images: see [`tools/modpages/`](tools/modpages/README.md). Every addon has
  one, with a browsable version history read from its `CHANGELOG.md`; `tools/check_all.sh`
  fails when a page is missing or out of date
- Game font atlases from any TrueType font (Modern PDA Chat): `python3 tools/fontgen/make_font.py`,
  checked by `python3 tools/fontgen/check_font.py`
- Research, designs, plans and text catalogues: [`docs/`](docs/)
