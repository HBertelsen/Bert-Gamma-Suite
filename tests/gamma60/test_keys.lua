-- GAMMA 60%: a fake engine bind table that behaves like xr_level_controller (CCC_Bind frees
-- the key from other actions), a fake MCM store, and the addon on top.
local H = require("harness")
local T = {}

local DIK = {
	DIK_A = 30, DIK_B = 48, DIK_C = 46, DIK_F = 33, DIK_L = 38, DIK_Z = 44, DIK_X = 45, DIK_Q = 16,
	DIK_1 = 2, DIK_COMMA = 51, DIK_PERIOD = 52, DIK_SLASH = 53, DIK_SEMICOLON = 39,
	DIK_APOSTROPHE = 40, DIK_BACKSLASH = 43, DIK_LBRACKET = 26, DIK_RBRACKET = 27,
	DIK_MINUS = 12, DIK_EQUALS = 13, DIK_NUMPAD1 = 79, DIK_NUMPAD2 = 80, DIK_NUMPAD3 = 81,
	DIK_NUMPAD4 = 75, DIK_NUMPAD5 = 76, DIK_NUMPADENTER = 156, DIK_LEFT = 203, DIK_RIGHT = 205,
	DIK_UP = 200, DIK_DOWN = 208, DIK_F1 = 59, MOUSE_1 = 337, MOUSE_2 = 338, MOUSE_3 = 339,
	MOUSE_4 = 340, MOUSE_5 = 341,
}
local NAME_TO_DIK = {}
for k, v in pairs(DIK) do
	if k:find("^DIK_") then NAME_TO_DIK["k" .. k:sub(5)] = v else NAME_TO_DIK["mouse" .. k:sub(7)] = v end
end

local E -- engine state

local function engine(binds)
	E = { binds = {}, commands = {}, saved = 0, mcm = {}, news = {}, option_changes = 0 }
	for a, d in pairs(binds) do E.binds[a] = d end
	_G.DIK_keys = DIK
	_G.key_bindings = {}
	for i = 1, 25 do key_bindings["kCUSTOM" .. i] = 1000 + i end
	key_bindings.kWPN_FIRE = 5
	local id_to_name = { [5] = "wpn_fire" }
	for i = 1, 25 do id_to_name[1000 + i] = "custom" .. i end
	local name_to_id = {}
	for id, n in pairs(id_to_name) do name_to_id[n] = id end
	_G.bind_to_dik = function(id) return E.binds[id_to_name[id]] or 0 end
	_G.dik_to_bind = function(dik)
		for n, d in pairs(E.binds) do if d == dik then return name_to_id[n] end end
		return 99 -- kNOTBINDED
	end
	_G.exec_console_cmd = function(cmd)
		table.insert(E.commands, cmd)
		local action, key = cmd:match("^bind (%S+) (%S+)$")
		if action then
			local d = NAME_TO_DIK[key]
			for n, x in pairs(E.binds) do if x == d and n ~= action then E.binds[n] = nil end end
			E.binds[action] = d
		elseif cmd == "cfg_save" then
			E.saved = E.saved + 1
		end
	end
	_G.ui_mcm = {
		get = function(path) return E.mcm[path] end,
		set = function(path, v) E.mcm[path] = v end,
	}
	_G.SendScriptCallback = function(name, ...)
		if name == "on_option_change" then E.option_changes = E.option_changes + 1 end
	end
	_G.RegisterScriptCallback = function() end
	_G.db = { actor = { give_game_news = function(self, ...) table.insert(E.news, { ... }) end } }
end

-- G.A.M.M.A.'s defaults (appdata/user.ltx) plus the user's own side buttons
local function gamma()
	return {
		custom1 = DIK.DIK_NUMPAD1, custom2 = DIK.DIK_NUMPAD2, custom3 = DIK.DIK_NUMPAD3,
		custom4 = DIK.DIK_NUMPAD4, custom5 = DIK.DIK_NUMPAD5, custom6 = DIK.DIK_NUMPADENTER,
		custom24 = DIK.MOUSE_3, custom18 = DIK.DIK_C, wpn_fire = DIK.MOUSE_1,
	}
end

local function wheel_and_furniture()
	E.mcm["haru_quick_action_wheel_mcm/controls/keybind"] = DIK.DIK_B
	E.mcm["aol_hf/bind_left"] = DIK.DIK_LEFT
	E.mcm["aol_hf/bind_right"] = DIK.DIK_RIGHT
	E.mcm["aol_hf/bind_up"] = DIK.DIK_UP
	E.mcm["aol_hf/bind_down"] = DIK.DIK_DOWN
end

function T.apply_moves_everything_off_missing_keys()
	engine(gamma())
	wheel_and_furniture()
	local r = b60_keys.apply()
	H.eq(E.binds.custom1, DIK.DIK_COMMA)
	H.eq(E.binds.custom2, DIK.DIK_PERIOD)
	H.eq(E.binds.custom3, DIK.DIK_SLASH)
	H.eq(E.binds.custom4, DIK.DIK_SEMICOLON)
	H.eq(E.binds.custom5, DIK.DIK_APOSTROPHE)
	H.eq(E.binds.custom6, DIK.DIK_BACKSLASH)
	H.eq(E.binds.custom24, DIK.DIK_Z, "quick melee off the middle button")
	H.eq(E.mcm["haru_quick_action_wheel_mcm/controls/keybind"], DIK.MOUSE_3, "wheel on the middle button")
	H.eq(E.mcm["aol_hf/bind_left"], DIK.DIK_LBRACKET)
	H.eq(E.mcm["aol_hf/bind_right"], DIK.DIK_RBRACKET)
	H.eq(E.mcm["aol_hf/bind_up"], DIK.DIK_EQUALS)
	H.eq(E.mcm["aol_hf/bind_down"], DIK.DIK_MINUS)
	H.eq(E.saved, 1, "bindings saved once")
	H.eq(E.option_changes, 1, "addons told to reload")
	H.eq(#E.news, 1, "one PDA message")
	H.eq(#r.skipped, 0)
	H.eq(E.binds.custom18, DIK.DIK_C, "others untouched")
end

function T.applying_twice_changes_nothing()
	engine(gamma())
	wheel_and_furniture()
	b60_keys.apply()
	local n, news = #E.commands, #E.news
	local r = b60_keys.apply()
	H.eq(#E.commands, n, "no new commands")
	H.eq(#E.news, news, "no new message")
	H.eq(#r.done, 0)
end

function T.a_key_in_use_is_never_taken()
	local b = gamma()
	b.custom20 = DIK.DIK_COMMA -- the user's own map key on ','
	engine(b)
	local r = b60_keys.apply()
	H.eq(E.binds.custom1, DIK.DIK_NUMPAD1, "companion combat left where it was")
	H.eq(E.binds.custom20, DIK.DIK_COMMA, "the user's binding kept")
	H.eq(r.skipped[1].action, "custom1")
	H.eq(r.skipped[1].reason, "in_use")
	H.eq(E.binds.custom2, DIK.DIK_PERIOD, "the rest still moves")
end

function T.skipped_moves_are_told_once_not_on_every_load()
	local b = gamma()
	b.custom20 = DIK.DIK_COMMA
	engine(b)
	b60_keys.on_first_update()
	local first = #E.news
	H.eq(first, 1, "told together with what did move")
	b60_keys.on_first_update()
	H.eq(#E.news, first, "a later load with nothing to move says nothing")
	b60_keys.apply(true)
	H.eq(#E.news, first + 1, "asking again tells again")
end

function T.actions_the_user_already_moved_are_left_alone()
	local b = gamma()
	b.custom1 = DIK.DIK_Q
	engine(b)
	b60_keys.apply()
	H.eq(E.binds.custom1, DIK.DIK_Q)
	b60_keys.restore()
	H.eq(E.binds.custom1, DIK.DIK_Q, "restore does not touch it either")
end

function T.no_wheel_on_the_middle_button_if_quick_melee_cannot_move()
	local b = gamma()
	b.custom21 = DIK.DIK_Z -- Z is taken
	engine(b)
	wheel_and_furniture()
	local r = b60_keys.apply()
	H.eq(E.binds.custom24, DIK.MOUSE_3, "quick melee stays")
	H.eq(E.mcm["haru_quick_action_wheel_mcm/controls/keybind"], DIK.DIK_B, "wheel stays: no double action")
	local reasons = {}
	for _, s in ipairs(r.skipped) do reasons[s.action] = s.reason end
	H.eq(reasons.custom24, "in_use")
	H.eq(reasons.wheel, "middle_busy")
end

function T.middle_button_used_by_something_else()
	local b = gamma()
	b.custom24 = DIK.DIK_X -- user moved quick melee themselves
	b.custom7 = DIK.MOUSE_3 -- and put the radio on the middle button
	engine(b)
	wheel_and_furniture()
	local r = b60_keys.apply()
	H.eq(E.mcm["haru_quick_action_wheel_mcm/controls/keybind"], DIK.DIK_B)
	H.eq(r.skipped[#r.skipped].reason, "middle_busy")
end

function T.missing_addons_are_skipped_silently()
	engine(gamma())
	local r = b60_keys.apply()
	H.eq(E.mcm["haru_quick_action_wheel_mcm/controls/keybind"], nil)
	H.eq(E.mcm["aol_hf/bind_left"], nil)
	H.eq(#r.skipped, 0)
	H.eq(E.binds.custom24, DIK.MOUSE_3, "quick melee stays when there is no wheel to make room for")
end

function T.restore_reverses_only_our_moves()
	engine(gamma())
	wheel_and_furniture()
	b60_keys.apply()
	E.binds.custom2 = DIK.DIK_X -- the user changed one afterwards
	b60_keys.restore()
	H.eq(E.binds.custom1, DIK.DIK_NUMPAD1)
	H.eq(E.binds.custom2, DIK.DIK_X, "user's later change kept")
	H.eq(E.binds.custom6, DIK.DIK_NUMPADENTER)
	H.eq(E.binds.custom24, DIK.MOUSE_3)
	H.eq(E.mcm["haru_quick_action_wheel_mcm/controls/keybind"], DIK.DIK_B)
	H.eq(E.mcm["aol_hf/bind_left"], DIK.DIK_LEFT)
	H.eq(E.mcm["gamma60/active"], false, "auto-apply off after a restore")
end

function T.mcm_choices_are_used()
	engine(gamma())
	wheel_and_furniture()
	E.mcm["gamma60/melee_key"] = DIK.DIK_X
	E.mcm["gamma60/companion_combat"] = DIK.DIK_LBRACKET
	E.mcm["gamma60/wheel"] = true
	E.mcm["gamma60/furniture"] = false
	b60_keys.apply()
	H.eq(E.binds.custom24, DIK.DIK_X)
	H.eq(E.binds.custom1, DIK.DIK_LBRACKET)
	H.eq(E.mcm["aol_hf/bind_left"], DIK.DIK_LEFT, "furniture off")
	engine(gamma())
	wheel_and_furniture()
	E.mcm["gamma60/wheel"] = false
	E.mcm["gamma60/numpad"] = false
	b60_keys.apply()
	H.eq(E.binds.custom24, DIK.MOUSE_3)
	H.eq(E.binds.custom1, DIK.DIK_NUMPAD1)
	H.eq(E.mcm["haru_quick_action_wheel_mcm/controls/keybind"], DIK.DIK_B)
end

function T.auto_apply_on_load_only_while_active()
	engine(gamma())
	b60_keys.on_first_update()
	H.eq(E.binds.custom1, DIK.DIK_COMMA)
	engine(gamma())
	E.mcm["gamma60/active"] = false
	b60_keys.on_first_update()
	H.eq(E.binds.custom1, DIK.DIK_NUMPAD1)
end

function T.mcm_buttons()
	engine(gamma())
	wheel_and_furniture()
	E.mcm["gamma60/apply_now"] = true
	b60_mcm.on_option_change(true)
	H.eq(E.binds.custom1, DIK.DIK_COMMA)
	H.eq(E.mcm["gamma60/apply_now"], false, "button resets")
	E.mcm["gamma60/restore_now"] = true
	b60_mcm.on_option_change(true)
	H.eq(E.binds.custom1, DIK.DIK_NUMPAD1)
	H.eq(E.mcm["gamma60/restore_now"], false)
end

function T.key_names_match_the_engine()
	engine(gamma())
	H.eq(b60_keys.keyname(DIK.DIK_COMMA), "kCOMMA")
	H.eq(b60_keys.keyname(DIK.DIK_Z), "kZ")
	H.eq(b60_keys.keyname(DIK.DIK_1), "k1")
	H.eq(b60_keys.keyname(DIK.MOUSE_3), "mouse3")
	H.eq(b60_keys.keyname(DIK.DIK_NUMPADENTER), "kNUMPADENTER")
end

function T.strings_exist_for_every_mcm_option()
	engine(gamma())
	H.load_strings()
	local missing = {}
	local op = b60_mcm.on_mcm_load()
	for _, o in ipairs(op.gr) do
		if o.type ~= "slide" and o.type ~= "line" and o.type ~= "desc" then
			for _, id in ipairs({ "ui_mcm_gamma60_" .. o.id, "ui_mcm_gamma60_" .. o.id .. "_desc" }) do
				if not H.strings[id] then missing[#missing + 1] = id end
			end
		end
		if o.type == "desc" and not H.strings[o.text] then missing[#missing + 1] = o.text end
		if o.def ~= nil then H.eq(b60_mcm.DEFAULTS[o.id], o.def, o.id) end
	end
	for _, id in ipairs({ "ui_mcm_menu_gamma60", "ui_b60_news_title", "ui_b60_news_moved", "ui_b60_news_skipped" }) do
		if not H.strings[id] then missing[#missing + 1] = id end
	end
	H.eq(#missing, 0, "missing: " .. table.concat(missing, ", "))
end

return T
