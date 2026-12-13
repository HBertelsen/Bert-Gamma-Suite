# Persistent Favorites Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Keep SortingPlus's inventory favorites and junk marks in one shared list outside the saves, so every run has them.

**Architecture:** A pure store script reads and writes the list file; a glue script wraps SortingPlus's `set_favorite`/`set_junk` to record every change and, on the first update after a load or a new game, sets SortingPlus's lists to the shared list (seeding the file from the save the first time).

**Tech Stack:** Anomaly 1.5.3 Lua scripts, MCM; tests in LuaJIT with `tests/lib` and a fake SortingPlus.

**Spec:** `docs/superpowers/specs/2026-12-13-persistent-favorites-design.md`

## Global Constraints
- Addon folder `mods/persistent_favorites`, prefix `bpf_`, MCM id `persistent_favorites`, version 0.1.0.
- File `bpf_favorites.txt` in `$app_data_root$`; lines `fav <section>` / `junk <section>`; written to `.tmp` then renamed; `.bak` of the last good file.
- MCM: `favorites` (on), `junk` (on), `clear` (tick-then-apply button, as GAMMA 60%).
- Favorites and junk exclude each other.
- Without SortingPlus: no error, one log line `!BPF SortingPlus not found`.

## Review Focus
- A section in the file that no longer exists in the game (removed mod): kept in the file, harmless (test in Task 2).
- Loading an older save that has favorites the shared list does not: they are removed in that run (test in Task 2).
- The file is missing but the `.bak` exists: the `.bak` is used (test in Task 1).
- Junk turned off: junk marks are neither saved nor changed on load (test in Task 2).
- Toggling the same item twice quickly: the file ends in the right state (test in Task 2).

---

### Task 1: Store

**Files:**
- Create: `mods/persistent_favorites/gamedata/scripts/bpf_store.script`
- Test: `tests/persistent_favorites/test_store.lua`, `tests/persistent_favorites/run_tests.lua`

**Interfaces:**
- Produces: `bpf_store.parse(text) -> {fav = {[sec]=true}, junk = {[sec]=true}}`, `bpf_store.serialize(lists) -> text` (sorted, one item per line), `bpf_store.read(path) -> lists or nil` (falls back to `path .. ".bak"`), `bpf_store.write(path, lists) -> bool`.

- [ ] **Step 1: Failing tests:** `round_trip`, `ignores_bad_lines` (blank, comments, unknown kinds), `exclusive_on_parse` (a section in both lists ends as `fav`), `missing_file_is_nil`, `bak_used_when_main_missing`, `write_keeps_bak` (old file becomes `.bak`).
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement. **Step 4:** Run → PASS. **Step 5:** Commit.

### Task 2: Glue and MCM

**Files:**
- Create: `mods/persistent_favorites/gamedata/scripts/bpf_favorites.script`, `bpf_mcm.script`, `gamedata/configs/text/eng/ui_st_bpf.xml`
- Test: `tests/persistent_favorites/test_glue.lua`, `test_mcm.lua`, fake `tests/persistent_favorites/fake/zzz_rax_sortingplus_mcm.script` (same public functions and `save_state`/`load_state` as SortingPlus, private tables)

**Interfaces:**
- Consumes: `bpf_store.*`; SortingPlus `zzz_rax_sortingplus_mcm.is_favorite/set_favorite/is_junk/set_junk`; `alife_storage_manager.get_state().rax_favorite_itms/rax_junk_itms`.
- Produces: `bpf_favorites.path()`, `bpf_favorites.apply()` (run on `actor_on_first_update`), `bpf_favorites.clear()`; `bpf_mcm.opts() -> {favorites, junk}`.

- [ ] **Step 1: Failing tests:** `first_load_seeds_the_file`, `marking_writes_at_once` (fav and junk, through the wrapper, also when SortingPlus calls its own module function), `new_game_gets_the_shared_list`, `old_save_is_brought_in_line` (extra removed, missing added), `junk_off_leaves_junk_alone`, `favorites_off_leaves_favorites_alone`, `clear_empties_the_file`, `double_toggle_ends_right`, `unknown_section_kept`, `no_sortingplus_logs_once`; MCM defaults and strings.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement. **Step 4:** Run → PASS. **Step 5:** Commit.

### Task 3: Release files, mod page, tooling
As in the Wide Minimap plan: README (Version 0.1.0), CHANGELOG, `check_all.sh`, `package_all.sh` (`persistent_favorites:Persistent_Favorites`), MODS entry and images (`mock_favorites.png`: an inventory grid with favorite stars carried into a new run), root README row; `tools/check_all.sh` → ok; commit and push.
