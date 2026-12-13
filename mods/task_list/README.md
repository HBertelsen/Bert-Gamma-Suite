# Task List – your tasks above the minimap

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.0.*

A very small list of your PDA tasks on the HUD, right above the minimap: one title per line,
the active task first and bright, the others dimmer. No frame, no background.

- **Right above the map.** With Wide Minimap it sits on the map's left edge, as wide as the
  map, and follows its size and position (left, centre or right).
- **Always current.** New tasks show up, finished and failed ones go, within a second.
- **Out of the way.** Hidden in menus, the inventory, the PDA, dialogs and when you aim
  through a scope, like the rest of the HUD.

## Requirements

- G.A.M.M.A., or Anomaly 1.5.3 with **modded exes**.
- **Wide Minimap** (optional): the list sits on its map. Without it the list sits where a
  default Wide Minimap would be, above the bottom right corner.
- **MCM** for options (works with defaults without it).

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It
replaces no file and stores nothing in your save. Works on an existing save.

## MCM options

Changes show at once; the place above the minimap is taken when a save loads, like the
minimap itself.

| Option | Default |
|---|---|
| Task list | on |
| Most tasks shown | 4 (1–8) |
| Only the active task | off |
| Text size | medium (small, medium, large) |
| Opacity (%) | 80 (20–100), the other tasks at 55 % of it |

## How it works

`btl_task_list.script` draws a window with the HUD. About once a second it reads the tasks the
PDA shows (the game's task manager), puts the active one first, then the rest by priority and
name, cuts titles that are too long with "...", and only redraws when something changed.
`btl_core.script` works out the place from Wide Minimap's own maths (`bwm_geom.script`).

## Known limits

- Not yet tested in a running game.
- If you change the minimap's size or position in MCM, the list moves with it after you load a
  save (the minimap does the same).
- A long title is cut, not wrapped: the full title is in the PDA.

## Uninstall

Remove the addon. Nothing is stored in your save.
