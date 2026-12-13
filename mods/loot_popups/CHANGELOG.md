# Changelog

## 1.3.0 – 2026-12-13

- New **PDA chat** mode (MCM: *Show loot as*). Each loot becomes one PDA chat message made
  like the game's own *Item received:* message (same caption, icon and call), so it has the
  look of every other PDA message and stays in the PDA log. Loose items share one line,
  disassembled and field-stripped items get a line each with their parts, long lists end with
  *+ N more*.
- In PDA chat mode a message waits while the loot window, inventory, trade or a dialog is open
  and goes out when it closes, so a body emptied in the loot window is one message.
- In PDA chat mode quest rewards, handed-in items and money keep the game's own PDA message.
- New options: time on screen for the PDA message (5 s) and the PDA message sound (off).
- Tests for the PDA text, the waiting and the MCM menu.

## 1.2.1 – 2026-12-11 – the popup

The popup, as it was before the addon joined the suite (1.0 to 1.2.1): item lines with icons,
one by one with fade and slide, disassembly and field strip groups, skinned pelts with their
quality, quest items and money in the popup, MCM options. Font names from 1.0 (small, normal,
large) are converted on load.
