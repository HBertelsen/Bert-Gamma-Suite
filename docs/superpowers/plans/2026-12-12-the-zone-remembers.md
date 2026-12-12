# The Zone Remembers Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn Zone Memory into The Zone Remembers 0.2.0: Invictus watch, story progress,
growth over time, chapters with loadouts, ghost of the best run, graves, last minute,
memorial and records, run card, archive backups.

**Architecture:** Three new pure modules (`bzm_invictus`, `bzm_story`, `bzm_progress` incl.
black box) tested under LuaJIT; `bzm_tracker` feeds them from engine reads and callbacks;
`bzm_views` turns them into line items/sections; `ui_bzm_render` gains bar rows; both
windows gain a Progress tab. Data lives in the run record (save + archive).

**Tech Stack:** Anomaly 1.5.3 Lua (LuaJIT 5.1), modded exes, MCM; tests in
`tests/zone_memory` (own harness/mock) and `tests/integration` (shared mock in `tests/lib`).

**Spec:** `docs/superpowers/specs/2026-12-12-the-zone-remembers-design.md`

## Global Constraints

- Read-only towards the game: never `give_info`/`disable_info`, never touch difficulty,
  ironman state or debug. No gameplay effect from former runs.
- Same folder `mods/zone_memory`, prefix `bzm_`, archive file names unchanged; display name
  "The Zone Remembers", version 0.2.0.
- Schema-1 runs (no new fields) render everywhere without errors ("not recorded").
- Bounds: snapshots thinned past 365 days; chapters ≤ 60, loadouts on ≤ 30; black box ≤ 80
  events and 120 s; graves checked ≤ 50; radius 30 m.
- Story counts: Living Legend 19, Mortal Sin 21, Operation Afterglow 10 steps.
- Every callback/UI handler through `bzm_util.safe/guard`; ASCII strings in XML; MCM
  defaults in code.

## Review Focus

1. Old archive (schema 1, no `invictus`/`story`/`progress`/`blackbox`) opened in Past Runs,
   Progress tab and graveyard → renders "not recorded", no error. (Task 5 test)
2. Mid-run install on a run that already broke Invictus (flag present) → status *broken*,
   reason named, never *standing*. (Task 1 test)
3. Very long run (400 days) → snapshot list stays ≤ 365 entries and still covers day 1 and
   the last day. (Task 3 test)
4. Death with nothing in the backpack, or death without any hits (bleeding, emission) →
   last minute shows what it has, no error. (Task 4 test)
5. A grave on another level, or the current run's own death spot → no grave message.
   (Task 4 test)

---

### Task 1: Invictus watch (`bzm_invictus`)

**Files:**
- Create: `mods/zone_memory/gamedata/scripts/bzm_invictus.script`
- Test: `tests/zone_memory/test_invictus.lua` (add to `run_tests.lua`)

**Interfaces:**
- Produces: `CONDITIONS` = `{"story","ironman","died_twice","gameplay","economy","unchanged","debug"}`;
  `evaluate(f) -> {ok=bool, failed={keys in CONDITIONS order}}` where `f` =
  `{story_disabled, ironman, ironman_off, died_twice, game_type, eco_type, game_changed,
  eco_changed, debug, achieved}`; `update(run, f, when) -> event|nil` with
  `when={day,h,m}`, keeps `run.invictus={attempt, status, broken={cond,day,h,m}, failed}`,
  returns `"broken"` once when it breaks, `"achieved"` once; `on_death(run)` sets status
  `"fallen"` when standing.

- [ ] Tests: all conditions hold → attempt true, status "standing"; difficulty type 2 at
  first check → attempt false, status "broken", cond "gameplay"; break on day 41 →
  `update` returns "broken" once, keeps day 41 and first cond, later breaks keep the first;
  `achieved` → status "achieved"; `on_death` on standing → "fallen", on broken stays
  "broken"; mid-run with `ironman_off` flag → broken, cond "ironman".
- [ ] Implement; run `luajit tests/zone_memory/run_tests.lua test_invictus` → PASS; commit.

### Task 2: Story progress (`bzm_story`)

**Files:**
- Create: `mods/zone_memory/gamedata/scripts/bzm_story.script`
- Test: `tests/zone_memory/test_story.lua`

**Interfaces:**
- Produces: `LINES` = ordered `{ {key="ll", title="ui_bzm_story_ll", steps={ {title=<task
  title id>, any={<info>...}} }}, ms, oa }` from G.A.M.M.A.'s `tm_lostzone_*.ltx`
  (condlist info, or on_complete info when the condlist is a function; faction variants and
  alternatives merged into `any`); `progress(has) -> {[key]={done,total,current=<title id
  or nil>,finished}}` with `has(info)->bool`; `update(run, has, day) -> {steps={ {line,
  index, title} }}` storing `run.story[key][index]=day` for newly done steps;
  `total_done(run_or_progress) -> n`.

- [ ] Tests: totals 19/21/10; empty `has` → 0 done, current = first title; LL with
  `living_legend_aslan` (alternative) counts step 3; MS faction variant info counted once;
  `update` reports a step once and stores its day; finished when last step done.
- [ ] Implement; run tests → PASS; commit.

### Task 3: Growth, chapters, ghost, records, black box (`bzm_progress`)

**Files:**
- Create: `mods/zone_memory/gamedata/scripts/bzm_progress.script`
- Test: `tests/zone_memory/test_progress.lua`

**Interfaces:**
- Produces: `FIELDS` = `{"rank","rep","money","worth","kills","hkills","arts","levels",
  "story","meters","near"}`; `add_snapshot(run, day, vals)` (one per day, replaces same day,
  thinning to ≤ 365 keeping first and last); `series(run, field) -> {days, values}`;
  `chapter(run, reason, data, gear, day)` (≤ 60, gear kept on ≤ 30, gear only when it
  differs from the previous loadout); `at_day(run, day) -> snapshot|nil` (nearest earlier);
  `best_ghost(summaries, current_id) -> summary|nil` (most days, then most story);
  `records(summaries) -> { {key, name, value} }` for days, story, kills, max_money,
  artefacts; `bars(values, n) -> {0..1}` (n buckets, max-normalised);
  `bb_push(bb, ev, t)` ring buffer (≤ 80, drops events older than 120 s before newest);
  `bb_finish(bb, t_death) -> list with ev.ago seconds`.

- [ ] Tests: snapshot replace same day; 400 days → ≤ 365 entries, first day 1, last day
  400; chapter gear skipped when identical, 61st chapter drops the oldest non-start;
  `at_day`; ghost picks longest; records holders; bars normalised and bucketed; black box
  keeps last 120 s and ≤ 80.
- [ ] Implement; run tests → PASS; commit.

### Task 4: Tracker glue

**Files:**
- Modify: `mods/zone_memory/gamedata/scripts/bzm_tracker.script`, `bzm_archive.script`,
  `bzm_mcm.script`; test mock `tests/zone_memory/mock_engine.lua`
- Test: `tests/zone_memory/test_tracker_sim.lua`, `tests/zone_memory/test_archive.lua`

**Interfaces:**
- Consumes: Tasks 1–3.
- Produces: run fields `invictus`, `story`, `progress={days, chapters}`, `blackbox`
  (`{events, unused={name->n}}` on death); summary fields `invictus` (status),
  `story_done`, `story` ({ll,ms,oa}), `pos`; MCM keys `invictus` (on), `ghost` (on),
  `graves` (on), `blackbox` (on); archive `.bak` on every write, read fallback to `.bak`.

- [ ] Tests (sim): Invictus checked at start and every tick5, PDA message once on break;
  story step → timeline `story_step` + chapter; day rollover → snapshot; rank-up and new
  level → chapter with loadout; hits/heals/kills in black box, death stores it plus unused
  medicine counts; grave of a former run within 30 m on the same level → one message, none
  for another level or own run; passing the best run's days → one "record" message;
  archive write leaves `.bak`, a corrupted run file loads from `.bak`.
- [ ] Implement; run all ZM tests → PASS; commit.

### Task 5: Views, renderer, UI

**Files:**
- Modify: `bzm_views.script`, `ui_bzm_render.script`, `ui_bzm_past_runs.script`,
  `ui_bzm_journal.script`, `configs/ui/ui_bzm.xml`, `configs/text/eng/ui_st_bzm.xml`
- Test: `tests/zone_memory/test_views.lua`, `tests/zone_memory/test_ui_smoke.lua`

**Interfaces:**
- Consumes: Tasks 1–4.
- Produces: `bzm_views.progress(run, tr, opts) -> {items}` (Invictus, story, growth rows as
  `{style="bars", key, values, first, last}`, the road), `bzm_views.ghost(run, ghost_sum,
  ghost_run, tr) -> items`, `bzm_views.last_minute(run, tr) -> items`, graveyard gains
  sections `memorial` and `records`; `Renderer:bars(label, values, first, last)`;
  Progress tab `t_progress` in Past Runs (tabs 96 wide from x=332, step 100) and both
  journal windows (5th tab); `bzm_archive.export_card(id, tr) -> path`.

- [ ] Tests: schema-1 run → progress/last_minute/graveyard render "not recorded" without
  error; progress items contain Invictus status and the three story lines; ghost compares
  same day; card text contains name, Invictus and story; UI smoke: Progress tab in both
  windows, XML nodes exist, bars rendered.
- [ ] Implement; run tests → PASS; commit.

### Task 6: Rename, docs, page, package, review

**Files:** `mods/zone_memory/README.md`, `CHANGELOG.md`, strings (title, menu button, MCM),
`tools/package_all.sh` (zip `The_Zone_Remembers_<v>.zip`), `modpages/zone_memory/*`,
`tools/modpages/*`, repo `README.md`, in-game checklist.

- [ ] Rename strings and docs; version 0.2.0; integration test with all addons still
  passes; regenerate mod page; `tools/check_all.sh` → all pass; package; fresh review; fix;
  push.
