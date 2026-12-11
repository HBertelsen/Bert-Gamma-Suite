# Zone Memory Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A GAMMA addon that writes a first-person diary during each run and keeps an
archive of every run (story, journal, timeline, nerd stats, gear, graveyard) in a new
main-menu screen, surviving ironman save deletion.

**Architecture:** Pure-Lua core modules (model, journal, obituary, archive, views) with no
engine calls except through small injectable seams, so they run under LuaJIT tests with a
mock engine. One engine-glue module (`bzm_tracker`) turns Anomaly callbacks into model
calls, keeps the live run in `save_state`, and mirrors it to files in `$app_data_root$`.
UI is two script windows built from one XML layout file using stock textures.

**Tech Stack:** X-Ray/Anomaly Lua (LuaJIT 5.1 dialect, luabind `class`), Anomaly callbacks
(`axr_main`), modded exes extras (DXML, `actor_on_death`, `actor_on_item_buy/sell`,
`actor_on_task_callback`, `bullet_on_init/impact`, `pda_dynamic_tabs`), MCM, LuaJIT +
mock engine for tests.

**Spec:** `docs/superpowers/specs/2026-12-11-zone-memory-design.md`

## Global Constraints

- Addon root: `mods/zone_memory/gamedata/`. Script prefix `bzm_`, UI scripts `ui_bzm_`.
- No new textures, models, sounds. Fonts: `letterica16`, `letterica18`, `graffiti22`.
- Game text ASCII only; every player-facing string lives in `configs/text/eng/*bzm*.xml`.
- Every callback and UI handler runs through `bzm_util.safe()`; an error logs
  `!BZM <where>: <err>` once per site and never propagates.
- Modded-exes features are feature-detected (`rawget`/`pcall`); vanilla fallback exists.
- Files: `$app_data_root$zone_memory_index.bzm`, `zone_memory_run_<id>.bzm`,
  exports `zone_memory_<name>_<id>.txt`. Format: `return { ... }` Lua literal, loaded with
  `loadstring` in an empty environment.
- Data schema version field `v = 1` on index and runs.
- Timeline capped at 1500 entries (oldest non-milestone dropped first); journal uncapped.

## Review Focus

1. Mid-run install or old save without Zone Memory data → a run is created with
   `mid_run_install = true`; nothing crashes; Anomaly totals still shown.
2. Ironman with several lives → a non-final death records "life lost" but the run stays
   `active`; only the last life archives as `dead`.
3. Non-ironman death then reload of an older save → no duplicate run; the run is
   identified by its id stored in the save and stays `active`.
4. Corrupt, truncated or foreign `.bzm` file → skipped with a log line; menu still opens.
5. Very long run (300 days, thousands of events) → file write stays small (timeline cap)
   and the Past Runs list loads only the index, not every run file.

---

### Task 1: Scaffold, mock engine, `bzm_util`

**Files:**
- Create: `mods/zone_memory/gamedata/scripts/bzm_util.script`
- Create: `tests/zone_memory/harness.lua`, `tests/zone_memory/run_tests.lua`,
  `tests/zone_memory/test_util.lua`

**Interfaces:**
- Produces (`bzm_util`): `serialize(v) -> string` (Lua literal, sorted keys, `%q`
  strings); `deserialize(s) -> table|nil, err`; `fill(template, vars) -> string`
  (`$key` placeholders, unknown keys left as-is); `rng(seed) -> fn(n) -> 1..n`;
  `hash(str) -> int`; `fmt_int(n) -> "12 345"`; `fmt_km(m)`; `fmt_dur(sec)`;
  `fmt_pct(x)`; `clamp`; `safe(where, fn, ...)`; `inc(t, k, n)`; `top(t, field, n)`;
  `sorted_keys(t)`; `trim`, `cap_list(list, max, keep_fn)`.
- Harness: `harness.load_script(name)` loads a `.script` file into its own env registered
  as global `name` (X-Ray module semantics); mock `game`, `level`, `db.actor`, `alife`,
  `ini_sys`, `game_statistics`, `RegisterScriptCallback` (records), `SendScriptCallback`
  (dispatch), `printf`, `getFS():update_path` (temp dir); `game.translate_string` reads
  the addon's real `configs/text/eng/*.xml`.

- [ ] Write `test_util.lua`: serialize→deserialize round-trip (nested, strings with quotes
  and newlines), fill with missing key, rng determinism, fmt_int(1234567)=="1 234 567".
- [ ] Run `luajit tests/zone_memory/run_tests.lua` → fails (module missing).
- [ ] Implement `bzm_util.script`; run → pass. Commit.

### Task 2: Data model `bzm_model`

**Files:** Create `scripts/bzm_model.script`, `tests/zone_memory/test_model.lua`

**Interfaces:**
- Consumes: `bzm_util`.
- Produces: `new_run(info) -> run` (schema in spec, fields below); recorders taking plain
  tables (no game objects): `kill(run, k)` with `k = {cat="faction"|"mutant", key, name,
  weapon, weapon_name, dist, headshot, level, day}`; `damage_taken(run, d)` with
  `{cat, key, amount, htype, part}`; `damage_dealt(run, d)`; `shot(run, wsec, wname)`;
  `bullet_hit(run, wsec, headshot)`; `jam(run, wsec)`; `task(run, faction, ok, giver)`;
  `trade(run, {faction, trader, amount, buy})`; `item_used(run, sec, kind)`;
  `level_time(run, level, secs)`; `enter_level(run, level, day)`; `walked(run, m)`;
  `slept(run, hours)`; `goodwill(run, faction, value)`; `money(run, value)`;
  `health_sample(run, hp, day)`; `artefact(run, sec, name, value)`;
  `timeline(run, entry)`; `daybuf(run) -> buf`; `roll_day(run, newday) -> oldbuf`;
  `highlights(run) -> {blood={key,n}, employer={key,n}, enemy={key,share}}`.
- Field names used everywhere: `run.factions[comm]={kills,dealt,taken,hits_taken,tasks,
  tasks_failed,bought,sold,gw_start,gw_min,gw_max,gw_end,surrendered,helped,companions,
  killed_by}`, `run.mutants[kind]={kills,dealt,taken,hits_taken,killed_by}`,
  `run.weapons[sec]={name,kills,shots,hits,headshots,longest,jams}`,
  `run.body={by_type,by_part,hits,under10,lowest,meds,food}`,
  `run.places[level]={secs,visits,kills,first_day}`,
  `run.travel={meters,nights,sleep_h,emissions,psi_storms}`,
  `run.econ={earned,spent,max_money,traders,artefacts,best_find,stashes}`,
  `run.records={longest_kill,best_day,lowest_hp}`.

- [ ] Tests: two bandit kills + one dog kill update factions/mutants/weapons/places/daybuf;
  damage shares; highlights pick bandit as blood and enemy; roll_day returns the old
  buffer and starts a fresh one; timeline cap keeps milestones.
- [ ] Implement; pass; commit.

### Task 3: Journal and obituary engines + templates

**Files:** Create `scripts/bzm_journal.script`, `scripts/bzm_obituary.script`,
`configs/text/eng/st_bzm_journal.xml`, `configs/text/eng/st_bzm_obituary.xml`,
`docs/zone_memory/templates.md` (catalog), `tests/zone_memory/test_journal.lua`

**Interfaces:**
- Produces: `bzm_journal.mood(state) -> {psy_low, tired, hurt, hungry, thirsty, hardened,
  lonely, rich, broke}`; `compose_day(buf, ctx, tr, seed) -> text`;
  `compose_last(buf, ctx, cause, tr, seed) -> text`; `bzm_obituary.compose(run, tr,
  seed) -> text`; `headline(run, tr) -> "Killed by a bloodsucker, Agroprom"`;
  `cause_text(death, tr) -> string`. `tr(id)` returns the id itself when missing;
  variant ids are `<base>_1..N`, counted by probing.
- Template catalog (ids, placeholders) is the single source in `templates.md`.

- [ ] Tests: every id the engines can request has ≥1 variant in the XML; composed text
  has no `$placeholder` left; psy-low entry differs from calm entry; last entry ends
  without a final period; obituary mentions days and cause.
- [ ] Implement engines; write templates (parallel subagent from catalog); pass; commit.

### Task 4: Archive `bzm_archive`

**Files:** Create `scripts/bzm_archive.script`, `tests/zone_memory/test_archive.lua`

**Interfaces:**
- Produces: `base_path()`; `save_run(run)` (writes run file, upserts index summary);
  `load_index() -> {v, runs={summary...}}`; `load_run(id) -> run|nil`;
  `delete_run(id)`; `set_epitaph(id, text)`; `export_text(id) -> path|nil`;
  `summary(run) -> {id,name,faction,icon,status,days,headline,level,ended_real,
  created_real,kills,playtime_s,rank,money,cause_cat,killer_key,mode_ironman}`.
  Writes go to `<file>.tmp` then rename (fallback: direct write).

- [ ] Tests: save two runs, index lists both newest first; corrupt run file → load_run nil,
  index still loads; delete removes file and index entry; export contains journal text.
- [ ] Implement; pass; commit.

### Task 5: Tracker (engine glue) `bzm_tracker`

**Files:** Create `scripts/bzm_tracker.script`, `tests/zone_memory/test_tracker_sim.lua`

**Interfaces:**
- Consumes: model, journal, obituary, archive, util.
- Produces: `get_run() -> run|nil`; `retire()`; `add_note(text)`; `flush()`;
  callbacks registered in `on_game_start`. Day rollover = game date change (checked every
  2 s and on sleep); entry composed for the closed day. Death: snapshot in
  `actor_on_before_death`, finalize in `actor_on_death` (modded exes) or after
  `before_death` when `flags.ret_value` is still true on the next tick (fallback).
  Ironman final death = `death_count + 1 >= death_limit`.

- [ ] Simulation test: new game → kills/hits/shots/trade/task/level change → 3 day
  rollovers → save → death → index shows status dead, journal has 3 day entries + last,
  obituary set. Second scenario: ironman with 2 lives → first death keeps active.
- [ ] Implement; pass; commit.

### Task 6: View models `bzm_views`

**Files:** Create `scripts/bzm_views.script`, `tests/zone_memory/test_views.lua`

**Interfaces:**
- Produces: `story(run, tr) -> {lines}`; `journal(run, tr) -> {entries}`;
  `timeline(run, tr) -> {lines}`; `stats(run, tr) -> {sections={{title, columns, rows,
  note}}}`; `gear(run, tr) -> {lines}`; `graveyard(index, tr) -> {sections}`;
  `list_row(summary, tr) -> {title, sub, status_color}`.

- [ ] Tests: stats has faction section with highlight line; graveyard averages days;
  empty run produces no errors.
- [ ] Implement; pass; commit.

### Task 7: UI – Past Runs, main menu button, journal window/PDA tab

**Files:** Create `scripts/ui_bzm_past_runs.script`, `scripts/ui_bzm_journal.script`,
`scripts/modxml_bzm_mainmenu.script`, `scripts/bzm_mainmenu.script`,
`configs/ui/ui_bzm.xml`, `configs/ui/ui_bzm_16.xml`, `configs/text/eng/ui_st_bzm.xml`,
`tests/zone_memory/test_ui_smoke.lua`

- [ ] DXML inserts `<btn name="btn_bzm_past_runs" caption="ui_mm_bzm_past_runs"/>` before
  the last button of `menu_main`, `menu_main_single`, `menu_main_single_dead`,
  `menu_main_last_save`, `menu_main_logout`, `menu_main_mm` in `ui\ui_mm_main.xml` and
  `ui\ui_mm_main_16.xml` (skip if present).
- [ ] `main_menu_on_init(menu)` → `menu:AddCallback("btn_bzm_past_runs", BUTTON_CLICKED,
  open)`; dialog follows the `ui_options` owner pattern (ESC closes, owner shown).
- [ ] Past Runs: list (left), tabs Story/Journal/Timeline/Stats/Gear (right), Graveyard
  toggle, epitaph edit box + save, export, delete with confirm, filter (all/fallen/alive).
- [ ] Journal window: entries + today-so-far preview + note edit + retire (non-ironman);
  PDA tab via `pda_dynamic_tabs.register` when present; hotkey from MCM.
- [ ] Smoke test with permissive UI mocks constructs both windows and fills every tab.
- [ ] XML well-formedness check (python). Commit.

### Task 8: MCM, strings, legacy rumours

**Files:** Create `scripts/bzm_mcm.script`; extend `ui_st_bzm.xml`; legacy in tracker.

- [ ] MCM: enabled, journal (on, entry time: midnight/sleep, notify on new entry, show
  quiet days), archive non-ironman deaths as "lost lives", PDA tab on, hotkey, rumours of
  the fallen on, debug log.
- [ ] Rumours: on first update of a new run and on level change, if an archived dead run
  died on this level, send one PDA tip mentioning the name and place (once per run/level).
- [ ] Commit.

### Task 9: Package, docs, full verification

**Files:** Create `mods/zone_memory/README.md`, `mods/zone_memory/CHANGELOG.md`,
`tools/package_zone_memory.sh`

- [ ] `luajit -bl` compile check on every `.script`; all tests pass; XML parse check;
  ASCII check on text XML.
- [ ] Package zip with `gamedata/` at root. Whole-branch review by a fresh reviewer; fix.
- [ ] Commit, push.
