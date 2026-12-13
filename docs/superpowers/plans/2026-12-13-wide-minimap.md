# Wide Minimap Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A G.A.M.M.A. addon that turns the HUD minimap into a bigger rectangle along the bottom edge, with size, opacity, position, rotation and compass in MCM.

**Architecture:** A pure geometry script turns options and the screen size into the attribute values the engine reads; a DXML script applies them to whichever `ui\zone_map*.xml` is installed when the game reads it. No file is replaced.

**Tech Stack:** Anomaly 1.5.3 Lua scripts, modded exes DXML, MCM; tests in LuaJIT with `tests/lib` (harness, real DXML via `dxml_env`).

**Spec:** `docs/superpowers/specs/2026-12-13-wide-minimap-design.md`

## Global Constraints
- Addon folder `mods/wide_minimap`, script prefix `bwm_`, MCM id `wide_minimap`, version 0.1.0.
- Defaults: width 22 (% of screen width), height 24 (% of screen height), opacity 80 (%), position `right`, north_up false, compass true, enabled true.
- MCM ranges: width 10–45, height 10–45, opacity 20–100, position `left`/`center`/`right`.
- Margin to the screen edges: 2 % of the screen height; padding inside the map: 0.8 %; compass 3.7 % of the screen height.
- Engine maths (UIZoneMap.cpp): `level_frame` centre px = (x × 0.75 × W, y × H), size px = (width × H, height × H) with `ratio_mode="1"`, `rounded="0"`; `background` is a square of side height × H centred on the map; its children sit at x, y × the background size from its top left.
- Scripts and XML ASCII; XML `windows-1251`.

## Review Focus
- 4:3 and 21:9 screens: the rectangle stays fully on screen with the same margin (test in Task 1).
- Width 45 % with position `center`: still on screen (test in Task 1).
- A zone_map file without `compass`, `clock_wnd` or `static_counter`: patched without errors (test in Task 2).
- Vanilla `rounded="1"` and Minimalist HUD (no `rounded`): both end up `rounded="0"` (test in Task 2).
- Addon switched off in MCM: the file is left exactly as installed (test in Task 2).

---

### Task 1: Geometry

**Files:**
- Create: `mods/wide_minimap/gamedata/scripts/bwm_geom.script`
- Test: `tests/wide_minimap/test_geom.lua`, `tests/wide_minimap/run_tests.lua`

**Interfaces:**
- Produces: `bwm_geom.layout(o, W, H, sizes) -> L` where `o = {width, height, opacity, position, north_up, compass}`, `sizes = {clock = {w, h}, counter = {w, h}}` in UI units (1024×768), and `L = {frame = {x, y, w, h}, a, rotate, bg = s, compass = {x, y, w, h}, clock = {x, y}, counter = {x, y}}` (attribute values, numbers). `bwm_geom.DEFAULTS` (the Global Constraints defaults).

- [ ] **Step 1: Write the failing tests** (`test_geom.lua`), using a helper `px(L, W, H)` written in the test from the engine maths above:
  - `default_1080p_is_a_bigger_rectangle_bottom_right`: rect width = 0.22 × 1920, height = 0.24 × 1080 (±0.5 px), right edge = 1920 − 21.6, bottom = 1080 − 21.6.
  - `fits_4_3_and_21_9` (1024×768, 3440×1440): inside the screen, margin 2 % of H.
  - `positions_left_center_right`: left edge = margin; centre x = W/2.
  - `max_size_center_fits`: width 45, height 45, `center` on 1280×720 stays on screen.
  - `opacity_to_alpha`: 80 → 204, 20 → 51, 100 → 255.
  - `rotate_follows_north_up`: false → 1, true → 0.
  - `children_inside_the_map`: compass, clock and counter centres (via the background square) lie inside the rect, compass top left, clock top right, counter bottom left; compass size 3.7 % of H in px.
- [ ] **Step 2:** `luajit tests/wide_minimap/run_tests.lua` → FAIL (script not found).
- [ ] **Step 3:** Implement `layout` in `bwm_geom.script` (clamp options to the MCM ranges).
- [ ] **Step 4:** Run → all PASS.
- [ ] **Step 5:** Commit.

### Task 2: DXML patch and MCM

**Files:**
- Create: `mods/wide_minimap/gamedata/scripts/modxml_bwm_minimap.script`, `mods/wide_minimap/gamedata/scripts/bwm_mcm.script`, `mods/wide_minimap/gamedata/configs/text/eng/ui_st_bwm.xml`
- Test: `tests/wide_minimap/test_dxml.lua`, `tests/wide_minimap/test_mcm.lua`, fixtures `tests/wide_minimap/fixtures/zone_map_vanilla.xml`, `zone_map_minimalist.xml` (same nodes as Anomaly's and Minimalist HUD's files, own values)

**Interfaces:**
- Consumes: `bwm_geom.layout`, `bwm_geom.DEFAULTS`.
- Produces: `bwm_mcm.opts() -> o` (MCM values or defaults, plus `enabled`); `modxml_bwm_minimap.on_read(xml_file_name, xml_obj)`; `modxml_bwm_minimap.on_xml_read()` registers it (pcall, logs `!BWM` once per file on error). Matches `ui\zone_map.xml` and `ui\zone_map_<n>.xml`, any case and slash.

- [ ] **Step 1: Write the failing tests** (`test_dxml.lua`, skipped with a note when `dxml_env` is not available):
  - `minimalist_file_becomes_a_rectangle`: `level_frame` has `rounded="0"`, `ratio_mode="1"`, `rotate="1"`, `a="204"`, x/y/width/height from `layout`; `background` has no `texture` child and width = height = `bg`; `compass` x/y/width/height from layout.
  - `vanilla_round_file_is_squared`: `rounded="1"` → `"0"`.
  - `missing_children_are_skipped`: a file with only `level_frame` and `background` patches without error.
  - `other_files_untouched` and `disabled_leaves_file_as_is` (byte-equal output).
  - `compass_off_hides_it`: width = height = 0.
  - `test_mcm.lua`: every MCM option's default equals `bwm_geom.DEFAULTS`; every option and list entry has a string; strings ASCII.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement the two scripts and the strings (MCM: enabled, width, height, opacity, position list, north_up, compass, a note that changes apply after loading a save).
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit.

### Task 3: Release files, mod page, tooling

**Files:**
- Create: `mods/wide_minimap/README.md` (Version 0.1.0), `mods/wide_minimap/CHANGELOG.md` (`## 0.1.0 – 2026-12-13`)
- Modify: `tools/check_all.sh` (MODS), `tools/package_all.sh` (`wide_minimap:Wide_Minimap`), `tools/modpages/build_pages.py` (MODS entry), `tools/modpages/render.js` (banner + `mock_minimap.png` from `bwm_geom.layout` output), root `README.md` (row with mod page link)

- [ ] **Step 1:** Write README/CHANGELOG, MODS entry (short line, three points, needs "G.A.M.M.A., or Anomaly 1.5.3 with modded exes. MCM optional.").
- [ ] **Step 2:** Render images, build pages: `node tools/modpages/render.js wide_minimap && python3 tools/modpages/build_pages.py`.
- [ ] **Step 3:** `tools/check_all.sh` → all ok.
- [ ] **Step 4:** Commit and push.
