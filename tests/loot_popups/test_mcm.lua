-- Lightweight Loot Popups: the MCM menu matches the script's defaults and
-- every option and list entry has its text.
local H = require("harness")
local E = require("llp_engine")
local T = {}

local function menu()
	return llp_loot_popups_mcm.on_mcm_load()
end

local function options()
	local out = {}
	for _, o in ipairs(menu().gr) do
		if o.type ~= "line" and o.type ~= "desc" then out[#out + 1] = o end
	end
	return out
end

function T.menu_defaults_match_the_script()
	E.install()
	_G.ui_mcm = nil -- no MCM: the script's own defaults
	llp_loot_popups.load_options()
	local opt = llp_loot_popups.opt
	local in_menu = {}
	for _, o in ipairs(options()) do
		in_menu[o.id] = true
		H.eq(opt[o.id], o.def, "default of " .. o.id)
	end
	for k in pairs(opt) do
		H.ok(in_menu[k], "option without an MCM entry: " .. k)
	end
end

function T.mode_option_offers_popup_and_pda()
	local mode
	for _, o in ipairs(options()) do if o.id == "mode" then mode = o end end
	H.ok(mode, "mode option")
	H.eq(mode.type, "list")
	H.eq(mode.def, "popup", "the addon looks as before until the player picks PDA chat")
	H.eq(mode.content[1][1], "popup")
	H.eq(mode.content[2][1], "pda")
end

function T.every_option_and_list_entry_has_text()
	H.load_strings()
	H.ok(H.strings.ui_mcm_menu_llp_loot_popups, "menu name")
	for _, o in ipairs(options()) do
		H.ok(H.strings["ui_mcm_llp_loot_popups_" .. o.id], "text for option " .. o.id)
		for _, c in ipairs(o.content or {}) do
			H.ok(H.strings["ui_mcm_lst_" .. c[2]], "text for list entry " .. c[2])
		end
	end
end

function T.new_strings_are_plain_ascii()
	for _, f in ipairs({ "ui_mcm_llp_loot_popups.xml", "st_llp_loot_popups.xml" }) do
		local h = assert(io.open(H.ROOT .. "/configs/text/eng/" .. f, "rb"))
		local data = h:read("*a")
		h:close()
		H.ok(not data:find("[\128-\255]"), f .. " is ASCII")
	end
end

return T
