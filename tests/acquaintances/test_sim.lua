local H = require("harness")
local M = require("mock_engine")
local U = require("ui_mock")
local T = {}

local DAY = 86400

local function boot(opts, m_data)
	opts = opts or {}
	rawset(_G, "bzm_tracker", nil)
	M.install(opts)
	M.install_world(opts)
	U.install_ui()
	local values = {}
	for k, v in pairs(opts.mcm or {}) do values["acquaintances/" .. k] = v end
	values["acquaintances/greet_chance"] = values["acquaintances/greet_chance"] or 100
	_G.ui_mcm = { get = function(k) return values[k] end }
	math.randomseed(1)
	bac_tracker.on_game_start()
	M.fire("load_state", m_data or {})
	M.fire("actor_on_first_update")
end

local function news_with(pat)
	local out = {}
	for _, n in ipairs(M.news) do
		local s = tostring(n[1]) .. " | " .. tostring(n[2])
		if s:find(pat, 1, true) then out[#out + 1] = s end
	end
	return out
end

local function entry(npc)
	return bac_registry.lookup(bac_tracker.get_registry(), npc._id, npc._name)
end

local function no_errors()
	H.eq(H.log_contains("!BAC"), false, table.concat(H.log, " | "))
end

function T.talking_makes_an_acquaintance()
	boot()
	local v = M.stalker("Vasya Gnoy", "dolg")
	H.eq(bac_tracker.knows(v._id), false)
	M.fire("npc_on_use", v, M.actor)
	H.ok(bac_tracker.knows(v._id, "Vasya Gnoy"))
	H.eq(bac_tracker.knows(v._id, "Someone Else"), false)
	local e = entry(v)
	H.eq(e.talks, 1)
	H.eq(e.faction, "dolg")
	H.eq(e.met_level, "l01_escape")
	H.eq(#news_with("Vasya Gnoy"), 1, "new contact note")
	-- zombies are nobody's friends
	local z = M.stalker("Zombie", "zombied")
	M.fire("npc_on_use", z, M.actor)
	H.eq(bac_tracker.knows(z._id), false)
	no_errors()
end

function T.trade_companion_and_helped_flags()
	boot()
	local trader = M.stalker("Sidorovich", "trader")
	M.fire("npc_on_use", trader, M.actor)
	M.fire("actor_on_trade", M.spawn("bread"), true, 50)
	M.fire("actor_on_item_buy", M.spawn("bread"), 50, trader)
	H.eq(entry(trader).trades, 1, "one trade session per day, from either callback")

	local comp = M.add_companion("Petro", "stalker")
	M.advance(60, 11000, 2)
	H.ok(entry(comp) and entry(comp).companion, "companion remembered")

	local hurt = M.stalker("Wounded Ivan", "csky")
	hurt._wounded = true
	M.fire("npc_on_use", hurt, M.actor)
	-- someone else patches him up: that is not our doing
	hurt._wounded = false
	M.advance(10, 2000, 3)
	H.eq(entry(hurt).helped, 0, "healed by another stalker")
	-- we give him a medkit in the dialog
	dialogs.transfer_medkit(M.actor, hurt)
	H.eq(#M.medkits, 1, "the game's own dialog action still runs")
	H.eq(entry(hurt).helped, 1)
	H.eq(bac_registry.relationship(entry(hurt)), "saved")
	local hip = M.stalker("Hip", "stalker")
	dialogs.transfer_medkit_to_hip(hip, M.actor)
	H.ok(entry(hip) and entry(hip).helped == 1, "the other medkit dialog too, either speaker order")
	no_errors()
end

function T.greets_once_when_met_again_on_another_day()
	boot()
	local v = M.stalker("Vasya Gnoy", "dolg", M.vec(3, 0, 0))
	M.fire("npc_on_use", v, M.actor)
	M.advance(60, 2000)
	H.eq(#news_with("Vasya Gnoy |"), 0, "no greeting on the day you met")
	M.advance(2 * DAY, 2000)
	H.eq(#news_with("Vasya Gnoy |"), 1, "greeted")
	local g = news_with("Vasya Gnoy |")[1]
	H.not_contains(g, "$")
	H.not_contains(g, "bac_greet")
	H.contains(g, "Sasha", "calls you by first name")
	M.advance(600, 100000, 10)
	H.eq(#news_with("Vasya Gnoy |"), 1, "once per day")
	H.eq(entry(v).times, 2)
	no_errors()
end

function T.two_people_are_not_greeted_back_to_back()
	boot()
	local a = M.stalker("Alpha", "stalker", M.vec(2, 0, 0))
	local b = M.stalker("Bravo", "stalker", M.vec(-2, 0, 0))
	M.fire("npc_on_use", a, M.actor)
	M.fire("npc_on_use", b, M.actor)
	M.advance(2 * DAY, 2000)
	local n1 = #news_with("Alpha |") + #news_with("Bravo |")
	H.eq(n1, 1, "one at a time")
	M.advance(10, 2000)
	H.eq(#news_with("Alpha |") + #news_with("Bravo |"), 1, "real-time cooldown")
	M.advance(10, 60000)
	H.eq(#news_with("Alpha |") + #news_with("Bravo |"), 2, "after the cooldown")
end

function T.reused_id_with_another_name_is_not_greeted()
	boot()
	local v = M.stalker("Vasya Gnoy", "dolg", M.vec(3, 0, 0))
	M.fire("npc_on_use", v, M.actor)
	v._name = "Stranger Danger"
	M.advance(2 * DAY, 2000)
	H.eq(#news_with("Stranger Danger |"), 0)
	H.eq(#news_with("Vasya Gnoy |"), 0)
	no_errors()
end

function T.no_greeting_in_combat_or_far_away()
	boot()
	local v = M.stalker("Vasya Gnoy", "dolg", M.vec(30, 0, 0))
	M.fire("npc_on_use", v, M.actor)
	M.advance(2 * DAY, 2000)
	H.eq(#news_with("Vasya Gnoy |"), 0, "too far")
	v._pos = M.vec(3, 0, 0)
	v._enemy = M.monster("dog_weak")
	M.advance(10, 2000)
	H.eq(#news_with("Vasya Gnoy |"), 0, "busy fighting")
	v._enemy = nil
	M.advance(10, 2000)
	H.eq(#news_with("Vasya Gnoy |"), 1)
end

function T.offline_death_gives_notice_and_timeline()
	boot()
	local tl = {}
	_G.bzm_tracker = { add_timeline = function(kind, t) tl[#tl + 1] = { kind = kind, t = t } end }
	local v = M.stalker("Vasya Gnoy", "dolg")
	M.fire("npc_on_use", v, M.actor)
	M.advance(DAY, 1000)
	M.fire("npc_on_use", v, M.actor)
	local sq = M.make_squad({ faction = "dolg", members = { v }, lvl = 2 })
	v._dead = true
	M.fire("squad_on_npc_death", sq, _G.alife():object(v._id), nil)
	local e = entry(v)
	H.eq(e.status, "dead")
	H.eq(e.death.level, "l02_garbage", "level of the squad")
	H.ok(e.death.text and e.death.text ~= "")
	H.not_contains(e.death.text, "$")
	H.eq(#news_with(e.death.text), 1, "death notice")
	H.eq(#tl, 1)
	H.eq(tl[1].kind, "acquaintance_died")
	H.eq(tl[1].t.name, "Vasya Gnoy")
	-- the online callback for the same death adds nothing
	M.fire("npc_on_death_callback", v, M.monster("bloodsucker_strong"))
	H.eq(#tl, 1)
	no_errors()
end

function T.offline_death_by_server_mutant_names_the_killer()
	boot()
	local v = M.stalker("Vasya Gnoy", "dolg")
	M.fire("npc_on_use", v, M.actor)
	local bs = M.monster("bloodsucker_strong")
	local sq = M.make_squad({ faction = "dolg", members = { v } })
	M.fire("squad_on_npc_death", sq, _G.alife():object(v._id), _G.alife():object(bs._id))
	H.eq(entry(v).death.cause.cat, "mutant")
	H.eq(entry(v).death.cause.key, "bloodsucker")
	no_errors()
end

function T.online_death_by_mutant_names_the_killer()
	boot()
	local v = M.stalker("Vasya Gnoy", "dolg")
	M.fire("npc_on_use", v, M.actor)
	v._dead = true
	M.fire("npc_on_death_callback", v, M.monster("bloodsucker_strong"))
	local e = entry(v)
	H.eq(e.death.cause.cat, "mutant")
	H.eq(e.death.cause.key, "bloodsucker")
	H.contains(e.death.text, "bloodsucker")
	local w = M.stalker("Petro", "stalker")
	M.fire("npc_on_use", w, M.actor)
	M.fire("npc_on_death_callback", w, M.actor)
	H.ok(entry(w).death.by_player)
	no_errors()
end

function T.save_and_load_keep_contacts()
	boot()
	local v = M.stalker("Vasya Gnoy", "dolg")
	M.fire("npc_on_use", v, M.actor)
	local m = {}
	M.fire("save_state", m)
	H.ok(m.bac and m.bac.people[v._id], "saved")
	H.unload_all()
	boot({}, m)
	H.ok(bac_tracker.knows(v._id, "Vasya Gnoy"))
end

function T.player_name_modes()
	boot({ mcm = { call_me = "last" } })
	H.eq(bac_tracker.player_name(), "Krot")
	H.unload_all()
	boot({ mcm = { call_me = "full" } })
	H.eq(bac_tracker.player_name(), "Sasha Krot")
	H.unload_all()
	boot()
	H.eq(bac_tracker.player_name(), "Sasha")
end

function T.works_without_mcm()
	boot()
	_G.ui_mcm = nil
	local v = M.stalker("Vasya Gnoy", "dolg", M.vec(3, 0, 0))
	M.fire("npc_on_use", v, M.actor)
	M.advance(2 * DAY, 2000, 3)
	no_errors()
end

function T.contacts_window_lists_people_and_nodes_exist()
	boot()
	local a = M.stalker("Alpha", "stalker")
	local b = M.stalker("Bravo", "dolg")
	M.fire("npc_on_use", a, M.actor)
	M.fire("npc_on_use", b, M.actor)
	b._dead = true
	M.fire("npc_on_death_callback", b, M.monster("dog_weak"))
	U.reset_requests()
	local dlg = ui_bac_contacts.open_dialog()
	H.ok(dlg and dlg:IsShown(), "shown")
	H.eq(#dlg.rows, 2)
	H.eq(dlg.rows[1].name, "Alpha", "the living first")
	H.eq(dlg.list:GetSize(), 2)
	U.click(dlg, "bac_btn_f_dead")
	H.eq(#dlg.rows, 1)
	H.eq(dlg.rows[1].name, "Bravo")
	dlg.list._sel = dlg.list._items[1]
	U.click(dlg, "bac_list", ui_events.LIST_ITEM_CLICKED)
	H.eq(dlg.selected, b._id)
	U.click(dlg, "bac_btn_close")
	H.eq(dlg:IsShown(), false)
	local pda = ui_bac_contacts.get_pda_ui()
	H.eq(#pda.rows, 2)
	local missing = U.missing_nodes("ui_bac.xml", H.ROOT .. "/configs/ui/ui_bac.xml")
	H.ok(#U.requested > 10, "recorded")
	H.eq(#missing, 0, "missing nodes: " .. table.concat(missing, ", "))
	no_errors()
end

function T.empty_contacts_window()
	boot()
	local dlg = ui_bac_contacts.open_dialog()
	H.eq(#dlg.rows, 0)
	H.eq(dlg.selected, nil)
	no_errors()
end

function T.registry_is_capped()
	boot()
	for i = 1, bac_registry.MAX_PEOPLE + 20 do
		local n = M.stalker("N" .. i, "stalker")
		M.fire("npc_on_use", n, M.actor)
	end
	H.eq(bac_registry.count(bac_tracker.get_registry()), bac_registry.MAX_PEOPLE)
end

function T.strings_exist_for_every_ui_and_mcm_id()
	H.load_strings()
	local missing = {}
	local function need(id) if not H.strings[id] then missing[#missing + 1] = id end end
	for _, f in ipairs({ "ui_bac_contacts", "bac_tracker", "bac_registry" }) do
		local fh = io.open(H.ROOT .. "/scripts/" .. f .. ".script")
		local s = fh:read("*a")
		fh:close()
		for id in s:gmatch('L%("([%w_]+)"') do need("ui_bac_" .. id) end
		for id in s:gmatch('tr%("(ui_bac_[%w_]+)"%)') do need(id) end
		for id in s:gmatch('L%(tr, "([%w_]+)"[,)]') do need("ui_bac_" .. id) end
	end
	for _, k in ipairs({ "rel_saved", "rel_comrade", "rel_trader", "rel_friend", "rel_known", "rel_once",
		"d_met", "d_last", "d_died", "d_missing", "d_times", "d_talks", "d_trades", "d_companion", "d_helped", "d_greeted" }) do
		need("ui_bac_" .. k)
	end
	local x = io.open(H.ROOT .. "/configs/ui/ui_bac.xml"):read("*a")
	for id in x:gmatch(">(ui_bac_[%w_]+)<") do need(id) end
	local mcm = bac_mcm.on_mcm_load()
	need("ui_mcm_menu_acquaintances")
	for _, o in ipairs(mcm.gr) do
		if o.type ~= "slide" then
			need("ui_mcm_acquaintances_" .. o.id)
			need("ui_mcm_acquaintances_" .. o.id .. "_desc")
		end
		for _, c in ipairs(o.content or {}) do need("ui_mcm_lst_" .. c[2]) end
		if o.def ~= nil then H.eq(bac_mcm.DEFAULTS[o.id], o.def) end
	end
	need("ui_bac_pda_tab")
	H.eq(#missing, 0, "missing: " .. table.concat(missing, ", "))
end

function T.death_notices_go_to_people_you_know_by_default()
	boot()
	local tl = {}
	_G.bzm_tracker = { add_timeline = function(kind, t) tl[#tl + 1] = t.name end }
	local once = M.stalker("Met Once", "stalker")
	M.fire("npc_on_use", once, M.actor)
	local before = #M.news
	M.fire("npc_on_death_callback", once, M.monster("dog_weak"))
	H.eq(entry(once).status, "dead", "still remembered")
	H.eq(#M.news, before, "no PDA notice for someone met once")
	H.eq(tl[1], "Met Once", "the timeline still has it")
	H.unload_all()
	boot({ mcm = { death_news_for = "everyone" } })
	local o2 = M.stalker("Met Once", "stalker")
	M.fire("npc_on_use", o2, M.actor)
	before = #M.news
	M.fire("npc_on_death_callback", o2, M.monster("dog_weak"))
	H.eq(#M.news, before + 1, "everyone")
	H.unload_all()
	boot({ mcm = { death_news_for = "close" } })
	local k = M.stalker("Known", "stalker")
	M.fire("npc_on_use", k, M.actor)
	M.advance(DAY, 1000)
	M.fire("npc_on_use", k, M.actor)
	before = #M.news
	M.fire("npc_on_death_callback", k, M.monster("dog_weak"))
	H.eq(#M.news, before, "close: a plain acquaintance is not enough")
end

function T.emission_deaths_are_not_blamed_on_the_victims_faction()
	boot({ mcm = { death_news_for = "everyone" } })
	local v = M.stalker("Vasya Gnoy", "dolg")
	M.fire("npc_on_use", v, M.actor)
	M.surge = true
	M.fire("npc_on_death_callback", v, v)
	H.eq(entry(v).death.cause.cat, "emission")
	H.not_contains(entry(v).death.text, "Duty")
	local w = M.stalker("Petro", "stalker")
	M.fire("npc_on_use", w, M.actor)
	local sq = M.make_squad({ faction = "stalker", members = { w } })
	local se = _G.alife():object(w._id)
	M.fire("squad_on_npc_death", sq, se, se)
	H.eq(entry(w).death.cause.cat, "emission", "offline: killer is the victim too")
	M.surge = false
end

function T.modded_exes_callbacks_only_with_modded_exes()
	boot()
	H.ok(M.callbacks.actor_on_item_buy, "registered with modded exes")
	H.unload_all()
	M.install({})
	M.install_world({})
	U.install_ui()
	_G.callbacks_gameobject = nil
	bac_tracker.on_game_start()
	H.eq(M.callbacks.actor_on_item_buy, nil, "plain exes: no 'callback does not exist' spam")
	H.ok(M.callbacks.actor_on_trade, "the vanilla trade callback is still used")
end

function T.greetings_do_not_drain_the_pda()
	boot()
	local drained = 0
	_G.dynamic_news_helper.send_tip = function() drained = drained + 1 return true end
	local v = M.stalker("Vasya Gnoy", "dolg", M.vec(3, 0, 0))
	M.fire("npc_on_use", v, M.actor)
	local n = #M.news
	M.advance(2 * DAY, 2000)
	H.eq(#M.news, n + 1, "greeting shown")
	H.eq(drained, 1, "only the new-contact note went through the PDA news helper")
end

-- crash 2026-12-12 (seen with The Zone Remembers, same code here): the PDA tab must wait
-- for the game UI; registering in on_game_start makes the engine read a null pointer
function T.pda_tab_is_registered_once_the_game_ui_exists()
	local ui_ready, registered = false, {}
	local fake = { register = function(caption)
		if not ui_ready then error("PDA menu asked for before the game UI exists (engine crash)") end
		registered[#registered + 1] = caption
		return "ept_dynamic_" .. #registered
	end }
	rawset(_G, "bzm_tracker", nil)
	M.install({})
	M.install_world({})
	U.install_ui()
	_G.pda_dynamic_tabs = fake
	_G.ui_mcm = { get = function() return nil end }
	bac_tracker.on_game_start()
	M.fire("load_state", {})
	H.eq(#registered, 0, "nothing registered in on_game_start")
	ui_ready = true
	M.fire("actor_on_first_update")
	H.eq(#registered, 1)
	H.eq(registered[1], "ui_bac_pda_tab")
	M.fire("actor_on_first_update")
	H.eq(#registered, 1, "only once")
	_G.pda_dynamic_tabs = nil
	no_errors()
end

return T
