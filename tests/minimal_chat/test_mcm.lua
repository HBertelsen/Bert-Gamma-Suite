-- Minimal Chat: the options (bmc_mcm)
local H = require("harness")
local T = {}

local function mcm(values)
	_G.ui_mcm = values and { get = function(path) return values[path:match("^minimal_chat/(.+)$")] end } or nil
end

local function options()
	local out = {}
	for _, o in ipairs(bmc_mcm.on_mcm_load().gr) do
		if o.type ~= "desc" then out[#out + 1] = o end
	end
	return out
end

function T.defaults_without_mcm()
	mcm(nil)
	local o = bmc_mcm.opts()
	H.eq(o.enabled, true)
	H.eq(o.time, true)
	H.eq(o.size, "medium")
	H.eq(o.width, 270)
	H.eq(o.x, 0)
	H.eq(o.y, 0)
	H.eq(o.colors, false)
end

function T.the_players_choices_are_read()
	mcm({ enabled = false, time = false, size = "large", width = 320, x = 20, y = -40, colors = true })
	local o = bmc_mcm.opts()
	H.eq(o.enabled, false)
	H.eq(o.time, false)
	H.eq(o.size, "large")
	H.eq(o.width, 320)
	H.eq(o.x, 20)
	H.eq(o.y, -40)
	H.eq(o.colors, true)
end

function T.values_that_make_no_sense_become_usable()
	mcm({ size = "huge", width = 5, x = "left", y = false })
	local o = bmc_mcm.opts()
	H.eq(o.size, "medium")
	H.eq(o.width, 200, "the narrowest")
	H.eq(o.x, 0)
	H.eq(o.y, 0)
	mcm({ time = 1 })
	H.eq(bmc_mcm.opts().time, true, "the exe wants a real boolean for Show")
	for key, def in pairs(bmc_mcm.DEFAULTS) do
		if type(def) == "boolean" then
			mcm({ [key] = 1 })
			H.eq(bmc_mcm.opts()[key], true, key)
		end
	end
	mcm({ width = 5000 })
	H.eq(bmc_mcm.opts().width, 450, "the widest")
end

function T.an_error_in_mcm_gives_the_defaults()
	_G.ui_mcm = { get = function() error("mcm") end }
	H.eq(bmc_mcm.opts().width, 270)
end

function T.menu_and_defaults_match_and_have_text()
	H.ok(H.strings.ui_mcm_menu_minimal_chat, "menu name")
	H.ok(H.strings.ui_mcm_minimal_chat_title, "title")
	local seen = {}
	for _, o in ipairs(options()) do
		seen[o.id] = true
		H.eq(o.def, bmc_mcm.DEFAULTS[o.id], "default of " .. o.id)
		H.ok(H.strings["ui_mcm_minimal_chat_" .. o.id], "text for " .. o.id)
		for _, c in ipairs(o.content or {}) do
			H.ok(H.strings["ui_mcm_lst_" .. c[2]], "text for " .. c[2])
		end
	end
	for k in pairs(bmc_mcm.DEFAULTS) do H.ok(seen[k], "not in the menu: " .. k) end
end

return T
