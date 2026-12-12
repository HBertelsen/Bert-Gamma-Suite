# GAMMA 60% – G.A.M.M.A. on a 60% keyboard

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.0.*

A 60% keyboard has no F-row, no numpad, no arrows and no Home/End/Insert/Delete. G.A.M.M.A.
puts several bindings there. This addon moves them to keys you have, and puts the **Quick
Action Wheel on the middle mouse button**, which the MCM key picker cannot capture.

## What moves

| Action | G.A.M.M.A. | GAMMA 60% |
|---|---|---|
| Quick Action Wheel | B | **Middle mouse** |
| Quick melee | Middle mouse | **Z** |
| Companions: combat / movement / move to / take cover / loot | Numpad 1–5 | **, . / ; '** |
| HUD on/off | Numpad Enter | **\\** |
| Hideout Furniture: rotate left / right, move up / down | Arrows | **[ ] = -** |

Every new key can be changed in MCM before it is applied.

## The rules

- **Only what still needs it moves.** An action is moved only while it is still on
  G.A.M.M.A.'s default key. Anything you bound yourself (side mouse buttons, PDA, zoom...)
  is never touched.
- **Nothing is stolen.** If the new key is already used by another action, that move is
  skipped and you are told why.
- **No double action on the middle button.** If quick melee cannot move (its new key is
  taken) or something else uses the middle button, the wheel stays where it was.
- **Applied on every load** while *Keep the 60% layout* is on; a PDA message lists what
  moved. Nothing happens when nothing needs to move.
- **Restore G.A.M.M.A. layout** (MCM) puts every moved binding back and stops.

Not moved on purpose: quick use 1–4 (F1–F4), quick save / load, screenshot, pause, console
and debugger. They stay on your keyboard's Fn layer.

## How it works

Engine bindings are changed the same way the Options menu does it (`bind <action> <key>`,
then saved with `cfg_save`). The Quick Action Wheel and Hideout Furniture keys are MCM
settings and are written with `ui_mcm.set`, then those addons are told to reload their
settings. The middle mouse button works for the wheel because the game reports mouse
buttons as key presses to scripts, and the wheel's hold mode works because the game also
reports a held mouse button.

## Requirements and install

- G.A.M.M.A. (Anomaly 1.5.3 with modded exes) and MCM.
- Install with Mod Organizer 2 (the archive has `gamedata/` at the root). It overrides no
  file. Load a save; the PDA message tells you what moved.

## Uninstall

Tick *Restore G.A.M.M.A. layout* in MCM and press Apply first, then remove the addon.
(Removing it without restoring keeps your current bindings.)

## Known limits (0.1.0)

- Built and unit-tested outside the game against the engine's own rules (bind conflicts,
  mouse buttons as keys). **Not yet tested in a running game** – the PDA message and the
  Options > Controls screen show the result.
- If you play another game mode with a different Quick Action Wheel addon, only the
  G.A.M.M.A. one (`haru_quick_action_wheel_mcm`) is moved.
