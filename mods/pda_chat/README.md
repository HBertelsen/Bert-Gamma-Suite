# Modern PDA Chat – a cleaner message feed

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.1.*

Everything that pops up in the PDA message feed – news, stalker chatter, task updates, messages
from traders and from other addons – gets a modern font, takes less room and is easier to read.
The PDA's own message log gets the same look.

- **A modern font.** Roboto Condensed, compact and clear, made for the game in one size per
  screen height (720p to 4K), so it is sharp and the same size on every screen. Latin and
  Cyrillic, with proper quotes and dashes.
- **Less room.** Smaller pictures, tighter lines, a narrower column (about two thirds of the
  game's) and a little air between messages.
- **Easier to read.** The sender on the left in an accent colour, the time on the right in a
  muted grey, the text below in soft white. Behind each message a dark, see-through panel with
  a thin coloured bar, so text stays readable on a bright sky. Everything fades out together.
- **Your choice in MCM.** Accent colour, panel strength, column width, picture size, time on
  or off, the PDA log on or off, the modern font on or off, or the whole thing off.

## Requirements

- G.A.M.M.A., or Anomaly 1.5.3 with **modded exes** (xray-monolith): DXML and DLTX are used.
  The panel and the sender/time layout need modded exes' `on_news_received` callback; on exes
  without it, the font, sizes and colours still change. The panel is only drawn where the
  exe can tell the message's windows are its own to keep (`IsAutoDelete`).
- **MCM** for options (works with defaults without it).

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It
replaces no file: the message layout is changed with DXML when the game loads it, and the font
is added with DLTX, so the load order does not matter and other UI addons keep working (the
changes are applied to whatever version of the files they install). Works on an existing save.

## What else changes

The game has a fixed set of fonts, so the modern font takes the place of **Arial 14**. In
G.A.M.M.A. a few other small texts use Arial 14 too: item counts in the inventory, magazine
counts (Mags Redux), quick-slot counters and hint lines of the Minimalist HUD, and a few option
labels. They get the modern font at about the same height. To keep the old Arial 14, hide
`gamedata/configs/mod_system_bpc_font.ltx` in MO2 and switch **Modern font** off in MCM.

## MCM options

| Option | Default |
|---|---|
| New look for PDA messages | on |
| Modern font | on |
| Panel behind each message | light (off, light, dark) |
| Accent colour | amber (amber, teal, white, green) |
| Column width | normal (compact, normal, wide) |
| Pictures | normal (normal, small, off) |
| Show the time | on |
| Same look in the PDA's message log | on |

Changes show on the next message. The column width takes effect after a level change or
loading a save, and the PDA log options the next time the PDA is built (also after a load).

## Uninstall

Remove the addon. Nothing is stored in your save.

## Known limits (0.1.0)

- Built and tested outside the game: the font atlases are checked the way the engine reads
  them, the XML changes run through modded exes' own DXML, and the per-message part runs
  against window stand-ins. **Not yet tested in a running game.** Errors are logged once per
  message with `!BPC` and the game carries on.
- One font weight, no kerning (the game's font format has neither).
- Dialogs and the rest of the PDA keep their look; the layout of HUD hints is not changed
  (some use Arial 14 and so get the new font, see above).
- The game drops a message that is taller than its whole list. The narrower column makes that
  happen a little sooner: around a thousand characters on the compact width. Game messages are
  far shorter.
- The font files are named for an English (or other Latin) setup. A localization that sets a
  `font_prefix` (some Russian or Central European packs) would look for other file names and
  stop at startup; hide `mod_system_bpc_font.ltx` there.
- Modded exes from before August 2026 pick the font by the classic screen-height bands: 1080p
  gets its own atlas, but 1200 and 1440 lines get the 1080p one (a little small) and 4K the 4K
  one.

## Credits

Roboto Condensed © The Roboto Project Authors, under the SIL Open Font License 1.1 (the
license is in `gamedata/textures/ui/bpc_font_LICENSE_OFL.txt`).

## For modders

The atlases are made by `tools/fontgen/make_font.py` in the repository (any TrueType font,
any weight and size) and checked by `tools/fontgen/check_font.py`. Layout numbers are in
`bpc_style.script`. Tests: `luajit tests/pda_chat/run_tests.lua`.
