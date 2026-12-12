# Last Words, Acquaintances, Dreams & Nightmares – Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Three standalone GAMMA immersion addons (Last Words, Acquaintances, Dreams &
Nightmares), Zone Memory 0.1.1 integration, and a mod page with images for all four mods.

**Architecture:** Same shape as Zone Memory: pure-Lua core modules tested under LuaJIT with a
shared mock engine (`tests/lib/`), one engine-glue module per mod, UI built from one XML
layout with stock textures, text in template XML written from catalogues in `docs/<mod>/`.
Mods cooperate only through feature detection (`pcall(function() return other_mod end)`).

**Tech Stack:** Anomaly 1.5.3 Lua + modded exes (DXML not needed here), MCM, LuaJIT tests,
Playwright/Chromium for rendering page images.

**Spec:** `docs/superpowers/specs/2026-12-12-living-zone-trilogy-design.md`

## Global Constraints

- Folders: `mods/last_words/`, `mods/acquaintances/`, `mods/dreams/`; prefixes `blw_`,
  `bac_`, `bdr_` (scripts `blw_*.script`, UI `ui_blw_*.script`, strings `blw_*`, etc.).
- Each mod ships its own `<prefix>_util.script` (copy of `bzm_util` API); no cross-mod hard
  dependency, no file overrides of vanilla/GAMMA files.
- Every callback, time event and UI handler runs through `<prefix>_util.safe/guard`.
- Game text ASCII only; all player-facing strings in `configs/text/eng/*.xml`.
- New item only in `configs/items/items/items_blw.ltx`, parent `identity_immunities`.
- MCM ids: `last_words`, `acquaintances`, `dreams`; every option has a default in code.
- Data in the save (`m_data.blw`, `m_data.bac`, `m_data.bdr`), bounded in size.

## Review Focus

1. A note's corpse is despawned or the item is lost → stored text is pruned on load; reading
   a note with no stored text shows a generic fallback instead of failing.
2. An acquaintance's NPC id is reused by another NPC after despawn → greeting and death
   notice only when the name still matches.
3. Standing next to a trader or companion all day → at most one greeting per NPC per in-game
   day and a real-time cooldown between any two greetings.
4. Forced sleep (emission) or very long sleep → the dream appears once, only after waking
   (`sleep_active` cleared), never on top of the sleep UI.
5. Installed alone, without MCM, without Zone Memory, or all together → no errors; the
   integrations switch on only when the other mod is present.

---

### Task 1: Shared test library
**Files:** `tests/lib/harness.lua`, `tests/lib/mock_engine.lua`, `tests/lib/runner.lua`
- [ ] Harness with `H.set_root(mod_dir)` + extra script paths (to load Zone Memory or a
  sibling mod in integration tests); runner takes a list of test files. Mock engine is the
  Zone Memory mock plus: squads (`SIMBOARD.squads`, `squad_members`, `smart_terrain.
  get_smart_terrain_name`), `alife_create_item`, `treasure_manager`, `xr_wounded`,
  `hit()`/`db.actor:hit`, info portions (`has_alife_info`), class/UI mocks from
  `test_ui_smoke.lua`.

### Task 2: Last Words core (`blw_util`, `blw_story`)
**Produces:** `blw_story.squad_event(mem, squad_id, kind, data)`, `blw_story.facts(info)`,
`blw_story.compose(facts, tr, seed) -> {head, body, sign}`, `blw_story.REQUESTED_BASES`.
- [ ] Tests: facts with/without squad, every cause renders, faction line optional, stash and
  to_you lines only when flagged, no leftover `$`, real templates cover every base.

### Task 3: Last Words glue
**Files:** `blw_lastwords.script`, `ui_blw_note.script`, `configs/ui/ui_blw.xml`,
`items/items/items_blw.ltx`, `blw_mcm.script`, `text/eng/ui_st_blw.xml`
- [ ] Tests (sim): stalker dies near player with chance 1 → note created in corpse with
  text stored; story NPC/zombied → none; squad memory records losses and places; reading
  marks read, creates stash once, copies to Zone Memory journal when present; save/load
  round trip prunes missing items; missing text → fallback; UI smoke + XML node check.

### Task 4: Acquaintances core (`bac_util`, `bac_registry`)
**Produces:** `bac_registry.meet(reg, npc_info, how, day)`, `relationship(entry) -> key`,
`pick_greeting(entry, ctx, tr, seed) -> text|nil`, `should_greet(entry, now) -> bool`,
`death_text(entry, death, tr, seed)`.
- [ ] Tests: meeting kinds update counters; relationship labels; greeting context priority
  (hostile > hurt > saved > comrade > trader > long > many > night > faction > again);
  throttle; death text per cause; real templates cover every base.

### Task 5: Acquaintances glue + Contacts UI
**Files:** `bac_tracker.script`, `ui_bac_contacts.script`, `configs/ui/ui_bac.xml`,
`bac_mcm.script`, `text/eng/ui_st_bac.xml`
- [ ] Tests (sim): talk → acquaintance; trade/companion/helped flags; proximity greeting
  once; id reuse with other name → no greeting; offline death via `squad_on_npc_death` →
  notice + status dead; Zone Memory timeline entry when present; UI smoke + XML check.

### Task 6: Dreams core (`bdr_util`, `bdr_memory`, `bdr_weaver`)
**Produces:** `bdr_memory.record(mem, kind, data, day)`, `recent(mem, day, span)`,
`bdr_weaver.mood(signals, r)`, `compose(signals, tr, seed) -> {mood, title, text}`.
- [ ] Tests: nightmare triggers, peace on quiet days, strange at random, motif selection
  from signals, fallen former character motif from Zone Memory archive, real templates.

### Task 7: Dreams glue + overlay
**Files:** `bdr_dreams.script`, `ui_bdr_dream.script`, `configs/ui/ui_bdr.xml`,
`bdr_mcm.script`, `text/eng/ui_st_bdr.xml`
- [ ] Tests (sim): own memory from callbacks; signals from Zone Memory run when present;
  sleep ≥ min hours → dream queued, shown only after `sleep_active` is cleared, once;
  nightmare psy hit only when enabled; journal entry in Zone Memory; UI smoke.

### Task 8: Zone Memory 0.1.1
- [ ] `bzm_tracker.add_entry(kind, text)`; journal labels for `dream`, `found_note`;
  timeline string `acquaintance_died`; tests; changelog.

### Task 9: Mod pages with images
**Files:** `modpages/<mod>/README.md`, `modpages/<mod>/img/*.png`, artifact pages.
- [ ] Banner per mod, UI mockups rendered from HTML with real generated text, how-it-works
  diagram, screenshot placeholders; publish each as a private artifact.

### Task 10: Package, verify, review
- [ ] Check scripts per mod (syntax, XML, ASCII, tests), zips, READMEs/CHANGELOGs, repo
  README; whole-branch review by a fresh reviewer; fix pass; push.
