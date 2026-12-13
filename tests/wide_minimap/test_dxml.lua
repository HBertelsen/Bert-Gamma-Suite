-- Wide Minimap: the zone_map patch, run through modded exes' real DXML
local H = require("harness")
local M = require("mock_engine")
local D = require("dxml_env")
local T = {}

local here = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."

local function fixture(name)
	local f = assert(io.open(here .. "/fixtures/" .. name, "r"))
	local s = f:read("*a")
	f:close()
	return s
end

local function boot(mcm, W, Hs)
	H.unload_all()
	M.install({})
	_G.ui_mcm = mcm and { get = function(k) return mcm[(k:gsub("^wide_minimap/", ""))] end } or nil
	_G.device = function() return { width = W or 1920, height = Hs or 1080 } end
	return D.load({ "modxml_bwm_minimap" })
end

local function node(xml, name)
	return xml:match("<" .. name .. "[ >/].-</" .. name .. ">") or xml:match("<" .. name .. "[^>]*/>")
end

local function tag(xml, name)
	return xml:match("<" .. name .. "[ >][^>]*>") or xml:match("<" .. name .. "[^>]*/>")
end

local function attr(block, name)
	return tonumber((block or ""):match("[ \t]" .. name .. '="([%d%.%-]+)"'))
end

local function near(a, b, msg)
	if not a or math.abs(a - b) > 0.0002 then error((msg or "") .. ": expected " .. b .. " got " .. tostring(a), 2) end
end

local function skip()
	print("  (skipped: " .. D.MONOLITH .. " not available)")
end

local SIZES = { clock = { w = 39, h = 16 }, counter = { w = 18, h = 17 } }

function T.minimalist_file_becomes_a_rectangle()
	local read = boot()
	if not read then return skip() end
	local out = read([[ui\zone_map_16.xml]], fixture("zone_map_minimalist.xml"))
	local L = bwm_geom.layout(bwm_geom.DEFAULTS, 1920, 1080, SIZES)
	local f = tag(out, "level_frame")
	H.contains(f, 'rounded="0"')
	H.contains(f, 'ratio_mode="1"')
	H.contains(f, 'rotate="1"')
	H.contains(f, 'alignment="c"')
	H.eq(attr(f, "a"), 204)
	near(attr(f, "x"), L.frame.x, "x"); near(attr(f, "y"), L.frame.y, "y")
	near(attr(f, "width"), L.frame.w, "width"); near(attr(f, "height"), L.frame.h, "height")
	local bg = node(out, "background")
	H.not_contains(bg, "<texture", "no square frame behind a rectangle")
	near(attr(bg, "width"), L.bg, "bg width"); near(attr(bg, "height"), L.bg, "bg height")
	local c = tag(out, "compass")
	near(attr(c, "x"), L.compass.x, "compass x"); near(attr(c, "width"), L.compass.w, "compass w")
	near(attr(tag(out, "clock_wnd"), "x"), L.clock.x, "clock x")
	H.contains(node(out, "center"), "ui\\squaredov\\player", "the player marker stays")
	H.eq(H.log_contains("!BWM"), false, table.concat(H.log, " | "))
end

function T.vanilla_round_file_is_squared()
	local read = boot()
	if not read then return skip() end
	local out = read([[UI/zone_map.xml]], fixture("zone_map_vanilla.xml"))
	H.contains(tag(out, "level_frame"), 'rounded="0"')
	H.not_contains(tag(out, "level_frame"), 'rounded="1"')
end

function T.missing_children_are_skipped()
	local read = boot()
	if not read then return skip() end
	local out = read([[ui\zone_map_21.xml]], fixture("zone_map_bare.xml"))
	H.contains(tag(out, "level_frame"), 'ratio_mode="1"')
	H.eq(H.log_contains("!BWM"), false, table.concat(H.log, " | "))
end

function T.other_files_untouched()
	local read = boot()
	if not read then return skip() end
	local src = fixture("zone_map_vanilla.xml")
	local out = read([[ui\zone_map_pda.xml]], src)
	H.contains(tag(out, "level_frame"), 'rounded="1"', "not a HUD minimap file")
end

function T.disabled_leaves_file_as_is()
	local read = boot({ enabled = false })
	if not read then return skip() end
	local out = read([[ui\zone_map_16.xml]], fixture("zone_map_minimalist.xml"))
	H.not_contains(tag(out, "level_frame"), "ratio_mode")
	H.contains(node(out, "background"), "ui\\squaredov\\minimap")
end

function T.options_reach_the_file()
	local read = boot({ width = 30, height = 20, opacity = 50, position = "center", north_up = true, compass = false }, 2560, 1440)
	if not read then return skip() end
	local out = read([[ui\zone_map_16.xml]], fixture("zone_map_minimalist.xml"))
	local o = { width = 30, height = 20, opacity = 50, position = "center", north_up = true, compass = false }
	local L = bwm_geom.layout(o, 2560, 1440, SIZES)
	local f = tag(out, "level_frame")
	H.contains(f, 'rotate="0"')
	H.eq(attr(f, "a"), 128)
	near(attr(f, "x"), L.frame.x, "centred x")
	near(attr(f, "width"), L.frame.w, "width")
	H.eq(attr(tag(out, "compass"), "width"), 0)
	H.eq(attr(tag(out, "compass"), "height"), 0)
end

return T
