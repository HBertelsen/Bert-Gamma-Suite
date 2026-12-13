![Modern PDA Chat](img/banner.png)

# Modern PDA Chat

A cleaner PDA message feed that is easier to read.

**[Download 0.1.2](https://github.com/HBertelsen/Bert-Gamma-Suite/releases/download/pda_chat-v0.1.2/Bert_Modern_PDA_Chat_0.1.2.zip)** (zip for Mod Organizer 2)

- **Modern font.** Roboto Condensed, sharp from 720p to 4K.
- **Less clutter.** Smaller pictures, tighter lines, a narrower column.
- **Replaces nothing.** Works next to other UI addons.

Needs Anomaly 1.5.3 with modded exes (G.A.M.M.A. has them). MCM optional. Install with Mod Organizer 2.

![Messages in the new look](img/preview.png)

<details>
<summary>Version history (0.1.2 – 2026-12-13 – readable text)</summary>

**0.1.2 – 2026-12-13 – readable text** (current)

- Fixed black, unreadable message text in G.A.M.M.A. The font atlases were alpha-only; with
  G.A.M.M.A.'s Tactical Fonts the game draws that font slot with the texture's own colour, which
  made every letter black. The atlases are now white with the letters in alpha, so the text has
  its colours with or without Tactical Fonts. Same letters, same sizes.

**0.1.1 – 2026-12-13 – safety**

- The panel behind each message is only drawn when the game's own message windows can be
  moved safely: on an exe that would free them, the messages show without the panel instead
  of crashing. No change on G.A.M.M.A.'s exes.

**0.1.0 – 2026-12-13**

First build: Roboto Condensed atlases for screen heights 720 to 2160 in the Arial 14 slot
(DLTX); message items, the HUD column and the PDA log restyled with DXML; sender left, time
right, panel and accent bar through `on_news_received`; MCM options.

</details>

[Details](../../mods/pda_chat/README.md)
