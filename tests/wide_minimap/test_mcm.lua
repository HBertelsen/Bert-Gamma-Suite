-- Wide Minimap: the MCM menu matches the defaults, and every option has its text
local H = require("harness")
local T = {}

local function options()
	local out = {}
	for _, o in ipairs(bwm_mcm.on_mcm_load().gr) do
		if o.type ~= "line" and o.type ~= "desc" and o.type ~= "slide" then out[#out + 1] = o end
	end
	return out
end

function T.menu_defaults_match_the_geometry()
	local seen = {}
	for _, o in ipairs(options()) do
		seen[o.id] = true
		H.eq(o.def, bwm_geom.DEFAULTS[o.id], "default of " .. o.id)
		local r = bwm_geom.RANGE[o.id]
		if r then H.eq(o.min, r[1], o.id .. " min"); H.eq(o.max, r[2], o.id .. " max") end
	end
	for k in pairs(bwm_geom.DEFAULTS) do H.ok(seen[k], "option without an MCM entry: " .. k) end
end

function T.opts_fall_back_to_defaults()
	_G.ui_mcm = nil
	local o = bwm_mcm.opts()
	for k, v in pairs(bwm_geom.DEFAULTS) do H.eq(o[k], v, k) end
	_G.ui_mcm = { get = function(k) if k == "wide_minimap/width" then return 30 end end }
	H.eq(bwm_mcm.opts().width, 30)
	H.eq(bwm_mcm.opts().height, bwm_geom.DEFAULTS.height)
	_G.ui_mcm = nil
end

function T.every_option_and_list_entry_has_text()
	H.load_strings()
	H.ok(H.strings.ui_mcm_menu_wide_minimap, "menu name")
	for _, o in ipairs(bwm_mcm.on_mcm_load().gr) do
		if o.type ~= "line" then
			local id = o.text or ("ui_mcm_wide_minimap_" .. o.id)
			H.ok(H.strings[id], "text for " .. id)
		end
		for _, c in ipairs(o.content or {}) do H.ok(H.strings["ui_mcm_lst_" .. c[2]], "list entry " .. c[2]) end
	end
end

function T.strings_are_ascii()
	local f = assert(io.open(H.ROOT .. "/configs/text/eng/ui_st_bwm.xml", "rb"))
	local s = f:read("*a"); f:close()
	H.ok(not s:find("[\128-\255]"), "ASCII")
end

return T
