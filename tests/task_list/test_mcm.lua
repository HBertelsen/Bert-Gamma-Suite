-- Task List: the MCM menu matches the defaults, and every option has its text
local H = require("harness")
local T = {}

local function options()
	local out = {}
	for _, o in ipairs(btl_mcm.on_mcm_load().gr) do
		if o.type ~= "line" and o.type ~= "desc" then out[#out + 1] = o end
	end
	return out
end

function T.menu_defaults_match_the_core()
	local seen = {}
	for _, o in ipairs(options()) do
		seen[o.id] = true
		H.eq(o.def, btl_core.DEFAULTS[o.id], "default of " .. o.id)
		local r = btl_core.RANGE[o.id]
		if r then H.eq(o.min, r[1], o.id .. " min"); H.eq(o.max, r[2], o.id .. " max") end
	end
	for k in pairs(btl_core.DEFAULTS) do H.ok(seen[k], "option without an MCM entry: " .. k) end
end

function T.opts_fall_back_to_defaults()
	_G.ui_mcm = nil
	local o = btl_mcm.opts()
	for k, v in pairs(btl_core.DEFAULTS) do H.eq(o[k], v, k) end
	_G.ui_mcm = { get = function(k) if k == "task_list/lines" then return 6 end end }
	H.eq(btl_mcm.opts().lines, 6)
	H.eq(btl_mcm.opts().size, btl_core.DEFAULTS.size)
	_G.ui_mcm = nil
end

function T.every_option_and_list_entry_has_text()
	H.load_strings()
	H.ok(H.strings.ui_mcm_menu_task_list, "menu name")
	for _, o in ipairs(btl_mcm.on_mcm_load().gr) do
		if o.type ~= "line" then
			local id = o.text or ("ui_mcm_task_list_" .. o.id)
			H.ok(H.strings[id], "text for " .. id)
		end
		for _, c in ipairs(o.content or {}) do H.ok(H.strings["ui_mcm_lst_" .. c[2]], "list entry " .. c[2]) end
	end
end

function T.size_list_has_every_size()
	for _, o in ipairs(options()) do
		if o.id == "size" then
			local n = 0
			for _, c in ipairs(o.content) do n = n + 1; H.ok(btl_core.SIZES[c[1]], "size " .. c[1]) end
			H.eq(n, 3)
		end
	end
end

function T.strings_are_ascii()
	local f = assert(io.open(H.ROOT .. "/configs/text/eng/ui_st_btl.xml", "rb"))
	local s = f:read("*a"); f:close()
	H.ok(not s:find("[\128-\255]"), "ASCII")
end

return T
