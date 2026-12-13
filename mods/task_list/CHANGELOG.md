# Changelog

## 0.1.1 – 2026-12-13 – safety

- The list is taken off the HUD before a save loads. Without that, a quickload on the same
  level could crash the game.
- An error while the list is built or read is logged (`!BTL`) and never stops the game.
- A task the game has just marked completed or failed no longer shows for a moment.

## 0.1.0 – 2026-12-13

First build: your PDA tasks as a small list right above the minimap, the active task first.
Follows Wide Minimap's size and place. Number of lines, only the active task, text size and
opacity in MCM.
