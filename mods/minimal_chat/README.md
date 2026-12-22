# Minimal Chat – messages, health and reputation as quiet grey text

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.3.1.*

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
Invictus Practice. No picture, no panel, no other colours. The newest message is at the bottom.

How long a message stays, its sound and its fade are the game's own. So is the message log in the
PDA: there you still find every message with its picture.

## The health line

G.A.M.M.A.'s health panel stands where the chat is, so it is replaced by one line of bars under the
chat:

```
====================      ====  ===-  ====  ====  =---  ====   (icons)
------------                    Torso             L leg
```

- To the left your health, with your stamina as a thin line under it.
- To the right a small bar for each part of the body, when at least one of them is hurt. Always in
  this order: head, torso, left arm, right arm, left leg, right leg. A part shows its name when it is
  hurt. L and R are your own left and right.
- Grey above 70 %, amber above 30 %, red below.
- The green part of a bar is health from medicine that wears off again. Hover a medicine in the
  inventory to see what it would heal, as in G.A.M.M.A.'s panel.
- Psi damage is shown after them when there is any.
- The game's own status icons (radiation, hunger, bleeding, medicines at work) stand after the line.
  G.A.M.M.A. has them beside its panel, which is on top of the bars. The radiation icon tells how
  bad it is with its colour, and the dose is over it when you carry a charged Geiger counter.
- **Hidden when you are fully healed:** every part full with nothing that wears off, health full, no
  radiation or psi damage. Only the stamina line shows then, while you use stamina.
- The ammo counter and the fire mode, which stood in the same corner, are hidden too.

It needs G.A.M.M.A.'s health panel (Medications Balance). Without it, or with that panel set to text
(its MCM option), the addon leaves everything there as it is.

## The reputation bars

When your reputation or the goodwill of a faction changes, a bar shows it at the bottom of the chat:

```
Reputation +25                      Great
=========##------------------------------
Duty +50                         Moderate
===========================####----------
```

- The bar goes from the start of the step you are on to the next one, whose name is to the right.
  Grey is what you had, green what you won, red what you lost.
- It stays for five seconds. The chat moves up for it and down again.
- More of the same within that time is added up, so a firefight gives one bar and not ten.
- At most four at a time; the others come after them.
- What you win in a talk or a menu is shown when you close it.
- The names and the steps are the game's. Goodwill has those of the PDA's relations page (500, 1000,
  1500 and 2000), and under 0 the bar shows the way back to neutral.

These bars work without G.A.M.M.A.'s health panel too.

## Requirements

- G.A.M.M.A., or Anomaly 1.5.3 with modded exes (xray-monolith). On an exe that does not tell
  scripts about new messages (`on_news_received`), the addon does nothing.
- MCM for the options. Without it the defaults are used.

## Install

Install with Mod Organizer 2. The load order does not matter: no game file is replaced. Works on an
existing save.

**Remove Modern PDA Chat first**, if you have it. Both change the same messages.

## MCM options

Changes to the messages show on the next message, changes to the bars at once.

| Option | Default |
|---|---|
| Minimal chat | on |
| Show the time | on |
| Text size | medium (small, medium, large) |
| Width | 270 (200–450; the screen is 1024 wide) |
| Move sideways | 0 (moves the health line too) |
| Move up (-) or down (+) | 0 (moves the health line too; with it on, 15 is the lowest) |
| Keep colours in the text | off (on: for example the rarity colours of Lightweight Loot Popups) |
| Health line under the chat | on (off: G.A.M.M.A.'s panel and ammo counter are back) |
| Hide what is healed | on (off: the line and all parts are always there) |
| Reputation bars in the chat | on |

## Good to know

- With small text the clock has the same size as the sender, only darker: the game has no smaller
  font of this kind.
- A very long sender name is cut with `..` so the clock has room.
- There is no panel behind the text, so it is harder to read on snow or a bright sky.
- While the health line is on it hides G.A.M.M.A.'s health panel, radiation bar and psi bar, the ammo
  counter with its frame, and the fire mode, and it moves the row of status icons. No game file is
  changed: switch the line off in MCM or remove the addon, and all of it is as before.
- While a reputation bar is there, the window with the game's messages is moved up. It is put back
  when the bar goes. On an exe that gives scripts no access to that window
  (`ActorMenu.get_messages_menu`) there are no reputation bars.
- A fight with stalkers changes your reputation and the goodwill of their faction all the time, so
  expect to see the bars then.
- The key that changes G.A.M.M.A.'s panel (H) does nothing you can see while the line is on.
- After a load it takes three seconds before psi damage can show.
- With colours in the text on, a coloured name at the end of a line can break in the middle of a
  word. That is how the game wraps coloured text.
- Dialogs, hints and subtitles are not changed.
- Errors are logged with `!BMC`. The message is shown anyway, and G.A.M.M.A.'s panel comes back.

## Uninstall

Remove the addon. Nothing is stored in your save.

## For modders

`bmc_chat.script` restyles each message in `on_news_received` and moves the game's own list
(`CUIGameLog`). `bmc_health.script` reads the health from `zzz_player_injuries` and hides that
script's statics; `ui_bmc_health.script` draws the line. `bmc_rep.script` reads reputation and
goodwill and knows their steps; `ui_bmc_rep.script` compares them ten times a second and draws the
bars. Tests: `luajit tests/minimal_chat/run_tests.lua`.
