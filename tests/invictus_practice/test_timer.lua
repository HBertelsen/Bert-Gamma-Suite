-- Invictus Practice: the run timer on the HUD and its options.
local H = require("harness")
local E = require("bip_engine")
local U = require("ui_mock")
local T = {}

local function hud() return ui_bip_timer.HUD end
local function text() return hud().clock:GetText() end
local function shown() return hud().dialog:IsShown() end

function T.setup()
	E.install()
	U.reset_requests()
end

function T.test_corners_and_nudge()
	local L = ui_bip_timer.layout
	local function at(x, y, align, ...)
		local gx, gy, ga = L(...)
		H.eq(gx, x) H.eq(gy, y) H.eq(ga, align)
	end
	at(1024 - 14 - 320, 14, "r", "top_right", 320, 22, 0, 0)
	at(14, 14, "l", "top_left", 320, 22, 0, 0)
	at(1024 - 14 - 320, 768 - 14 - 22, "r", "bottom_right", 320, 22, 0, 0)
	at(14, 768 - 14 - 22, "l", "bottom_left", 320, 22, 0, 0)
	at(352, 14, "c", "top_center", 320, 22, 0, 0)
	at(1024 - 14 - 320 - 10, 14 + 6, "r", "top_right", 320, 22, -10, 6)
	at(0, 0, "l", "top_left", 320, 22, -999, -999)
	at(1024 - 320, 768 - 22, "r", "bottom_right", 320, 22, 999, 999)
	at(1024 - 14 - 320, 14, "r", "nonsense", 320, 22)
end

function T.test_clock_on_the_hud()
	E.new_game()
	H.ok(hud() and E.hud[hud()], "drawn with the HUD")
	E.play(12200) -- the clock is at most 200 ms late
	H.eq(shown(), true)
	H.eq(text(), "0:00:12")
	H.eq(hud().clock.x, 1024 - 14 - 320, "top right")
	H.eq(hud().clock.y, 14)
	H.eq(hud().clock.align, 1, "right aligned")
	H.eq(hud().clock.color, "215,205,205,200", "muted grey")
	H.eq(hud().clock.font, "GetFontLetterica18Russian", "medium")
end

function T.test_clock_rolls_back_with_the_save()
	E.new_game()
	E.play(10000)
	local m = E.save()
	E.play(5200)
	H.eq(text(), "0:00:15")
	E.load(m)
	E.play(1200)
	H.eq(text(), "0:00:11")
end

function T.test_hidden_with_the_hud()
	E.new_game()
	E.play(1000)
	E.hud_shown = false
	E.fire("GUI_on_show", "UIInventory", "ui_inventory")
	H.eq(shown(), false, "hidden at once")
	E.hud_shown = true
	E.fire("GUI_on_hide", "UIInventory", "ui_inventory")
	H.eq(shown(), true, "back at once")
	E.hud_shown = false
	E.play(300)
	H.eq(shown(), false, "a scope or hud_draw 0")
end

function T.test_hotkey_lasts()
	E.install_mcm({ timer_key = 20 })
	E.new_game()
	E.play(1000)
	E.fire("on_key_press", 21)
	H.eq(shown(), true, "another key")
	E.fire("on_key_press", 20)
	H.eq(shown(), false)
	H.eq(E.mcm.timer, false, "kept in MCM")
	local m = E.save()
	E.load(m)
	E.play(1000)
	H.eq(shown(), false, "after a load")
	E.fire("on_key_press", 20)
	H.eq(shown(), true)
	H.eq(E.mcm.timer, true)
end

function T.test_keys_do_not_ask_mcm()
	E.install_mcm({ timer_key = 20 })
	E.new_game()
	local get, asked = ui_mcm.get, 0
	ui_mcm.get = function(...) asked = asked + 1 return get(...) end
	for _ = 1, 50 do E.fire("on_key_press", 30) end
	H.eq(asked, 0, "MCM lookups")
	-- a new hotkey works at once
	E.mcm.timer_key = 30
	E.fire("on_option_change")
	E.fire("on_key_press", 20)
	H.eq(shown(), true, "the old key")
	E.fire("on_key_press", 30)
	H.eq(shown(), false, "the new key")
end

function T.test_no_hotkey_by_default()
	E.install_mcm({})
	E.new_game()
	E.play(1000)
	E.fire("on_key_press", -1)
	H.eq(shown(), true)
end

function T.test_time_counts_while_hidden()
	E.install_mcm({ timer = false })
	E.new_game()
	E.play(8000)
	H.eq(shown(), false)
	H.eq((bip_invictus_practice.times()), 8000)
end

function T.test_options_change_the_look()
	E.install_mcm({})
	E.new_game()
	E.play(3661000, 1000)
	E.mcm = { timer_seconds = false, timer_pos = "bottom_left", timer_size = "large", timer_color = "amber",
		timer_x = 6, timer_y = -10 }
	E.fire("on_option_change")
	local c = hud().clock
	H.eq(text(), "1:01")
	H.eq(c.x, 14 + 6)
	H.eq(c.y, 768 - 14 - 30 - 10)
	H.eq(c.h, 30)
	H.eq(c.align, 0)
	H.eq(c.color, "225,235,190,110")
	H.eq(c.font, "GetFontLetterica25")
end

function T.test_text_at_most_five_times_a_second()
	E.new_game()
	E.play(1000)
	local before = hud().clock.sets
	E.play(1000, 10)
	H.ok(hud().clock.sets - before <= 1, "the text is set only when it changes")
	local calls, real = 0, bip_invictus_practice.times
	bip_invictus_practice.times = function() calls = calls + 1 return real() end
	E.play(1000, 10)
	H.ok(calls <= 5, "looked at " .. calls .. " times in a second")
end

function T.test_removed_with_the_level()
	E.new_game()
	local w = hud()
	H.ok(w, "there was one")
	E.leave()
	H.eq(hud(), nil)
	H.eq(E.hud[w], nil, "off the HUD")
	H.ok(not H.log_contains("!BIP "), "nothing went wrong")
end

function T.test_without_mcm()
	E.new_game()
	E.play(1000)
	H.eq(shown(), true)
	E.fire("on_key_press", 20)
	E.fire("on_option_change")
	H.eq(shown(), true)
	H.ok(not H.log_contains("!BIP "), "nothing went wrong")
end

function T.test_broken_mcm_reads_as_defaults()
	rawset(_G, "ui_mcm", { get = function() error("mcm") end, set = function() error("mcm") end })
	E.new_game()
	E.play(1000)
	H.eq(shown(), true)
	ui_bip_timer.toggle()
	H.eq(shown(), false, "the key still works in this session")
end

local function menu_options()
	local out = {}
	for _, o in ipairs(bip_mcm.on_mcm_load().gr) do
		if o.def ~= nil then out[o.id] = o end
	end
	return out
end

function T.test_mcm_menu_matches_the_defaults()
	local menu = bip_mcm.on_mcm_load()
	H.eq(menu.id, "invictus_practice")
	H.eq(menu.sh, true)
	local opts = menu_options()
	local n = 0
	for k, v in pairs(bip_mcm.DEFAULTS) do
		n = n + 1
		H.ok(opts[k], "in the menu: " .. k)
		H.eq(opts[k].def, v, k)
	end
	for k in pairs(opts) do H.ok(bip_mcm.DEFAULTS[k] ~= nil, "has a default: " .. k) end
	H.eq(n, 8)
	-- every choice in a list is one the timer knows
	for _, c in ipairs(opts.timer_size.content) do H.ok(ui_bip_timer.SIZES[c[1]], c[1]) end
	for _, c in ipairs(opts.timer_color.content) do H.ok(ui_bip_timer.COLORS[c[1]], c[1]) end
	H.eq(#opts.timer_pos.content, 5)
end

function T.test_every_option_has_a_text()
	H.ok(H.strings["ui_mcm_menu_invictus_practice"], "the menu's name")
	for _, o in ipairs(bip_mcm.on_mcm_load().gr) do
		local id = o.text or ("ui_mcm_invictus_practice_" .. o.id)
		H.ok(H.strings[id], id)
		for _, c in ipairs(o.content or {}) do H.ok(H.strings["ui_mcm_lst_" .. c[2]], c[2]) end
	end
end

function T.test_xml_nodes_exist()
	E.new_game()
	local asked = 0
	for _, r in ipairs(U.requested) do if r.path:find("^timer") then asked = asked + 1 end end
	H.eq(asked, 2)
	local missing = U.missing_nodes("ui_bip_invictus_practice.xml", E.XML)
	H.eq(#missing, 0, "missing nodes: " .. table.concat(missing, ", "))
end

return T
