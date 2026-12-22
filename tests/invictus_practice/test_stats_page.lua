-- Invictus Practice: the page in the PDA.
local H = require("harness")
local E = require("bip_engine")
local U = require("ui_mock")
local T = {}

local LABELS = { "Run time", "Real play time", "Replayed", "Deaths", "Quickloads", "Best streak" }

local function values_are(page, ...)
	local want = { ... }
	H.eq(#page.rows, #want)
	for i, v in ipairs(want) do
		H.eq(page.rows[i].label:GetText(), LABELS[i])
		H.eq(page.rows[i].value:GetText(), v, LABELS[i])
	end
end

function T.setup()
	E.install()
	U.reset_requests()
end

function T.test_tab_waits_for_the_game_ui()
	-- E.install has run on_game_start: no PDA yet
	H.eq(#E.tabs, 0)
	E.new_game()
	H.eq(#E.tabs, 1)
	H.eq(E.tabs[1].caption, "st_bip_pda_tab")
	H.eq(H.strings["st_bip_pda_tab"], "Practice")
	E.fire("actor_on_first_update", {}, 0)
	H.eq(#E.tabs, 1, "never two")
	H.ok(not H.log_contains("!BIP "), "nothing went wrong")
end

function T.test_page_shows_the_six_numbers()
	E.new_game()
	E.play(60000)
	local m = E.save()
	E.play(20000)
	E.load(m)
	E.play(1000)
	E.die()
	E.load(m)
	values_are(E.open_tab(), "0:01:00", "0:01:21", "0:00:21", "1", "1", "0:01:20")
end

function T.test_the_times_add_up_as_shown()
	E.new_game()
	E.play(1700)
	local m = E.save()
	E.play(800)
	E.load(m)
	-- 1.7 s and 2.5 s, 0.8 s apart: the page says 0:01, 0:02 and so 0:01
	values_are(E.open_tab(), "0:00:01", "0:00:02", "0:00:01", "0", "1", "0:00:02")
end

function T.test_a_new_run_is_all_zero()
	E.new_game()
	values_are(E.open_tab(), "0:00:00", "0:00:00", "0:00:00", "0", "0", "0:00:00")
end

function T.test_page_is_live()
	E.new_game()
	local page = E.open_tab()
	E.play(5200)
	values_are(page, "0:00:05", "0:00:05", "0:00:00", "0", "0", "0:00:05")
end

function T.test_page_is_fresh_when_opened_again()
	E.new_game()
	local page = E.open_tab()
	E.close_pda()
	E.play(9000)
	H.eq(E.open_tab(), page, "the same window")
	values_are(page, "0:00:09", "0:00:09", "0:00:00", "0", "0", "0:00:09")
end

function T.test_text_is_set_only_when_it_changes()
	E.new_game()
	local page = E.open_tab()
	E.play(3000, 10)
	H.ok(page.rows[1].value.sets <= 5, "run time")
	H.eq(page.rows[4].value.sets, 1, "deaths")
end

-- the engine's PDA outlives a load on the same level and points at the page Lua freed
function T.test_loads_after_the_page_was_used()
	E.new_game()
	local m = E.save()
	E.open_tab()
	E.close_pda()
	for i = 1, 4 do
		E.load(m)
		H.eq(#E.tabs, 1, "load " .. i)
	end
	H.eq(E.crashed, nil)
	E.pda:open()
	values_are(E.pda.active, "0:00:00", "0:00:00", "0:00:00", "0", "4", "0:00:00")
	H.ok(not H.log_contains("!BIP "), "nothing went wrong")
end

function T.test_another_tab_is_left_alone()
	E.new_game()
	E.pda:open("eptTasks")
	local other = E.pda.active
	E.fire("actor_on_net_destroy", {})
	H.eq(E.pda.active, other)
end

function T.test_leaving_without_a_game_ui()
	E.new_game()
	E.open_tab()
	E.in_game = false -- the engine's UI is gone before the actor
	E.fire("actor_on_net_destroy", {})
	H.eq(E.crashed, nil)
end

function T.test_without_dynamic_tabs()
	for _, tabs in ipairs({ false, {} }) do
		E.install()
		rawset(_G, "pda_dynamic_tabs", tabs or nil)
		E.new_game()
		E.play(1000)
		H.eq((bip_invictus_practice.times()), 1000)
	end
	-- exes without CUITabControl.AddTab have the script at most as a leftover
	E.install()
	_G.CUITabControl = {}
	E.new_game()
	H.eq(#E.tabs, 0)
	H.ok(not H.log_contains("!BIP "), "nothing went wrong")
end

function T.test_a_broken_page_does_not_stop_the_pda()
	E.new_game()
	_G.CScriptXmlInit = function() error("no layout") end
	H.eq(E.tabs[1].get_ui(), nil, "the PDA keeps what it showed")
	H.ok(H.log_contains("!BIP "), "logged")
end

function T.test_xml_nodes_exist()
	E.new_game()
	E.open_tab()
	local asked = 0
	for _, r in ipairs(U.requested) do if r.path:find("^page") then asked = asked + 1 end end
	H.ok(asked >= 6)
	local missing = U.missing_nodes("ui_bip_invictus_practice.xml", E.XML)
	H.eq(#missing, 0, "missing nodes: " .. table.concat(missing, ", "))
end

-- the PDA draws its own caption and tabs down to y = 84 (pda_16.xml: tab y 57, height 27)
function T.test_nothing_is_drawn_over_the_tabs()
	E.new_game()
	local page = E.open_tab()
	local at = E.node("page")
	H.ok(at.y + E.node("page:title").y >= 84, "the title")
	for i, r in ipairs(page.rows) do H.ok(at.y + r.cell.y >= 84, "cell " .. i) end
	for _, l in ipairs(E.lines("page:grid")) do H.ok(at.y + l.y >= 84, "the lines") end
end

-- the PDA's background texture exists only as corners, edges and a middle: InitStatic shows nothing
function T.test_the_backgrounds_are_frames()
	E.new_game()
	E.open_tab()
	local kind = {}
	for _, r in ipairs(U.requested) do kind[r.path] = r.kind end
	for _, n in ipairs({ "page:head", "page:body", "page:grid" }) do H.eq(kind[n], "InitFrame", n) end
end

function T.test_every_number_has_a_cell()
	E.new_game()
	local page = E.open_tab()
	for i, r in ipairs(page.rows) do
		for _, k in ipairs({ "label", "value" }) do
			local w = r[k]
			H.eq(w.parent, r.cell, k .. " " .. i)
			H.eq(w.x, 0)
			H.eq(w.w, r.cell.w, "as wide as the cell, so it is centred")
		end
		H.ok(r.value.y >= r.label.y + r.label.h, "the number is under its label")
		local above, below = r.label.y, r.cell.h - r.value.y - r.value.h
		H.ok(above >= 0 and math.abs(above - below) <= 2, "in the middle of the cell")
	end
end

-- the owner wants the numbers alone: a label and a number per cell, no sentence
function T.test_nothing_but_labels_and_numbers()
	E.new_game()
	local page = E.open_tab()
	local n = 0
	for _, w in ipairs(E.made) do
		for _, r in ipairs(page.rows) do if w.parent == r.cell then n = n + 1 end end
	end
	H.eq(n, 2 * #page.rows)
end

---------------------------------------------------------------------------
-- the death log
---------------------------------------------------------------------------

local function lines_of(page)
	local t = {}
	for i, row in ipairs(page.log.items) do
		local texts = {}
		for _, w in ipairs(E.made) do if w.parent == row then table.insert(texts, w:GetText()) end end
		t[i] = table.concat(texts, " | ")
	end
	return t
end

local function die_twice()
	E.new_game()
	E.play(60000)
	local m = E.save()
	E.hit("fire_wound", E.npc("bandit"))
	E.die()
	E.load(m)
	E.level = "l02_garbage"
	E.play(5000)
	E.hit("strike")
	E.die()
	E.load(m)
end

function T.test_the_log_has_the_newest_death_first()
	die_twice()
	local page = E.open_tab()
	local lines = lines_of(page)
	H.eq(#lines, 2)
	H.eq(lines[1], "0:01:05 | Garbage | Fall")
	H.eq(lines[2], "0:01:00 | Cordon | Bandit")
	H.eq(page.log_title:GetText(), "Deaths")
	H.eq(page.log_title:IsShown(), true)
end

function T.test_no_deaths_no_heading()
	E.new_game()
	local page = E.open_tab()
	H.eq(#page.log.items, 0)
	H.eq(page.log_title:IsShown(), false)
end

function T.test_the_log_is_built_once()
	die_twice()
	local page = E.open_tab()
	local n = #E.made
	E.play(3000)
	E.close_pda()
	E.open_tab()
	H.eq(#E.made, n, "no new windows")
	H.eq(#page.log.items, 2)
	-- a death after which the player lives on, thanks to a mod in the same late tier
	E.die()
	E.alive = true
	E.play(1000)
	H.eq(#page.log.items, 3)
end

function T.test_the_log_stands_under_the_numbers()
	die_twice()
	local page = E.open_tab()
	local grid, title, log = E.node("page:grid"), E.node("page:log_title"), E.node("page:log")
	H.ok(title.y >= grid.y + grid.h and log.y >= title.y + title.h)
	H.eq(title.x, log.x, "the heading is over the whole list, not one column")
	H.eq(title.w, log.w)
	local entry = E.node("page:entry")
	H.ok(entry.w <= log.w and entry.h > 0)
	-- the columns stand under the grid's
	local x = {}
	for _, n in ipairs({ "when", "where", "by" }) do
		local b = E.node("page:" .. n)
		H.ok(b.h <= entry.h and b.x + b.w <= entry.w, n)
		table.insert(x, log.x + b.x)
	end
	H.eq(x[2] - x[1], page.rows[2].cell.x - page.rows[1].cell.x)
	H.eq(x[3] - x[2], page.rows[3].cell.x - page.rows[2].cell.x)
end

function T.test_the_lines_fit_the_cells()
	E.new_game()
	local page = E.open_tab()
	local lines = E.lines("page:grid")
	local function covered(x, y, w, h)
		for _, l in ipairs(lines) do
			if w > 1 and l.w > 1 and l.y == y and l.x <= x and l.x + l.w >= x + w then return true end
			if h > 1 and l.h > 1 and l.x == x and l.y <= y + 1 and l.y + l.h >= y + h then return true end
		end
	end
	for i, r in ipairs(page.rows) do
		local c = r.cell
		H.ok(covered(c.x, c.y, c.w, 1), "top " .. i)
		H.ok(covered(c.x, c.y + c.h, c.w, 1), "bottom " .. i)
		H.ok(covered(c.x, c.y, 1, c.h), "left " .. i)
		H.ok(covered(c.x + c.w, c.y, 1, c.h), "right " .. i)
	end
end

function T.test_the_page_fits_the_screen()
	E.new_game()
	E.open_tab()
	local at, body = E.node("page"), E.node("page:body")
	for _, n in ipairs({ "page:head", "page:body", "page:title", "page:grid", "page:log_title", "page:log" }) do
		local b = E.node(n)
		H.ok(at.x + b.x >= 28 and at.x + b.x + b.w <= 792 and at.y + b.y + b.h <= 708, n)
	end
	for i, r in ipairs(E.pda.active.rows) do
		local c = r.cell
		H.ok(c.x >= body.x and c.y >= body.y and c.x + c.w <= body.x + body.w and c.y + c.h <= body.y + body.h, "cell " .. i)
	end
end

return T
