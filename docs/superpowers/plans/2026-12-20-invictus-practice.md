# Invictus Practice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A new addon that counts deaths and quickloads per playthrough and shows both in the
inventory's player panel.

**Architecture:** One game script, `bip_invictus_practice.script`: a tiny on-disk store (one
`key=value` file per run in `$app_data_root$`), the counting rules driven by the game's
callbacks, and two text rows added to `ui_inventory.GUI.player_dialog` when the inventory
shows. One UI XML for the rows' look, one string table for the labels.

**Tech Stack:** Anomaly 1.5.3 / modded-exes Lua (LuaJIT), tests with LuaJIT and the mock
engine in `tests/lib/`, page tooling in `tools/modpages/` (Python, Node + Playwright).

**Spec:** `docs/superpowers/specs/2026-12-20-invictus-practice-design.md`

## Global Constraints

- Prefix `bip_` for files and globals; log lines start with `!BIP `.
- Only functions the game's Lua has: no `os.remove`, `os.rename`, `os.execute`, `os.exit`,
  `io.popen` (`tools/check_engine_lua.py`). Files with `io.open` only; previous version kept by
  reading the old file and writing `<file>.bak`; no `.tmp` files; an empty file reads as missing.
- Every callback and every file read/write runs in `pcall`, logs `!BIP ...` and carries on.
- No per-frame code (no `actor_on_update`).
- Scripts and XML ASCII; XML `windows-1251` encoded.
- Version `0.1.0`, download name `Bert_Invictus_Practice`, mod folder `mods/invictus_practice`.
- Counter file: `$app_data_root$` + `invictus_practice_<run id>.txt`, first line
  `invictus_practice 1`, then `deaths=N`, `quickloads=N`, `died=0|1`, `transit=<token>` (only
  when set).
- Labels exactly `Deaths` and `Quickloads`.

## Review Focus

1. The game is restarted between death and load (fresh Lua state): the load is still a death
   reload, not a quickload — all state comes from the save and the file (Task 1 test
   `test_restart_after_death`).
2. A missing, empty or garbled counter file: counts start at 0, nothing throws (Task 1
   `test_bad_file`).
3. The file cannot be written (`io.open` gives nil): logged once per write, the counts in
   memory still go up and show (Task 1 `test_write_fails`).
4. Another inventory mod renames or drops `player_dialog` / `player_name`, or the inventory
   opens before the first update: no error, no rows (Task 2 `test_missing_fields`).
5. The inventory opens many times: rows are made once per inventory window, never stacked
   (Task 2 `test_rows_made_once`).

---

### Task 1: Counting and the counter file

**Files:**
- Create: `mods/invictus_practice/gamedata/scripts/bip_invictus_practice.script`
- Create: `tests/invictus_practice/run_tests.lua`, `tests/invictus_practice/bip_engine.lua`,
  `tests/invictus_practice/test_count.lua`

**Interfaces:**
- Produces (module `bip_invictus_practice`):
  - `set_base_path(p)` (tests), `base_path() -> string`
  - `run_file(id) -> string`
  - `read_run(id) -> { deaths = n, quickloads = n, died = bool, transit = string|nil }`
  - `write_run(id, t) -> bool`
  - `counts() -> deaths, quickloads` (0, 0 before the first update)
  - callbacks: `on_before_death(who_id, flags)`, `save_state(m_data)`, `load_state(m_data)`,
    `on_first_update()`, `on_game_start()`
  - m_data keys: `bip_run`, `bip_transit`
- `bip_engine.lua` (test helper) produces: `E.install(opts)` (globals: `RegisterScriptCallback`,
  `RegisterScriptCallbackPost` unless `opts.no_post`, `SendScriptCallback`, `level_changing`,
  `getFS`, `db.actor`, `printf`), `E.fire(name, ...)`, `E.new_session()` (unloads and reloads
  the script: a fresh Lua state, as after a restart or a load), `E.save()` -> m_data,
  `E.load(m_data)` (new session, `load_state`, `actor_on_first_update`), `E.die(cancel)`,
  `E.dir` (fresh temp dir used as base path).

- [ ] **Step 1: Write the failing tests** in `test_count.lua` (each test gets a fresh dir):
  - `test_new_game_starts_at_zero`: new session, first update without load → `counts()` 0, 0;
    `m_data.bip_run` set by the next save.
  - `test_death_counts_and_is_written`: die → `counts()` 1, 0; `read_run(id)` has
    `deaths=1, died=true`; the file starts with `invictus_practice 1`.
  - `test_cancelled_death`: another `actor_on_before_death` callback sets `ret_value=false`
    before ours (ours is registered Post) → still 0 deaths.
  - `test_no_post_tier_falls_back`: `opts.no_post` → registered with `RegisterScriptCallback`,
    a real death still counts.
  - `test_quickload_counts`: save, load that save twice → 0 deaths, 2 quickloads.
  - `test_load_after_death_is_not_quickload`: save, die, load → 1 death, 0 quickloads, `died`
    false; loading again → 1 quickload.
  - `test_restart_after_death`: save, die, `new_session()` twice (game restarted), load →
    1 death, 0 quickloads.
  - `test_level_change_not_counted`: with `level_changing()` true the save carries
    `bip_transit` and the file the same token; loading it → 0 quickloads, token gone from the
    file; loading the same m_data again → 1 quickload.
  - `test_counters_survive_older_save`: save A, quickload twice, die, load A → 1 death,
    2 quickloads (counts never go back).
  - `test_runs_are_separate`: two new games → two ids, two files, counts apart.
  - `test_bad_file`: file empty / `garbage` / missing → zeros, no error.
  - `test_write_fails`: base path a missing dir → die → `counts()` 1, a `!BIP` line logged.
  - `test_bak_kept`: two writes → `<file>.bak` holds the first content.

- [ ] **Step 2: Run** `luajit tests/invictus_practice/run_tests.lua` → FAIL (script missing).

- [ ] **Step 3: Implement the script.** Rules (from the spec):
  - first update with loaded `bip_run`: transit token matches the file → level change, clear
    token; else `died` → clear it; else `quickloads+1`. Any stale `transit` is cleared. Write.
  - first update without loaded data → new id `string.format("%d_%04d", os.time(), math.random(0, 9999))`, zeros.
  - `on_before_death`: if `flags.ret_value ~= false` → `deaths+1`, `died=true`, write.
  - `save_state`: `m_data.bip_run = id`; if `level_changing()` (in `pcall`) → new token, into
    the file and `m_data.bip_transit`.
  - `on_game_start`: `RegisterScriptCallbackPost` if it is a function, else
    `RegisterScriptCallback`, for `actor_on_before_death`; plain for `save_state`,
    `load_state`, `actor_on_first_update`, `GUI_on_show`. Each handler wrapped by a
    `guard(name, fn)` that `pcall`s and logs `!BIP <name>: <err>`.

- [ ] **Step 4: Run the tests** → all PASS; `python3 tools/check_engine_lua.py invictus_practice` passes.

- [ ] **Step 5: Commit** script and tests.

### Task 2: The numbers in the inventory

**Files:**
- Modify: `mods/invictus_practice/gamedata/scripts/bip_invictus_practice.script`
- Create: `mods/invictus_practice/gamedata/configs/ui/ui_bip_invictus_practice.xml`
  (nodes `label`, `value`; `letterica16`, colour `ui_3`; label 72 wide left-aligned, value
  36 wide right-aligned, height 14),
  `mods/invictus_practice/gamedata/configs/text/eng/st_bip_invictus_practice.xml`
  (`st_bip_deaths` = `Deaths`, `st_bip_quickloads` = `Quickloads`)
- Create: `tests/invictus_practice/test_inventory.lua`

**Interfaces:**
- Consumes: `counts()` from Task 1.
- Produces: `on_gui_show(name)` (handler for `GUI_on_show`), `rows_for(gui) -> rows|nil`
  (tests), `ROW_H = 14`, `GAP = 2`.

- [ ] **Step 1: Write the failing tests** (`ui_inventory.GUI` mocked with windows that record
  `SetWndPos`, `GetWndPos`, `GetHeight`, `IsShown`, `SetText`):
  - `test_rows_show_counts`: GAMMA layout (name y 28 h 16, community y 46 h 14, rank y 55 h 14,
    x 17) after 3 deaths, 14 quickloads → label rows `Deaths` / `Quickloads` at (17, 71) and
    (17, 85); values `3` and `14` right of the labels (x = 17 + label width).
  - `test_vanilla_layout`: no `player_rank` → rows at y 62 and 76.
  - `test_hidden_rank_ignored`: rank not shown → placed under the community.
  - `test_rows_made_once`: show five times → one set of rows; numbers updated each time.
  - `test_new_window_gets_rows`: a new `ui_inventory.GUI` object → rows made for it.
  - `test_other_windows_ignored`: `GUI_on_show("UIPda")` → nothing made.
  - `test_missing_fields`: no `ui_inventory.GUI`, no `player_dialog`, no `player_name` → no
    error, no rows.
  - `test_xml_nodes_exist`: every node the script asks for exists in the UI XML
    (`ui_mock.missing_nodes`); the labels come from the string table.

- [ ] **Step 2: Run** → FAIL.

- [ ] **Step 3: Implement `on_gui_show(name)`**: only for `"UIInventory"`; rows cached in a
  weak-keyed table per GUI object; placed at x of `player_name`, y = 2 + the lowest bottom
  (`pos.y + GetHeight()`) of `player_name`, `player_community`, `player_rank` that exist and
  are shown; row 2 at +14; values at label x + label width. Nothing is detached, destroyed or
  kept beyond the window's life.

- [ ] **Step 4: Run all tests** → PASS.

- [ ] **Step 5: Commit.**

### Task 3: README, changelog, mod page, tooling

**Files:**
- Create: `mods/invictus_practice/README.md` (title line, `Version 0.1.0`, what counts, where
  it shows, the counter files and how to reset them (delete or empty the file), limits from
  the spec), `mods/invictus_practice/CHANGELOG.md` (`## 0.1.0 – 2026-12-20 – first release`)
- Create: `tools/modpages/bip_sample.lua` (runs the addon in `bip_engine` through 3 deaths and
  14 quickloads, prints JSON of the rows' texts and positions) and `tools/modpages/bip_sample.json`
- Modify: `tools/modpages/build_pages.py` (`MODS["invictus_practice"]`: title `Invictus
  Practice`, short `Count your deaths and quickloads, shown in the inventory.`, three points,
  needs `G.A.M.M.A. or Anomaly 1.5.3.`, image `mock_inventory.png`),
  `tools/modpages/render.js` (`JOBS.invictus_practice`: `banner.png`, `mock_inventory.png`
  drawn from `bip_sample.json`), `tools/check_all.sh` (`MODS`), `tools/package_all.sh`
  (`invictus_practice:Bert_Invictus_Practice`), root `README.md` (row with mod page link),
  `tools/modpages/README.md` (the sample step)

- [ ] **Step 1:** Write README and changelog.
- [ ] **Step 2:** Sample, render images (`node tools/modpages/render.js`), add page content,
  `python3 tools/modpages/build_pages.py`.
- [ ] **Step 3:** Run `tools/check_all.sh` → every section `ok`, both addons' tests pass;
  `tools/package_all.sh` builds `dist/Bert_Invictus_Practice_0.1.0.zip`.
- [ ] **Step 4:** Commit and push to `claude/dreamy-carson-9nr5h9`.
