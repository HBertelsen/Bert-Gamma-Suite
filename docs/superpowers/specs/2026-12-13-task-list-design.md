# Task List – design

Approved by the owner on 2026-12-13 ("Høres bra ut.") after this request: "Nå vil jeg også ha en
task-list. Som jeg kan ha på skjermen, som passer godt sammen med minimap modden vi har laget.
Task-listen skal stå rett over minimappen, og være meget minimalistisk."

## Why
The owner wants their tasks on screen while playing, without opening the PDA, sitting directly
above Wide Minimap so the two read as one unit. It must be very minimal.

## What the player sees
```
  Find the stash in Garbage            <- active task (the PDA's guide arrow), bright
  Kill the bandit leader               <- other tasks, dimmer
  Bring 3 mutant parts to Sidorovich
+----------------------------------+
|            minimap               |
+----------------------------------+
```
- The game's own tasks (the ones in the PDA), title only, one line each.
- The active task first and bright; the others below it, dimmer. A title too long for the
  width is cut with "...".
- No frame, no background: text with a faint shadow so it reads against a bright sky.
- As wide as the minimap, left edge on the map's left edge, bottom just above the map's top.
- New tasks appear, completed or failed ones go. Nothing is shown when there are no tasks.
- Hidden with the HUD: in menus, inventory, PDA, dialogs, scoped, or with the HUD off.

## Goals
- Reads its place from Wide Minimap (same maths, same settings), so it follows the map's size
  and left / centre / right position.
- Without Wide Minimap: the same place a default Wide Minimap would take (bottom right).
- MCM: on/off, number of lines (1-8, default 4), only the active task, text size (small /
  medium / large), opacity (20-100 %, default 80, like the map).

## Non-goals
- No task descriptions, objectives, distances, icons or timers.
- No list the player writes; no clicking or reordering on the HUD.
- No change to Wide Minimap or to the game's task files.

## Anti-goals
- Clutter: more than one line per task, a box, or anything that pulls the eye during play.
- Covering the minimap.

## Approaches
- **Picked: a script HUD window**, like Lightweight Loot Popups: a window added to the HUD that
  draws text lines (with a shadow line under each) and hides with `main_hud_shown()`. Full
  control of place, size, colour and cutting.
- Considered: adding text to the HUD's XML with DXML (the text cannot change without a script
  anyway), and the game's "custom statics" (one fixed place, no multi-line layout). Neither
  can follow the minimap.

## How it works (decided)
- Tasks: `task_manager.get_task_manager().task_info` (id -> task); the title is the PDA's own,
  `db.actor:get_task(id, true):get_title()`; active with `db.actor:is_active_task(t)`.
- Order: active first, then by the task's priority (higher first), then by title, so the list
  does not jump around.
- Place: if Wide Minimap is installed and on, `bwm_geom.layout(bwm_mcm.opts(), W, H, sizes)`
  gives the map's frame in pixels; the list's bottom is the frame's top minus a small gap, its
  left and width are the frame's. Taken when the game is loaded, like the map itself, so the
  two never disagree until the next load. Pixels are turned into the HUD's 1024 x 768 units.
- Refresh about once a second while playing; the lines are only rebuilt when the text
  changes.
- Prefix `btl_`; download name `Task_List`.

## Left to the builder
Gap and line spacing, the exact fonts behind small / medium / large, the bright and dim
colours, the fallback numbers without Wide Minimap, and the mod page mockup (from the addon's
real layout, like Wide Minimap's).
