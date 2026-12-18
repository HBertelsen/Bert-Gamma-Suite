-- Real text for the Lightweight Loot Popups mod page: runs the addon in the test engine
-- (tests/loot_popups/llp_engine.lua) through one looted body and records what it shows,
-- in PDA chat mode (the message the game gets) and in popup mode (the lines, in order).
-- Usage: luajit tools/modpages/llp_sample.lua > tools/modpages/llp_sample.json
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../../tests/loot_popups/?.lua;" .. this_dir .. "/../../tests/lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("loot_popups")
H.install_base()
local E = require("llp_engine")

local NAMES = {
	bandage = "Bandage", vodka = "Vodka",
	medkit_scientic = "Scientific medkit", ammo_545x39_ap = "5.45x39 BP", af_compass = "Compass",
	walkie = "Walkie-talkie",
	prt_i_resistors = "Resistors", prt_i_transistors = "Transistors", prt_i_fasteners = "Fasteners",
}

local function setup()
	H.unload_all() -- fresh copies of the scripts, so their hooks go on the new mocks
	H.install_base()
	E.install()
	ui_item.get_sec_name = function(sec) return NAMES[sec] or sec end
	ini_sys.section_exist = function(_, sec) return NAMES[sec] ~= nil end
	IsAmmo = function(o) return o:section():find("^ammo_") ~= nil end
	-- Stand-in prices: 1000 fillers per kind, so the few real items barely move the shares.
	-- The ranking is built at the first update, so this comes before E.start.
	for _, kind in ipairs({ "parts", "ammo", "meds", "drink", "artefacts", "misc" }) do E.ladder(kind, 1000) end
	E.price("walkie", 0.5, "misc")
	E.price("prt_i_resistors", 0.5, "parts")
	E.price("prt_i_transistors", 600.5, "parts") -- uncommon
	E.price("prt_i_fasteners", 0.5, "parts")
	E.price("bandage", 0.5, "meds") -- common
	E.price("medkit_scientic", 930.5, "meds") -- epic
	E.price("ammo_545x39_ap", 800.5, "ammo") -- rare
	E.price("vodka", 0.5, "drink")
	E.price("af_compass", 990.5, "artefacts") -- legendary
end

-- One body, looted in the loot window: a walkie-talkie Autolooter takes apart,
-- then the rest by hand.
local function loot_body()
	E.open_loot_window()
	item_parts.func_disassembly(E.item("walkie")) -- what the game calls first
	item_parts.create_disassemble_list({ "prt_i_resistors", "prt_i_transistors", "prt_i_fasteners" })
	actor_menu.set_item_news(nil, "weapon", "st_dis_text_7", "Walkie-talkie")
	E.take("prt_i_resistors")
	E.take("prt_i_transistors")
	E.take("prt_i_fasteners")
	E.advance(400)
	E.take("bandage")
	E.take("bandage")
	E.take("medkit_scientic")
	local ammo = E.item("ammo_545x39_ap")
	ammo.ammo_get_count = function() return 60 end
	E.callbacks.actor_on_item_take(ammo)
	E.take("vodka")
	E.take("af_compass")
	E.advance(400)
	E.close_loot_window()
	E.advance(400)
end

local out = {}

-- PDA chat mode: the message exactly as the addon hands it to the game
setup()
E.start({ mode = "pda" })
loot_body()
assert(#E.news == 1, "one PDA message")
out.pda = E.news[1]

-- Popup mode: every line the popup shows for the same body, top to bottom
setup()
E.start({ mode = "popup", max_lines = 9 })
local shown = {}
local C = llp_core
local orig_lines = C.lines
C.lines = function(S, up, now)
	local ls = orig_lines(S, up, now)
	if #ls >= #shown then
		shown = {}
		for i, l in ipairs(ls) do local c = llp_loot_popups.rgb_for(l.tier)
			shown[i] = { text = l.text, part = l.part and true or false, sec = l.sec,
				rgb = c and (c[1] .. "," .. c[2] .. "," .. c[3]) or nil } end
	end
	return ls
end
loot_body()
-- the popup reveals one line at a time; let it finish
for _ = 1, 40 do
	E.advance(60)
	if llp_loot_popups.HUD then llp_loot_popups.HUD:Update() end
end
out.popup = shown

local function json(v)
	local t = type(v)
	if t == "table" then
		if #v > 0 or next(v) == nil then
			local a = {}
			for i, x in ipairs(v) do a[i] = json(x) end
			return "[" .. table.concat(a, ",") .. "]"
		end
		local keys = {}
		for k in pairs(v) do keys[#keys + 1] = k end
		table.sort(keys)
		local a = {}
		for _, k in ipairs(keys) do a[#a + 1] = json(tostring(k)) .. ":" .. json(v[k]) end
		return "{" .. table.concat(a, ",") .. "}"
	elseif t == "string" then
		return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
	end
	return tostring(v)
end
print(json(out))
