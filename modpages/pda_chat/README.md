![Modern PDA Chat](img/banner.png)

# Modern PDA Chat

*A cleaner PDA message feed: a modern font, less room, easier to read.*  
An addon for S.T.A.L.K.E.R. Anomaly 1.5.3 and G.A.M.M.A. by Bert. Version 0.1.0 ([version history](#version-history)).

Everything that pops up in the PDA message feed (news, stalker chatter, task updates, traders, other addons) gets a modern font, takes less room and is easier to read on any scene. The PDA's own message log gets the same look.

## What it does

- **A modern font.** Roboto Condensed, compact and clear, made for the game in one size per screen height from 720p to 4K, so it is sharp and the same size everywhere. Latin and Cyrillic, with proper quotes and dashes.
- **Less room.** Smaller pictures, tighter lines, a column about two thirds as wide as the game's, and a little air between messages.
- **Easier to read.** The sender on the left in an accent colour, the time on the right in a muted grey, the text below in soft white. A dark, see-through panel with a thin coloured bar behind each message, fading out with it.
- **No files replaced.** The layout is changed with DXML as the game loads it and the font is added with DLTX, so other UI addons keep working and the load order does not matter.

![Four messages as the mod draws them, at 1920 x 1080 and 1:1 pixels: the default look, and teal with a dark panel, small pictures and no time. The pictures and the scene are stand-ins.](img/preview.png)  
*Four messages as the mod draws them, at 1920 x 1080 and 1:1 pixels: the default look, and teal with a dark panel, small pictures and no time. The pictures and the scene are stand-ins.*

## Screenshots

In-game screenshots are coming.

![The message feed in game](img/shot_feed.png)  
*The message feed in game*

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It overrides no existing file, so the load order does not matter. Works on an existing save.

**Requirements**

- G.A.M.M.A., or Anomaly 1.5.3 with modded exes (DXML, DLTX, and the on_news_received callback for the panel and the sender/time layout)
- MCM for options (defaults work without it)

## Options (MCM)

| Option | Default |
|---|---|
| New look for PDA messages | on |
| Modern font | on |
| Panel behind each message | light |
| Accent colour | amber |
| Column width | normal |
| Pictures | normal |
| Show the time | on |
| Same look in the PDA's message log | on |

## Known limits

- Not yet tested in a running game. Errors are logged once per message with !BPC and the game carries on.
- The modern font takes the place of Arial 14, which the game also uses for item counts, some hints and a few option labels.
- One font weight and no kerning: the game's font format has neither.

## Version history

**0.1.0 – 2026-12-13** (current)

First build: Roboto Condensed atlases for screen heights 720 to 2160 in the Arial 14 slot
(DLTX); message items, the HUD column and the PDA log restyled with DXML; sender left, time
right, panel and accent bar through `on_news_received`; MCM options.

Technical details, uninstall and how it works: [mods/pda_chat/README.md](../../mods/pda_chat/README.md).
