# Invictus Practice Run Timer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A run timer on the HUD that rolls back with the save, and a PDA page with the real play
time, the replayed time, deaths and quickloads.

**Architecture:** `bip_invictus_practice.script` keeps owning the numbers and the counter file and
gains the two times. `ui_bip_timer.script` (HUD) and `ui_bip_stats.script` (PDA tab) only read
them. `bip_mcm.script` holds the options and their defaults. The HUD window is the one from
`origin/claude/gifted-tesla-fnw906:mods/zone_memory/gamedata/scripts/ui_bzm_timer.script`,
without the optional lines.

**Tech Stack:** Anomaly 1.5.3 / modded-exes Lua (LuaJIT), tests with LuaJIT and `tests/lib/`.

**Spec:** `docs/superpowers/specs/2026-12-22-invictus-practice-run-timer-design.md`

## Global Constraints

- Prefix `bip_` / `ui_bip_`; log lines start with `!BIP `; every callback in `pcall`.
- No `os.remove`, `os.rename`, `os.execute`, `os.exit`, `io.popen`; files with `io.open` only.
- Scripts and XML ASCII; XML `windows-1251` encoded.
- Save key `bip_time_ms`; file key `played_ms`; gap limit 5000 ms; refresh at most every 200 ms.
- Labels exactly `Run time`, `Real play time`, `Replayed`, `Deaths`, `Quickloads`; tab `Practice`.
- MCM path `invictus_practice/<key>`; version `0.2.0`.

## Review Focus

1. The counter file is deleted or lost while the save has hours on it: real play time is not
   less than run time, Replayed is never negative (Task 1 `test_lost_file_starts_at_the_run_time`).
2. The game is quit without saving: the time still counts as real (Task 1
   `test_time_since_the_save_is_real_but_not_run`).
3. A mod keeps the player alive after the death was counted: the clock goes on (Task 1
   `test_clock_goes_on_when_the_player_lives`).
4. No MCM, or no dynamic PDA tabs: the clock shows on defaults, no error (Task 2
   `test_without_mcm`, Task 3 `test_without_dynamic_tabs`).
5. The PDA page stays open while time passes: the numbers move (Task 3 `test_page_is_live`).

---

### Task 1: The two times

**Files:**
- Modify: `mods/invictus_practice/gamedata/scripts/bip_invictus_practice.script`
- Modify: `tests/invictus_practice/bip_engine.lua`, `tests/invictus_practice/run_tests.lua`
- Test: `tests/invictus_practice/test_time.lua`

**Interfaces:**
- Produces: `times() -> run_ms, played_ms` (0, 0 before the first update);
  `clock(ms, seconds) -> string` (`H:MM:SS`, or `H:MM` when `seconds == false`);
  `read_run(id).played_ms`; callbacks `on_update()`, `on_net_destroy()`.
- Test helper: `E.play(ms)` (frames of 100 ms), `E.time_ms`, `E.alive`; `E.load` and `E.new_game`
  first leave the level (`actor_on_net_destroy`) as the game does; `E.crash()` drops the session
  without that.

- [ ] Write `test_time.lua`: `test_both_times_count_play`, `test_load_rolls_back_only_the_run_time`,
  `test_time_since_the_save_is_real_but_not_run`, `test_crash_keeps_the_last_written_time`,
  `test_pause_and_hitches_do_not_count`, `test_level_change_loses_nothing`,
  `test_dead_time_does_not_count`, `test_clock_goes_on_when_the_player_lives`,
  `test_update_from_0_1_0_starts_at_zero`, `test_lost_file_starts_at_the_run_time`,
  `test_runs_have_their_own_times`, `test_clock_text` (0 -> `0:00:00`, 21012000 -> `5:50:12`,
  90000000 -> `25:00:00`, `seconds == false` -> `5:50`).
- [ ] Run `luajit tests/invictus_practice/run_tests.lua test_time` -> FAIL.
- [ ] Implement; run all tests -> PASS; commit.

### Task 2: The clock on the HUD and its options

**Files:**
- Create: `mods/invictus_practice/gamedata/scripts/bip_mcm.script`, `.../ui_bip_timer.script`
- Modify: `.../configs/ui/ui_bip_invictus_practice.xml` (`timer`, `timer:clock`),
  `.../configs/text/eng/st_bip_invictus_practice.xml`, `tests/invictus_practice/bip_engine.lua`
- Test: `tests/invictus_practice/test_timer.lua`

**Interfaces:**
- Consumes: `times()`, `clock()`.
- Produces: `bip_mcm.DEFAULTS`, `bip_mcm.get(key)`, `bip_mcm.on_mcm_load()`;
  `ui_bip_timer.layout(pos, w, h, dx, dy) -> x, y, align`, `ui_bip_timer.HUD`, `toggle()`.

- [ ] Write `test_timer.lua`: `test_corners_and_nudge` (margin 14, width 320, clamped to
  1024 x 768), `test_clock_on_the_hud`, `test_hidden_with_the_hud`, `test_hotkey_lasts`,
  `test_options_change_the_look`, `test_text_at_most_five_times_a_second`,
  `test_removed_with_the_level`, `test_without_mcm`, `test_mcm_menu_matches_the_defaults`,
  `test_every_option_has_a_text`, `test_xml_nodes_exist`.
- [ ] Run -> FAIL; implement; run -> PASS; commit.

### Task 3: The PDA page

**Files:**
- Create: `mods/invictus_practice/gamedata/scripts/ui_bip_stats.script`
- Modify: the UI XML (`page`, `page:frame`, `page:title`, `page:label`, `page:value`), the texts
- Test: `tests/invictus_practice/test_stats_page.lua`

**Interfaces:**
- Consumes: `times()`, `clock()`, `counts()`.
- Produces: `get_ui() -> window` (one per session), `window.rows[i].label / .value`.

- [ ] Write `test_stats_page.lua`: `test_tab_waits_for_the_game_ui` (nothing registered in
  `on_game_start`, one tab `st_bip_pda_tab` after the first update, never two),
  `test_page_shows_the_five_numbers`, `test_page_is_live`, `test_without_dynamic_tabs`,
  `test_xml_nodes_exist`, `test_rows_do_not_overlap`.
- [ ] Run -> FAIL; implement; run -> PASS; commit.

### Task 4: Release 0.2.0

**Files:** `mods/invictus_practice/README.md`, `CHANGELOG.md`, root `README.md`,
`tools/modpages/bip_sample.lua` + `.json`, `render.js`, `build_pages.py`, `tools/modpages/README.md`,
`modpages/invictus_practice/*`, `modpages/index.html`

- [ ] Sample: also record the clock's text and place and the page's rows from the real addon.
- [ ] One new picture `mock_timer.png` (HUD clock and PDA page) as the page's image; banner text.
- [ ] README (what counts as time, where it shows, MCM, limits, lightweight wording), changelog
  `## 0.2.0 – 2026-12-22 – run timer`, page points, root README row.
- [ ] `python3 tools/modpages/build_pages.py`, `tools/check_all.sh` -> all ok; look at the
  picture; `tools/package_all.sh` -> `Bert_Invictus_Practice_0.2.0.zip`; commit.
