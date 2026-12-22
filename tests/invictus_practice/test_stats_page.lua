-- Invictus Practice: the page in the PDA.
local H = require("harness")
local E = require("bip_engine")
local U = require("ui_mock")
local T = {}

local LABELS = { "Run time", "Real play time", "Replayed", "Deaths", "Quickloads" }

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

function T.test_page_shows_the_five_numbers()
	E.new_game()
	E.play(60000)
	local m = E.save()
	E.play(20000)
	E.load(m)
	E.play(1000)
	E.die()
	E.load(m)
	values_are(E.open_tab(), "0:01:00", "0:01:21", "0:00:21", "1", "1")
end

function T.test_the_times_add_up_as_shown()
	E.new_game()
	E.play(1700)
	local m = E.save()
	E.play(800)
	E.load(m)
	-- 1.7 s and 2.5 s, 0.8 s apart: the page says 0:01, 0:02 and so 0:01
	values_are(E.open_tab(), "0:00:01", "0:00:02", "0:00:01", "0", "1")
end

function T.test_a_new_run_is_all_zero()
	E.new_game()
	values_are(E.open_tab(), "0:00:00", "0:00:00", "0:00:00", "0", "0")
end

function T.test_page_is_live()
	E.new_game()
	local page = E.open_tab()
	E.play(5200)
	values_are(page, "0:00:05", "0:00:05", "0:00:00", "0", "0")
end

function T.test_page_is_fresh_when_opened_again()
	E.new_game()
	local page = E.open_tab()
	E.close_pda()
	E.play(9000)
	H.eq(E.open_tab(), page, "the same window")
	values_are(page, "0:00:09", "0:00:09", "0:00:00", "0", "0")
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
	values_are(E.pda.active, "0:00:00", "0:00:00", "0:00:00", "0", "4")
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
	H.ok(asked >= 5)
	local missing = U.missing_nodes("ui_bip_invictus_practice.xml", E.XML)
	H.eq(#missing, 0, "missing nodes: " .. table.concat(missing, ", "))
end

function T.test_rows_do_not_overlap()
	E.new_game()
	local page = E.open_tab()
	local frame = E.node("page")
	local title = E.node("page:title")
	local last = title.y + title.h
	for i, r in ipairs(page.rows) do
		H.ok(r.label.y >= last, "row " .. i .. " is under the one before")
		H.eq(r.value.y, r.label.y, "on one line")
		H.ok(r.value.x >= r.label.x + r.label.w, "the number is right of the label")
		last = r.label.y + r.label.h
	end
	H.ok(last <= frame.h, "inside the page")
	H.ok(page.rows[4].label.y - page.rows[3].label.y > page.rows[3].label.y - page.rows[2].label.y,
		"a gap between the times and the counts")
	H.ok(frame.x + frame.w <= 819 and frame.y + frame.h <= 768, "inside the PDA's screen")
end

return T
