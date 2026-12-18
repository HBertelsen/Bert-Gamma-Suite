# Loot Popups Rarity Colours Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Colour looted item names by a rarity tier (price within its kind) in the popup and in the PDA chat message, as Lightweight Loot Popups 1.4.0.

**Architecture:** A new engine-free script `llp_rarity.script` reads every item once (`ini_sys:section_for_each`), ranks each against items of the same kind and returns `[sec] = tier 1..5`. `llp_core` carries the tier on popup lines and wraps PDA entries through a `tint` callback. `llp_loot_popups` builds the ranking, maps tiers to colours under the MCM options, and colours text.

**Tech Stack:** Lua 5.1 / LuaJIT (Anomaly scripts), the suite's mock engine (`tests/lib/`, `tests/loot_popups/llp_engine.lua`), MCM, Python/Node page tools.

**Spec:** `docs/superpowers/specs/2026-12-18-loot-popups-rarity-design.md`

## Global Constraints

- Tiers: 1 common, 2 uncommon, 3 rare, 4 epic, 5 legendary.
- Within a kind, share = (items of that kind strictly cheaper) / (items of that kind): < 0.50 → 1, < 0.75 → 2, < 0.90 → 3, < 0.97 → 4, else 5.
- An item is a section with non-empty `inv_name`, non-empty `class` and `cost` > 0.
- Colours (r,g,b): uncommon 126,196,98; rare 98,160,232; epic 178,120,226; legendary 238,150,54. Tier 1, and tiers below "Colour from", use the popup's own text colour (PDA: no code).
- PDA colour code: `%c[255,r,g,b]` + entry + `%c[default]`, around the whole entry ("Bandage x3"); "+ N more", " - disassembled: " and text lines stay plain.
- Money rows and handed-in quest items (`dim` rows) are never coloured.
- MCM: `rarity` check, default `true`; `rarity_from` list `uncommon` / `rare` / `epic`, default `uncommon`.
- If the scan fails, every item is tier 1 and the addon behaves as 1.3.0; the error is logged once.
- Scripts and XML text ASCII; XML `windows-1251`. Version 1.4.0, changelog date 2026-12-18.
- Run `luajit tests/loot_popups/run_tests.lua` after each task and `tools/check_all.sh` before every commit.

## Review Focus

- `section_for_each` missing or throwing in the player's engine → no error reaches the game, all items common, one log line (Task 3 test `scan_failure_leaves_everything_plain`).
- An item looted that was not in the scan (spawned section unknown to the ranking, or nil section on a group header) → plain colour, no error (Task 2 `push_sets_tiers_on_lines` with an unknown sec; Task 3 `unknown_item_is_plain`).
- Rarity switched on in MCM mid-game when no ranking was built → ranking is built then, next loot is coloured (Task 3 `switching_rarity_on_later_builds_the_ranking`).
- "Colour from" raised while lines are on screen → lines below it turn plain at once (Task 3 `colour_from_epic_leaves_rare_plain`).
- Names with `%` (pelts "73%") inside a tinted PDA entry → text intact (Task 2 `pda_text_tints_entries`).

---

### Task 1: Ranking (`llp_rarity.script`)

**Files:**
- Create: `mods/loot_popups/gamedata/scripts/llp_rarity.script`
- Create: `tests/loot_popups/test_rarity.lua`
- Modify: `tests/loot_popups/run_tests.lua` (add `"test_rarity"` to the list)

**Interfaces:**
- Produces (all globals of the script, engine-free like `llp_core`):
  - `CUTS = { 0.50, 0.75, 0.90, 0.97 }`
  - `tier_of_share(share: number) -> integer 1..5`
  - `group_of(kind: string|nil, class: string|nil) -> string` — `kind` trimmed and lowercased when non-empty; otherwise from class: prefix `WP_` → `"weapon"`, prefix `G_` → `"grenade"`, `E_HLMET` → `"helmet"`, other prefix `E_` → `"outfit"`, `ARTEFACT`/`SCRPTART` or prefix `ART` → `"artefact"`, `AMMO`, prefix `AMMO`, `S_VOG25`, `S_OG7B` or `S_M209` → `"ammo"`, else the class lowercased; both empty → `"misc"`.
  - `rank(items: { {sec, group, cost}, ... }) -> ranks: { [sec] = tier }`
  - `scan(ini) -> ranks, groups` — `ini` offers `section_for_each(ini, fn)`, `r_string_ex(ini, sec, key)`, `r_float_ex(ini, sec, key)`; `groups = { [sec] = group }`. The callback passed to `section_for_each` returns nothing (in the engine a true return stops the walk).
  - `samples(ranks, groups, prefer: string|nil) -> { [tier] = sec }` for tiers 2..5: from group `prefer` when it has that tier, else from any group; among candidates the alphabetically smallest section; a tier nobody has is absent.
  - `tint(text: string, rgb: {r,g,b}|nil) -> string` — `rgb` nil → `text`; else `"%c[255,r,g,b]" .. text .. "%c[default]"`.

- [ ] **Step 1: Write the failing tests** in `tests/loot_popups/test_rarity.lua` (same shape as `test_core.lua`: `local H = require("harness")`, `local T = {}`, `return T`; the script is reached as the global `llp_rarity`).

```lua
local R = function() return llp_rarity end

-- a fake ini over { [sec] = {inv_name, class, kind, cost} }; stops the walk on a true return, like the engine
local function fake_ini(t)
	return {
		section_for_each = function(_, fn)
			local keys = {}
			for k in pairs(t) do keys[#keys + 1] = k end
			table.sort(keys)
			for _, k in ipairs(keys) do if fn(k) == true then return end end
		end,
		r_string_ex = function(_, sec, key) return t[sec] and t[sec][key] end,
		r_float_ex = function(_, sec, key) return t[sec] and t[sec][key] end,
	}
end

local function ladder(group, n) -- items g_1..g_n costing 1..n
	local items = {}
	for i = 1, n do items[i] = { sec = group .. "_" .. i, group = group, cost = i } end
	return items
end

function T.tier_cut_points()
	H.eq(R().tier_of_share(0), 1); H.eq(R().tier_of_share(0.4999), 1)
	H.eq(R().tier_of_share(0.5), 2); H.eq(R().tier_of_share(0.7499), 2)
	H.eq(R().tier_of_share(0.75), 3); H.eq(R().tier_of_share(0.8999), 3)
	H.eq(R().tier_of_share(0.9), 4); H.eq(R().tier_of_share(0.9699), 4)
	H.eq(R().tier_of_share(0.97), 5); H.eq(R().tier_of_share(0.99), 5)
end

function T.rank_within_its_kind()
	local items = ladder("med", 100)
	items[#items + 1] = { sec = "lonely", group = "gun", cost = 1e6 }
	local r = R().rank(items)
	H.eq(r.med_50, 1); H.eq(r.med_51, 2); H.eq(r.med_75, 2); H.eq(r.med_76, 3)
	H.eq(r.med_90, 3); H.eq(r.med_91, 4); H.eq(r.med_97, 4); H.eq(r.med_98, 5); H.eq(r.med_100, 5)
	H.eq(r.lonely, 1, "the only item of its kind is common, whatever it costs")
end

function T.equal_prices_share_the_lower_tier()
	local r = R().rank({ { sec = "a", group = "g", cost = 1 }, { sec = "b", group = "g", cost = 2 },
		{ sec = "c", group = "g", cost = 2 }, { sec = "d", group = "g", cost = 2 } })
	H.eq(r.b, 1); H.eq(r.c, 1); H.eq(r.d, 1)
end

function T.group_from_kind_or_class()
	H.eq(R().group_of(" W_Rifle ", "WP_AK74"), "w_rifle")
	H.eq(R().group_of(nil, "WP_AK74"), "weapon"); H.eq(R().group_of("", "G_F1"), "grenade")
	H.eq(R().group_of(nil, "E_HLMET"), "helmet"); H.eq(R().group_of(nil, "E_STLK"), "outfit")
	H.eq(R().group_of(nil, "SCRPTART"), "artefact"); H.eq(R().group_of(nil, "ARTEFACT"), "artefact")
	H.eq(R().group_of(nil, "AMMO_S"), "ammo"); H.eq(R().group_of(nil, "S_VOG25"), "ammo")
	H.eq(R().group_of(nil, "II_FOOD"), "ii_food"); H.eq(R().group_of(nil, nil), "misc")
end

function T.scan_reads_items_and_skips_the_rest()
	local ranks, groups = R().scan(fake_ini({
		medkit = { inv_name = "st_medkit", class = "II_MEDKI", kind = "i_medical", cost = 300 },
		no_name = { class = "II_MEDKI", cost = 300 },
		free = { inv_name = "x", class = "II_MEDKI", cost = 0 },
		no_class = { inv_name = "x", cost = 300 },
		bread = { inv_name = "st_bread", class = "II_FOOD", cost = 50 },
	}))
	H.eq(ranks.medkit, 1); H.eq(groups.medkit, "i_medical")
	H.eq(ranks.bread, 1, "the walk did not stop after the first item"); H.eq(groups.bread, "ii_food")
	H.eq(ranks.no_name, nil); H.eq(ranks.free, nil); H.eq(ranks.no_class, nil)
end

function T.samples_prefer_the_given_kind()
	local items = ladder("med", 100)
	for _, it in ipairs(ladder("gun", 4)) do items[#items + 1] = it end
	local ranks = R().rank(items)
	local groups = {}
	for _, it in ipairs(items) do groups[it.sec] = it.group end
	local s = R().samples(ranks, groups, "med")
	H.eq(s[2], "med_51"); H.eq(s[3], "med_76"); H.eq(s[4], "med_91"); H.eq(s[5], "med_100")
	H.eq(s[1], nil, "no sample for common")
	local g = R().samples(ranks, groups, "gun") -- gun_3 uncommon, gun_4 rare; the rest from med
	H.eq(g[2], "gun_3"); H.eq(g[3], "gun_4"); H.eq(g[4], "med_91")
	H.eq(R().samples({}, {}, "med")[2], nil)
end

function T.tint_wraps_the_whole_entry()
	H.eq(R().tint("Medkit x2", nil), "Medkit x2")
	H.eq(R().tint("Medkit x2", { 98, 160, 232 }), "%c[255,98,160,232]Medkit x2%c[default]")
end
```

Note `samples(...)[2]` for `med`: tier-2 items are med_51..med_75; alphabetically smallest is `med_51` (`"med_51" < "med_52" < … < "med_75"`); tier 5 is med_98..med_100, smallest `"med_100"`.

- [ ] **Step 2: Run to verify they fail**

Run: `luajit tests/loot_popups/run_tests.lua test_rarity`
Expected: FAIL (`attempt to index global 'llp_rarity'` / script not found).

- [ ] **Step 3: Implement `llp_rarity.script`** with the interface above and a header comment in the style of `llp_core.script` (engine-free, why price within its kind). `rank`: group items, sort each group by cost, walk keeping the index of the first item of the current price so equal prices share the lower share.

- [ ] **Step 4: Run to verify they pass**

Run: `luajit tests/loot_popups/run_tests.lua`
Expected: all pass (27 old + 7 new).

- [ ] **Step 5: Commit**

```bash
git add mods/loot_popups/gamedata/scripts/llp_rarity.script tests/loot_popups/test_rarity.lua tests/loot_popups/run_tests.lua
git commit -m "Loot Popups: rarity ranking (price within its kind, five tiers) with tests"
```

---

### Task 2: Tiers on popup lines and tinted PDA entries (`llp_core`)

**Files:**
- Modify: `mods/loot_popups/gamedata/scripts/llp_core.script` (`push`, `group_lines`, `text_lines`, `lines`, `pda_text`)
- Test: `tests/loot_popups/test_core.lua`

**Interfaces:**
- Consumes: nothing from Task 1 (callbacks are injected).
- Produces:
  - `push(S, blocks, now, cfg)`: optional `cfg.tier_of(sec) -> integer|nil`. Each line gets `tier`: row → nil when `b.dim`, else `tier_of(b.sec)` (nil sec → nil); group header → `tier_of(b.sec)`; part → `tier_of(part_sec)`; "+ N more" → nil; text line → its own `tier` field. Without `cfg.tier_of`, every `tier` is nil.
  - `lines(S, grow_up, now)`: each returned line also has `tier`.
  - `pda_text(blocks, cfg)`: optional `cfg.tint(text, sec) -> string`. Row entries (not `label`, not `dim`) → `tint(row_text, b.sec)`; group → `tint(b.name, b.sec) .. " - " .. suffix .. ": " ..` parts each `tint(fmt_row(name, n), part_sec)`; "+ N more" and text lines never tinted. Without `cfg.tint`, output is exactly as 1.3.0.

- [ ] **Step 1: Write the failing tests** (append to `tests/loot_popups/test_core.lua`, reusing its `cfg()` and `row()`)

```lua
local function mark(secs) -- tint that brackets the entries of the given sections
	return function(text, sec) return (sec and secs[sec]) and ("[" .. text .. "]") or text end
end

function T.pda_text_tints_entries()
	local c = cfg(2)
	c.tint = mark({ medkit = true, walkie = true, prt_i_resistors = true, hide_boar = true })
	H.eq(llp_core.pda_text({ row("medkit", 2), row("bandage", 3), row("hide_boar", 1, { variant = "73%" }) }, c),
		"[Medkit x2], Bandage x3 + 1 more")
	H.eq(llp_core.pda_text({ row("hide_boar", 1, { variant = "73%" }) }, c), "[Boar hide 73%]")
	local g = { kind = "group", gkind = "dis", name = "Walkie-talkie", sec = "walkie",
		parts = { { "prt_i_resistors", 1 }, { "prt_i_transistors", 2 }, { "prt_i_fasteners", 1 } } }
	H.eq(llp_core.pda_text({ g }, c), "[Walkie-talkie] - disassembled: [Resistors], Transistors x2 + 1 more")
	H.eq(llp_core.pda_text({ row(nil, 1, { label = "+500 RU" }), row("medkit", 1, { dim = true, prefix = "- " }) }, c),
		"+500 RU, - Medkit", "money and handed-in items stay plain")
end

function T.push_sets_tiers_on_lines()
	local S = llp_core.new_state()
	local c = cfg()
	c.duration_ms, c.max_lines = 2000, 8
	local T3 = { medkit = 3, walkie = 2, prt_i_resistors = 4 }
	c.tier_of = function(sec) return sec and T3[sec] or nil end
	llp_core.push(S, {
		row("medkit"), row("medkit", 1, { dim = true, prefix = "- ", key = "q:out:medkit" }),
		row("unknown_sec"), row(nil, 1, { label = "+500 RU" }),
		{ kind = "group", gkind = "dis", name = "Walkie-talkie", sec = "walkie", parts = { { "prt_i_resistors", 1 } } },
		{ kind = "text", lines = { { text = "x", tier = 5 } } },
	}, 0, c)
	local ls = llp_core.lines(S, true)
	H.eq(ls[1].tier, 3); H.eq(ls[2].tier, nil, "handed-in"); H.eq(ls[3].tier, nil, "unknown section")
	H.eq(ls[4].tier, nil, "money"); H.eq(ls[5].tier, 2, "group header"); H.eq(ls[6].tier, 4, "part")
	H.eq(ls[7].tier, 5, "text line keeps its own")
end
```

Also check `cfg()` in `test_core.lua` has no `duration_ms`/`max_lines`; the test sets them.

- [ ] **Step 2: Run to verify they fail**

Run: `luajit tests/loot_popups/run_tests.lua test_core`
Expected: the two new tests FAIL (no brackets / tier nil); old tests pass.

- [ ] **Step 3: Implement** the `Produces` behaviour in `llp_core.script`. Tiers are looked up once at push; a merged row keeps its first line's tier. Update the "Display model" and "PDA chat mode" comments to mention `tier` and `tint`.

- [ ] **Step 4: Run to verify they pass**

Run: `luajit tests/loot_popups/run_tests.lua`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add mods/loot_popups/gamedata/scripts/llp_core.script tests/loot_popups/test_core.lua
git commit -m "Loot Popups core: rarity tier on popup lines, tinted PDA entries (money, handed-in items and '+ N more' plain)"
```

---

### Task 3: Colours in the game (glue, MCM, strings)

**Files:**
- Modify: `mods/loot_popups/gamedata/scripts/llp_loot_popups.script`
- Modify: `mods/loot_popups/gamedata/scripts/llp_loot_popups_mcm.script` (after `b` in the Look block)
- Modify: `mods/loot_popups/gamedata/configs/text/eng/ui_mcm_llp_loot_popups.xml`
- Modify: `tests/loot_popups/llp_engine.lua`
- Create: `tests/loot_popups/test_colours.lua`; add `"test_colours"` to `run_tests.lua`

**Interfaces:**
- Consumes: `llp_rarity.scan`, `llp_rarity.samples`, `llp_rarity.tint` (Task 1); `cfg.tier_of`, `cfg.tint`, line `tier` (Task 2).
- Produces:
  - `DEF.rarity = true`, `DEF.rarity_from = "uncommon"`; MCM `{ id = "rarity", type = "check", val = 1, def = true }`, `{ id = "rarity_from", type = "list", val = 0, def = "uncommon", content = { { "uncommon", "llp_uncommon" }, { "rare", "llp_rare" }, { "epic", "llp_epic" } } }`.
  - `RARITY_RGB = { [2] = {126,196,98}, [3] = {98,160,232}, [4] = {178,120,226}, [5] = {238,150,54} }`, `FROM_TIER = { uncommon = 2, rare = 3, epic = 4 }` (locals).
  - `build_rarity()` (public): once per script load, only while `opt.rarity`; `pcall(llp_rarity.scan, ini_sys)`; on error ranks become `{}` and `reporter("rarity scan")` logs it. Called at the end of `actor_on_first_update` and from `on_option_change` (before the preview).
  - `tier_of(sec) -> integer|nil` (public): the rank, nil when unknown or sec nil.
  - `rgb_for(tier) -> {r,g,b}|nil` (public): nil unless `opt.rarity` and `tier >= FROM_TIER[opt.rarity_from] (default 2)`.
  - Popup: `push_cfg()` adds `tier_of`; in `LlpHud:Update` the text colour is `rgb_for(l.tier) or self.color` (alpha as now; shadow and icon unchanged).
  - PDA: `send_pda` passes `tint = function(text, sec) return llp_rarity.tint(text, rgb_for(tier_of(sec))) end`.
  - Preview: after the medkit row, one `{ kind = "row", sec = s, n = 1 }` per tier from `FROM_TIER[opt.rarity_from]` to 5 present in `llp_rarity.samples(ranks, groups, groups.medkit)`, only while `opt.rarity`.
  - Strings: `ui_mcm_llp_loot_popups_rarity` "Rarity colors", `..._rarity_desc` "Colors the names of looted items by how expensive they are compared with items of the same kind: green uncommon, blue rare, purple epic, orange legendary. Common items keep the text color. In the popup and in the PDA chat.", `..._rarity_from` "Color from", `..._rarity_from_desc` "The lowest rarity that gets a color. Items below it keep the text color.", `ui_mcm_lst_llp_uncommon` "Uncommon (green)", `ui_mcm_lst_llp_rare` "Rare (blue)", `ui_mcm_lst_llp_epic` "Epic (purple)". (The menu already says "color".)

- [ ] **Step 1: Extend the mock engine** (`llp_engine.lua`): `E.items = {}` in `E.install` (`[sec] = { cost, kind, class }`); `ini_sys.section_for_each(_, fn)` walks `E.items` in sorted key order; `ini_sys.r_string_ex` also answers `class`, `kind`, and `inv_name` for sections in `E.items` (their `NAMES` entry, else the section); `ini_sys.r_float_ex(_, sec, "cost")`. Add `E.ladder(kind, n)` that fills `kind .. "_" .. i` costing `i` with class `"II_ATTCH"`, and `E.price(sec, cost, kind)`. Add `NAMES.compass = "Compass"` for later use.

- [ ] **Step 2: Write the failing tests** in `tests/loot_popups/test_colours.lua`

Fixture used by most tests: `E.ladder("med", 100)`, `E.price("bandage", 0.5, "med")` (common), `E.price("medkit", 80.5, "med")` (81 of 103 cheaper → rare), `E.price("vodka", 95.5, "med")` (97 of 103 → epic). A popup colour probe: after `E.install`, `_G.GetARGB = function(a, r, g, b) return string.format("%d,%d,%d", r, g, b) end`; after the popup shows, for each `HUD.rows[i]` rawset a `SetTextColor` that stores the colour by the row's `GetText()`, reset `HUD.acache = {}`, call `HUD:Update()`.

Tests (names and assertions):
- `popup_names_get_their_tier_colour`: pickup bandage, medkit; advance; probe → `"Medkit"` = `"98,160,232"`, `"Bandage"` = `"240,217,182"`.
- `pda_message_tints_names`: mode pda; pickup bandage ×2, medkit → `E.news[1].text == "Bandage x2, %c[255,98,160,232]Medkit%c[default]"`.
- `colour_from_epic_leaves_rare_plain`: mode pda, `rarity_from = "epic"`; pickup medkit, vodka → `"Medkit, %c[255,178,120,226]Vodka%c[default]"`. Then popup mode: show medkit (rare, blue), set MCM `rarity_from = "epic"`, `load_options()`, probe → `"Medkit"` = beige.
- `rarity_off_changes_nothing`: mode pda, `rarity = false`; pickup medkit → `"Medkit"`.
- `handed_in_quest_items_stay_plain`: popup mode; `news_manager.relocate_item(db.actor, "out", "medkit", 1)` → probe `"- Medkit"` = beige.
- `unknown_item_is_plain`: mode pda; pickup `"walkie"` (not in `E.items`) → `"Walkie-talkie"`.
- `scan_failure_leaves_everything_plain`: `ini_sys.section_for_each = function() error("boom") end`; mode pda; pickup medkit twice across two flushes → both messages plain, `H.log_contains("rarity scan")` true, and exactly one log line containing it.
- `switching_rarity_on_later_builds_the_ranking`: start mode pda, `rarity = false`; set MCM rarity true; `E.callbacks.on_option_change()`; advance past the preview (drop `E.news`); pickup medkit → tinted.
- `preview_shows_one_item_per_coloured_tier`: start popup; switch MCM mode to pda; `on_option_change()`; advance → `E.news[1].text` contains `"%c[255,126,196,98]"`, `"%c[255,98,160,232]"`, `"%c[255,178,120,226]"`, `"%c[255,238,150,54]"` and starts with `"Loot popup preview\\nBandage x3, "`.

Existing `test_mcm` tests cover the new MCM entries (defaults, texts).

- [ ] **Step 3: Run to verify they fail**

Run: `luajit tests/loot_popups/run_tests.lua`
Expected: the new tests FAIL; `test_mcm.menu_defaults_match_the_script` passes until the MCM entries exist, then must keep passing.

- [ ] **Step 4: Implement** the `Produces` list. Keep `llp_rarity` reached as a global (like `llp_core` via `local C = llp_core`).

- [ ] **Step 5: Run to verify they pass**

Run: `luajit tests/loot_popups/run_tests.lua && tools/check_all.sh`
Expected: all pass; check_all reaches the tests (pages are unchanged so far).

- [ ] **Step 6: Commit**

```bash
git add mods/loot_popups tests/loot_popups
git commit -m "Loot Popups: rarity colours in the popup and the PDA message, MCM Rarity colors / Color from, preview with one item per tier"
```

---

### Task 4: Release 1.4.0 – README, changelog, mod page, mockups

**Files:**
- Modify: `mods/loot_popups/README.md` (Version 1.4.0; a short "Rarity colours" section after "Two ways to show it"; options table row `| Rarity colours, colour from | on, uncommon |`; note that the PDA colours use the game's text colour codes)
- Modify: `mods/loot_popups/CHANGELOG.md` (top entry below)
- Modify: `README.md` (root: `**Lightweight Loot Popups** 1.4.0`, and "coloured by rarity" in its line)
- Modify: `tools/modpages/build_pages.py` (`MODS["loot_popups"]["points"]`: third point becomes `("Rarity colours", "Rare loot shows green, blue, purple or orange.")`)
- Modify: `tools/modpages/llp_sample.lua`, `tools/modpages/llp_sample.json`, `tools/modpages/render.js`
- Regenerate: `modpages/loot_popups/img/banner.png`, `mock_popup.png`, `mock_pda.png`, `modpages/loot_popups/README.md`, `index.html`, `modpages/index.html`

Changelog entry:

```markdown
## 1.4.0 – 2026-12-18 – rarity colours

- Looted items are coloured by rarity: green, blue, purple, orange.
- Rarity is the price against items of the same kind, so it works for every item and mod.
- Works in the popup and in the PDA chat message.
- New options: Rarity colors (on) and Color from (uncommon).
```

- [ ] **Step 1: Sample with colours.** In `llp_sample.lua` set stand-in prices with `E.ladder` (1000 fillers per kind so the few real items barely move the shares) and change the body to: Walkie-talkie disassembled into Resistors, Transistors, Fasteners; Bandage ×2, Scientific medkit (`medkit_scientic`), 5.45x39 BP ×60 (`ammo_545x39_ap`), Vodka, Compass (`af_compass`). Prices: Transistors 600.5 in parts (uncommon), BP 800.5 in ammo (rare), Scientific medkit 930.5 in meds (epic), Compass 990.5 in artefacts (legendary), the rest 0.5 (common). Record per popup line `rgb` (from `llp_loot_popups.rgb_for(l.tier)`, nil for plain) and the PDA text as sent. Run `luajit tools/modpages/llp_sample.lua > tools/modpages/llp_sample.json`; expected: the JSON's `pda.text` holds four `%c[255,` codes and `popup` has lines with `rgb`.

- [ ] **Step 2: Render colours.** `render.js`: `llpPopupLines` uses `rgb(${l.rgb})` when `l.rgb` is set, else `LLP_BEIGE`; `llpPdaMessage` turns `%c[255,r,g,b]…%c[default]` into coloured spans (escape the text pieces, not the spans); the popup and PDA mocknotes say prices are stand-ins. Run `tools/modpages/fetch_fonts.sh` if `tools/modpages/.fonts/` is missing, then `node tools/modpages/render.js loot_popups`. If `git status` shows `shot_popup.png` or `shot_pda.png` changed, restore them with `git checkout -- modpages/loot_popups/img/shot_*.png`. Look at `mock_popup.png` and `mock_pda.png` (Read tool) and check the four colours read well on the scene.

- [ ] **Step 3: Docs and pages.** Edit READMEs, changelog and `build_pages.py` as listed, then `python3 tools/modpages/build_pages.py`.

- [ ] **Step 4: Verify**

Run: `tools/check_all.sh`
Expected: every section `ok` and every test line ends in `0 failed`.

- [ ] **Step 5: Commit and push**

```bash
git add README.md mods/loot_popups tools/modpages modpages
git commit -m "Lightweight Loot Popups 1.4.0: rarity colours – README, changelog, mod page and coloured mockups from the addon's output"
git push -u origin claude/peaceful-ramanujan-kcjwb0
```

Publishing (`python3 tools/release.py --publish loot_popups`) waits for the owner's go-ahead and an in-game check of the PDA colour codes and the scan.
