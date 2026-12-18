# Lightweight Loot Popups – see what you looted

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 1.4.0.*

Whatever you take from a body, a stash or a mutant shows up briefly with its icon and count:
picked up with the use key, taken in the loot window, grabbed by Autolooter, skinned from a
mutant. Items that Autolooter disassembles or field strips show as the item with the parts you
got under it. Quest rewards, handed-in items and money can show there too.

## Two ways to show it

**Popup** (default): short lines on the screen, one item per line, with the item's icon. They
pop in one by one and fade out after a moment. Position, font, colour, icons and animation can
be set in MCM.

**PDA chat** (new in 1.3.0): one message in the PDA chat for each loot, made exactly like the
game's own *Item received:* messages – the same caption, the same icon, the same call – so it
looks like every other PDA message (and gets the Modern PDA Chat look when that addon is
installed). It stays in the PDA's message log.

```
Item received:
Bandage x3, Medkit, 5.45x39 PS x60
Walkie-talkie - disassembled: Resistors, Transistors x2
```

- Loose items share one line, in the order you took them; the same item is counted once.
- Every disassembled or field-stripped item gets its own line with its parts.
- Long lists end with *+ N more* (at most 12 names per line).
- What you take in a loot window is sent as **one message when the window closes**, never
  hidden under the window. The same goes for the inventory, trade and dialogs.
- Quest rewards, handed-in items and money keep the game's own PDA message in this mode.

## Rarity colours

New in 1.4.0: looted items are coloured by rarity – green (uncommon), blue (rare), purple
(epic) and orange (legendary). Common items keep the popup's own colour. Rarity is the item's
price compared with the other items of the same kind (ammo against ammo, medkits against
medkits), so it works for every item, including those from other addons. It is the same in the
popup and in the PDA chat message; there it uses the game's text colour codes, around the whole
entry (*Bandage x3*). Money and handed-in quest items are never coloured. You can switch it off,
or start the colours higher up, in MCM.

## MCM options

| Option | Default |
|---|---|
| Show loot popups | on |
| Show loot as | Popup (Popup, PDA chat) |
| PDA chat: time on screen | 5 s (2–15) |
| PDA chat: message sound | off (the game's item messages are silent) |
| Position X / Y, alignment, grow direction | 50 % / 75 %, center, upwards |
| Font, text shadow, colour | Graffiti 22, on, beige |
| Item icons, icon size | on, 100 % |
| One line at a time, delay, entry animation, animation time | on, 120 ms, slide, 150 ms |
| Display time, max lines on screen | 2 s, 8 |
| Rarity colours, colour from | on, uncommon |
| Disassembly and field strip as groups | on |
| Quest items and money in popup | on |
| Log game HUD messages (diagnostic) | off |

Position, look, icons, animation, display time and max lines are for the popup. Changing an
option shows a preview (in PDA chat mode the preview message arrives when MCM is closed).

## Requirements

- G.A.M.M.A., or Anomaly 1.5.3.
- **MCM** for options (works with defaults without it).
- Optional: **Autolooter** (its loot key counts as looting), weapon field strip from G.A.M.M.A.

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It
replaces no file of the game or of other addons: it wraps a few of the game's functions (the
game's own quest item message is left out only while the popup shows it instead). Works on an
existing save.

## Uninstall

Remove the addon. Nothing is stored in your save.
