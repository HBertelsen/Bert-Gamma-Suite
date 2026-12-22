# Minimal Chat – the game's messages as quiet grey text

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.0.*

Every message the game shows on the left side (stalker chatter, tasks, items received, messages
from other addons) becomes small grey text in the lower left corner:

```
Wolf, Rookie Village  14:31
Bandits by the old mill. Stay off the road if you are heading
north, they have a sniper on the roof.

Item received  14:31
Medkit x2
```

The sender, a small clock, and the text under them, in the same font and grey as the run timer in
Invictus Practice. No picture, no panel, no other colours. The newest message is at the bottom,
just above G.A.M.M.A.'s ammo counter.

How long a message stays, its sound and its fade are the game's own. So is the message log in the
PDA: there you still find every message with its picture.

## Requirements

- G.A.M.M.A., or Anomaly 1.5.3 with modded exes (xray-monolith). On an exe that does not tell
  scripts about new messages (`on_news_received`), the addon does nothing.
- MCM for the options. Without it the defaults are used.

## Install

Install with Mod Organizer 2. The load order does not matter: no game file is replaced. Works on an
existing save.

**Remove Modern PDA Chat first**, if you have it. Both change the same messages.

## MCM options

Changes show on the next message.

| Option | Default |
|---|---|
| Minimal chat | on |
| Show the time | on |
| Text size | medium (small, medium, large) |
| Width | 270 (200–450; the screen is 1024 wide) |
| Move sideways | 0 |
| Move up (-) or down (+) | 0 |
| Keep colours in the text | off (on: for example the rarity colours of Lightweight Loot Popups) |

## Good to know

- With small text the clock has the same size as the sender, only darker: the game has no smaller
  font of this kind.
- A very long sender name is cut with `..` so the clock has room.
- There is no panel behind the text, so it is harder to read on snow or a bright sky.
- G.A.M.M.A. has a thin psi bar a little higher up on the left. Many messages at once can cross it;
  move the chat in MCM if that bothers you.
- With colours in the text on, a coloured name at the end of a line can break in the middle of a
  word. That is how the game wraps coloured text.
- Dialogs, hints and subtitles are not changed.
- Errors are logged with `!BMC` and the message is shown anyway.

## Uninstall

Remove the addon. Nothing is stored in your save.

## For modders

`bmc_chat.script` restyles each message in `on_news_received` and moves the game's own list
(`CUIGameLog`). Tests: `luajit tests/minimal_chat/run_tests.lua`.
