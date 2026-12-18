-- Lightweight Loot Popups: a small fake engine around llp_loot_popups.script.
-- The time event queue behaves like Anomaly 1.5.3's _g.script (CreateTimeEvent
-- does not replace an existing event, a callback returning true removes it,
-- ResetTimeEvent moves its timer), so the PDA mode's waiting is tested as in game.
local H = require("harness")
local U = require("ui_mock")
local E = {}

local NAMES = {
	bandage = "Bandage", medkit = "Medkit", vodka = "Vodka", walkie = "Walkie-talkie",
	prt_i_resistors = "Resistors", prt_i_transistors = "Transistors", af_medusa = "Jellyfish",
	compass = "Compass",
}

function E.install()
	E.now = 100000
	E.events = {}
	E.callbacks = {}
	E.news = {}
	E.sounds = {}
	E.quest_news = {}
	E.rendered = 0
	E.mcm = {}
	E.ui_open = false
	E.objects = {}
	E.next_id = 1
	E.items = {} -- [sec] = { cost, kind, class }: what the rarity scan reads

	U.install_ui()
	for _, f in ipairs({ "GetFontGraffiti19Russian", "GetFontGraffiti22Russian", "GetFontGraffiti32Russian",
		"GetFontGraffiti50Russian", "GetFontLetterica16Russian", "GetFontLetterica18Russian",
		"GetFontLetterica25" }) do
		_G[f] = function() return U.stub() end
	end

	_G.AC_ID = 0
	_G.time_global = function() return E.now end
	E.created_while_processing = 0
	_G.CreateTimeEvent = function(ev, act, t, f, ...)
		if E.processing then E.created_while_processing = E.created_while_processing + 1 end
		E.events[ev] = E.events[ev] or {}
		if not E.events[ev][act] then
			E.events[ev][act] = { timer = E.now + t * 1000, f = f, p = { ... } }
		end
	end
	_G.RemoveTimeEvent = function(ev, act)
		if E.events[ev] then E.events[ev][act] = nil end
	end
	_G.ResetTimeEvent = function(ev, act, t)
		if E.events[ev] and E.events[ev][act] then E.events[ev][act].timer = E.now + t * 1000 end
	end
	_G.RegisterScriptCallback = function(name, fn) E.callbacks[name] = fn end

	_G.ui_mcm = { get = function(path) return E.mcm[path] end, set = function(path, v) E.mcm[path] = v end }
	_G.ui_item = { get_sec_name = function(sec) return NAMES[sec] or sec end }
	_G.ini_sys = {
		section_exist = function(_, sec) return NAMES[sec] ~= nil end,
		r_string_ex = function(_, sec, key)
			local it = E.items[sec]
			if key == "inv_name" then return NAMES[sec] or (it and sec) or nil end
			if it and key == "class" then return it.class end
			if it and key == "kind" then return it.kind end
			return nil
		end,
		r_float_ex = function(_, sec, key)
			local it = E.items[sec]
			return it and key == "cost" and it.cost or nil
		end,
		section_for_each = function(_, fn)
			local keys = {}
			for k in pairs(E.items) do keys[#keys + 1] = k end
			table.sort(keys)
			for _, k in ipairs(keys) do
				local r = fn(k)
				if type(r) ~= "boolean" then error("section_for_each callback must return a boolean, got " .. type(r)) end
				if r == true then return end
			end
		end,
	}
	_G.utils_xml = {
		get_icons_texture = function() return "ui_icon_equipment" end,
		get_item_axis = function() return 0, 0, 50, 50 end,
		screen_ratio = function() return 1 end,
	}
	_G.get_hud = function()
		return {
			AddDialogToRender = function() E.rendered = E.rendered + 1 end,
			RemoveDialogToRender = function() E.rendered = E.rendered - 1 end,
		}
	end
	_G.main_hud_shown = function() return not E.ui_open end
	_G.Check_UI = function() return E.ui_open end
	_G.pda = { dialog_closed = true }
	_G.actor_menu = { last_mode = 0, set_item_news = function() end, set_msg = function() end }
	_G.ui_inventory = { GUI = nil }
	_G.ui_mutant_loot = nil
	_G.item_parts = { func_disassembly = function() end, create_disassemble_list = function() end }
	_G.news_manager = {
		relocate_item = function(actor, typ, sec, n) table.insert(E.quest_news, { "item", typ, sec, n }) end,
		relocate_money = function(actor, typ, n) table.insert(E.quest_news, { "money", typ, n }) end,
		send_tip = function() end,
	}
	_G.xr_sound = { set_sound_play = function(id, snd) table.insert(E.sounds, snd) end }
	_G.IsAmmo = function() return false end
	_G.level = { object_by_id = function(id) return E.objects[id] end }
	_G.db = { actor = {
		give_game_news = function(self, caption, text, icon, delay, showtime)
			table.insert(E.news, { caption = caption, text = text, icon = icon, delay = delay, showtime = showtime })
		end,
		is_talking = function() return E.talking or false end,
	} }
	H.strings.general_in_item = "Item received:" -- the base game's string (ui_st_screen.xml)
end

-- Runs due time events once, like ProcessEventQueue. Events created while it
-- runs (an undefined case in the game's pairs loop) are counted, so a test
-- can prove the PDA mode never does that.
function E.process()
	local due = {}
	for ev, acts in pairs(E.events) do
		for act, a in pairs(acts) do
			if E.now >= a.timer then due[#due + 1] = { ev, act, a } end
		end
	end
	E.processing = true
	for _, d in ipairs(due) do
		local acts = E.events[d[1]]
		if acts and acts[d[2]] == d[3] and d[3].f(unpack(d[3].p)) == true then
			acts[d[2]] = nil -- as in the game, even if the callback replaced it
		end
	end
	E.processing = false
end

-- Moves the clock in steps, running the event queue on every step.
function E.advance(ms, step)
	step = step or 50
	local stop = E.now + ms
	while E.now < stop do
		E.now = math.min(E.now + step, stop)
		E.process()
	end
end

-- Fills `kind_1 .. kind_n` costing 1..n (class II_ATTCH), the price ladder a rank is measured on.
function E.ladder(kind, n)
	for i = 1, n do E.items[kind .. "_" .. i] = { cost = i, kind = kind, class = "II_ATTCH" } end
end

function E.price(sec, cost, kind)
	E.items[sec] = { cost = cost, kind = kind, class = "II_ATTCH" }
end

function E.item(sec)
	local id = E.next_id
	E.next_id = id + 1
	local o = { id = function() return id end, section = function() return sec end,
		condition = function() return 1 end }
	E.objects[id] = o
	return o
end

-- Picks an item up with the use key (before_pickup + take).
function E.pickup(sec)
	local o = E.item(sec)
	E.callbacks.actor_on_item_before_pickup(o)
	E.callbacks.actor_on_item_take(o)
	return o
end

-- Takes an item in the loot window (or any other loot context).
function E.take(sec)
	local o = E.item(sec)
	E.callbacks.actor_on_item_take(o)
	return o
end

function E.open_loot_window()
	E.ui_open = true
	actor_menu.last_mode = 4
	ui_inventory.GUI = { mode = "loot", IsShown = function() return true end }
end

function E.close_loot_window()
	E.ui_open = false
	actor_menu.last_mode = 0
	ui_inventory.GUI = { mode = "loot", IsShown = function() return false end }
end

-- Loads the addon and runs its first update past the load guard.
function E.start(mcm)
	for k, v in pairs(mcm or {}) do E.mcm["llp_loot_popups/" .. k] = v end
	llp_loot_popups.on_game_start()
	E.callbacks.actor_on_first_update()
	E.advance(llp_core.LOAD_GUARD_MS + 100, 500)
end

return E
