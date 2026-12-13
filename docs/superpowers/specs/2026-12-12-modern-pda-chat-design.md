# Modern PDA Chat - design

## Goal

Everything that pops up in the PDA message feed (news, stalker chatter, task updates,
messages from other addons) gets a modern font, takes less room, and looks cleaner. The PDA's
own log of past messages gets the same look.

## How the game draws it (xray-monolith, verified in source)

- `CUIMessagesWindow::AddIconedPdaMessage` builds one `CUIPdaMsgListItem` per message from
  `ui\maingame_pda_msg(_16).xml` (`icon_static`, `time_static`, `caption_static`,
  `msg_static`), puts the caption right after the time, sizes the item to
  `max(icon, msg) + 3`, then calls `_G.CUIMessagesWindow__AddIconedPdaMessage`, which modded
  exes route to the script callback `on_news_received(item, time, caption, msg, icon, list,
  tags)`. The list is `sp_log_list` of `ui\messages_window.xml`.
- The PDA log uses `logs_item` of `ui\pda_logs(_16).xml` (`image`, `date_static`,
  `caption_static`, `text_static`).
- XML fonts are a fixed set of 11 names (`UIXmlInit::InitFont`); an unknown name asserts.
  Each is a section in `fonts.ltx` with one atlas per screen height (`texture`,
  `texture800`, `texture1600`, `texture2160`, and in monolith any `texture_h<height>`). An
  atlas is a texture plus an `.ini` with `[symbol_coords] height` and `x1, y1, x2` for all 256
  characters; a character advances by exactly its cell width.

## Design

- **Font.** Roboto Condensed (SIL OFL), weight 500, rendered into A8R8G8B8 atlases (white, letters in alpha; A8 drew black text with G.A.M.M.A.'s Tactical Fonts, fixed in 0.1.2) for screen
  heights 720 to 2160 (em = 1.39 % of the screen height, so the same size on every screen).
  Windows-1251, like the game's own fonts (Latin, Cyrillic, typographic quotes and dashes).
  It takes the `arial_14` slot through DLTX (`configs/mod_system_bpc_font.ltx`,
  `![ui_font_arial_14]`), so `fonts.ltx` is not replaced. The few other places that use
  Arial 14 (item counts, hints, some option labels) get the same font at the same height.
- **Layout (DXML).** Smaller icon (aspect kept), caption and text in the new font, tighter
  lines, a narrower column (compact, normal, wide), a little more space between messages.
  Both the 4:3 and the `_16` files; positions in widescreen files are scaled by 0.75 like the
  game's own.
- **Per message (`on_news_received`).** Sender on the left in an accent colour, time on the
  right in a muted colour, text below in a soft white. A dark, semi-transparent panel and a
  thin accent bar behind each message, drawn under the text and fading with it. The item
  height is set again to include the padding.
- **PDA log.** Same font and colours, smaller icon.
- **MCM.** Master switch, modern font, panel, accent colour (amber, teal, white, green),
  width, icon size (normal, small, off), show time, PDA log. All apply to the next message;
  the column width applies after a level change.
- Without modded exes' callback (older exes) the XML part still works.

## Out of scope

- Kerning, bold or italic text (one font slot).
- The HUD hint messages (`ui_custom_msgs.xml`), the dialog window and the PDA's other tabs.

## Tests

- Style geometry for 4:3 and widescreen and every option.
- DXML patches against fixture XMLs with the real `dxml_core` of modded exes.
- The news hook with UI stubs: layout, panel order, colours, height, every option.
- Atlas checker: DDS header, 256 ini entries inside the texture, printable glyphs non-empty.
