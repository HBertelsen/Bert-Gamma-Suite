# Invictus Practice – design

## Intent

The owner practises Invictus (one death ends the run) on a normal save, so a death does not
mean starting over. The addon keeps score: how many times the run would have ended (deaths)
and how much they leaned on reloading (quickloads). The numbers show in the inventory.

Goals: two honest counters per playthrough, visible in the inventory, as light as possible.
Non-goals: a HUD counter, a message on load, settings, stats beyond the two numbers.
Anti-goals: counters that go back when an older save loads; a level change counted as a
quickload; anything that runs every frame; anything that breaks G.A.M.M.A.'s inventory.

## What counts

- **Deaths:** every time the actor really dies in this playthrough. Counted at death.
- **Quickloads:** every load of a save from this playthrough that does not follow a death:
  F9, from the menu, after restarting the game. A load right after a death is not a
  quickload (it is the death's reload). A level change is not a load. A new game is not.
- A new game starts a new playthrough at 0. Installed mid-run: counting starts at 0 there;
  loading a save made before the install starts another count at 0 (documented limit).

## Approaches (for showing the numbers in the inventory)

1. **A text block in the inventory's own player panel** (picked). Two lines,
   `Deaths 3` / `Quickloads 14`, added as children of the panel, the way G.A.M.M.A. adds the
   traders' supply level to the trader panel. Looks native, moves and hides with the panel.
2. An own window drawn on top while the inventory is open: independent of the layout, but
   floats loose and can cover things.
3. Replacing the inventory's layout XML: conflicts with G.A.M.M.A. UI. Rejected.

The owner said "build it" on approach 1 after seeing a sketch of the panel.

## How it works

- **Counters live on disk, not in the save**, or loading an older save would roll them back:
  `$app_data_root$/invictus_practice_<run id>.txt`, plain `key=value` lines under a header
  line. Written with `io.open` only, previous version kept as `.bak` (CLAUDE.md rules).
- **Run id** in the save (`save_state` / `load_state` m_data): made at the first update of a
  save that has none (new game or first load after install).
- **Death:** `actor_on_before_death`, registered with `RegisterScriptCallbackPost` (runs
  after every other mod's callback, modded exes) where it exists, else
  `RegisterScriptCallback`. Counts only when `flags.ret_value` is still true (no other mod
  cancelled the death). Writes `deaths+1` and `died=1` at once.
- **Load:** at `actor_on_first_update` with loaded m_data: a level change (token below) does
  nothing; else after a death (`died=1`) clear `died`; else `quickloads+1`.
- **Level change:** in `save_state` while `level_changing()` is true, a one-shot token goes in
  m_data and in the run's file. The first load that finds the same token in both is the
  level change and takes the token from the file, so loading that autosave again later
  counts.
- **Inventory:** on `GUI_on_show("UIInventory")` the addon adds (once per inventory window)
  label and number texts to `ui_inventory.GUI.player_dialog` from its own UI XML, placed
  under the lowest of the name, faction and rank texts and aligned with the name, then sets
  the numbers. Same grey as the faction text (`letterica16`, `ui_3`). Shown in every mode of
  the window (inventory, loot, trade) since the panel is the same. Never detaches or
  destroys anything; the panel is a script window that owns the children.
- Every callback and file access runs in `pcall`, logs `!BIP ...` and carries on.
- Text: English labels in a string table (`st_bip_invictus_practice.xml`).
- Code runs only at death, load, save and when the inventory opens. No per-frame code.

## Limits (README)

- Laid out for G.A.M.M.A.'s inventory; on plain Anomaly the lines may sit close to the money.
- A mod that cancels death and registers in the same late tier after this addon can make a
  cancelled death count.
- Saves from before the install start their own count at 0.

## Left to the builder

File and function names (prefix `bip_`), exact text offsets, the mock-up for the mod page.
