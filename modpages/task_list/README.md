![Task List](img/banner.png)

# Task List

Your PDA tasks, right above the minimap.

**[Download 0.1.1](https://github.com/HBertelsen/Bert-Gamma-Suite/releases/download/task_list-v0.1.1/Bert_Task_List_0.1.1.zip)** (zip for Mod Organizer 2)

- **Minimal.** One line per task, no box.
- **Active first.** The task you follow, bright on top.
- **Fits the map.** Follows Wide Minimap's size and place.

Needs Anomaly 1.5.3 with modded exes (G.A.M.M.A. has them). Wide Minimap and MCM optional. Install with Mod Organizer 2.

![The task list above the wide minimap, bottom right](img/mock_task_list.png)

<details>
<summary>Version history (0.1.1 – 2026-12-13 – safety)</summary>

**0.1.1 – 2026-12-13 – safety** (current)

- The list is taken off the HUD before a save loads. Without that, a quickload on the same
  level could crash the game.
- An error while the list is built or read is logged (`!BTL`) and never stops the game.
- A task the game has just marked completed or failed no longer shows for a moment.

**0.1.0 – 2026-12-13**

First build: your PDA tasks as a small list right above the minimap, the active task first.
Follows Wide Minimap's size and place. Number of lines, only the active task, text size and
opacity in MCM.

</details>

[Details](../../mods/task_list/README.md)
