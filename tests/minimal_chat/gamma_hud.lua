-- G.A.M.M.A.'s HUD in the lower left corner for the tests: the body health panel made of custom
-- statics (zzz_player_injuries.script), the radiation bar (ui_sidhud_mcm.script) and the engine's
-- fire mode, ammo and psi bar. The windows are the strict ones of bmc_engine.
local H = require("harness")
local E = require("bmc_engine")
local U = require("ui_mock")
local G = {}

local PARTS = { "head", "torso", "leftarm", "rightarm", "leftleg", "rightleg" }
G.NAMES = { "body_health_system", "bhs_stamina_bar", "bhs_health_bar" }
for _, p in ipairs(PARTS) do
	table.insert(G.NAMES, "bhs_health_" .. p .. "_bar")
	table.insert(G.NAMES, "bhs_health_" .. p .. "_bar_green")
end

-- HUDUpdate: a static that is missing is made; one that is there is left as it is
local function panel_update()
	for _, n in ipairs(G.NAMES) do
		n = n .. G.suffix
		if not G.statics[n] then G.statics[n] = E.static(0, 611, 168, 154) end
	end
end

-- the H key takes them all away; they are made anew after it
function G.press_h() G.statics = {} end

-- the row of status icons (radiation, hunger, bleeding, medicines) of actor_status.script, as
-- alticons.script lays it out: icons of 22 x 30 in a row that starts at 100, 728. Each has the
-- seconds that are left, or the mSv, over it.
function G.status_icons()
	local hud = E.static(0, 0, 0, 0)
	hud.dialog = E.static(100, 718, 480, 40)
	hud.slot = {}
	for i = 1, 15 do
		hud.slot[i] = { icon_s = E.static((i - 1) * 23, 10, 22, 30) }
	end
	rawset(_G, "actor_status", { HUD = hud })
end

-- where the first icon is on the screen: x, y, height
function G.first_icon()
	local h = actor_status.HUD
	local a, b, c = h.pos, h.dialog.pos, h.slot[1].icon_s
	return a.x + b.x + c.pos.x, a.y + b.y + c.pos.y, c.h
end

-- ui_sidhud_mcm puts that row back where it wants it, when it has been moved sideways
local function sidhud_update()
	local s, pos = ui_sidhud_mcm, actor_status and actor_status.HUD and actor_status.HUD:GetWndPos()
	if pos and pos.x ~= s.status_hud_x then
		pos.x, pos.y = s.status_hud_x, s.status_hud_y
	end
end

function G.engine_hud()
	G.states = {
		m_ui_weapon_cur_ammo = E.text(64, 725, 24, 37, "letterica16"),
		m_fire_mode = E.text(14, 725, 24, 37, "letterica16"),
		m_back = E.static(12, 728, 138, 16),
		m_ui_psy_bar_show = true,
	}
end

function G.new_level()
	G.statics, G.rendered = {}, {}
	G.engine_hud()
	local rad = E.static(13, 38, 80, 9)
	rawset(_G, "ui_sidhud_mcm", { status_hud_x = 0, status_hud_y = 0,
		HUD = { radhealthwindow = rad, Refresh = function() rad:Show(true) end } })
	G.status_icons()
	G.rad = rad
	G.psy = 0 / 0 -- the engine does not set it
end

-- another resolution in the middle of a level: the engine makes its own HUD anew, G.A.M.M.A.'s
-- panel keeps the set of statics it chose when the save was loaded
function G.resolution(w, h)
	G.w, G.h = w, h
	G.engine_hud()
end

-- the frames of `ms` milliseconds: the scripts' update, then the windows, then it is drawn
function G.play(ms)
	for _ = 1, math.max(1, math.floor((ms or 16) / 16)) do
		G.now = G.now + 16
		if G.gamma then panel_update() end
		if G.now - G.started > 1000 and G.psy ~= G.psy then G.psy = G.psy_health end
		if G.gamma then sidhud_update() end
		for w in pairs(G.rendered) do w:Update() end
		for n, s in pairs(G.statics) do
			if s.shown then G.seen[n] = true end
		end
	end
end

-- the game's own words and steps for the player's reputation and the factions' goodwill
local WORDS = {
	ui_st_reputation = "Reputation", st_faction_stalker = "Loner", st_faction_bandit = "Bandit",
	st_faction_csky = "Clear Sky", st_faction_dolg = "Duty", st_faction_freedom = "Freedom",
	st_faction_killer = "Mercenary", st_faction_army = "Military", st_faction_ecolog = "Ecologist",
	st_reputation_terrible = "Terrible", st_reputation_really_bad = "Dreary", st_reputation_very_bad = "Awful",
	st_reputation_bad = "Bad", st_reputation_neutral = "Neutral", st_reputation_good = "Good",
	st_reputation_very_good = "Great", st_reputation_really_good = "Brilliant", st_reputation_excellent = "Excellent",
	st_goodwill_indifferent = "Neutral", st_ui_goodwill_1 = "Minimal", st_ui_goodwill_2 = "Minor",
	st_ui_goodwill_3 = "Moderate", st_ui_goodwill_4 = "Major", st_ui_goodwill_5 = "Maximal",
}

local function reputation_world(o)
	G.rep, G.goodwill, G.dialog, G.alive = o.rep or 0, o.goodwill or {}, false, true
	_G.AC_ID = 0
	_G.game.translate_string = function(id) return WORDS[id] or H.tr(id) end
	_G.ini_sys = { r_string_ex = function(_, section, key)
		assert(section == "game_relations" and key == "reputation_names")
		return "st_reputation_terrible, -1999, st_reputation_really_bad, -1499, st_reputation_very_bad, -999,"
			.. " st_reputation_bad, -499, st_reputation_neutral, 499, st_reputation_good, 999,"
			.. " st_reputation_very_good, 1499, st_reputation_really_good, 1999, st_reputation_excellent"
	end }
	rawset(_G, "game_relations", { factions_table = { "stalker", "bandit", "csky", "dolg", "freedom", "killer", "army", "ecolog" } })
	rawset(_G, "relation_registry", { community_goodwill = function(faction, id)
		assert(id == 0 and WORDS["st_faction_" .. faction], "the engine stops the game for an unknown faction")
		return G.goodwill[faction] or 0
	end })
	if o.no_relations then
		rawset(_G, "relation_registry", false)
		rawset(_G, "game_relations", false)
	end
	-- a dialog (talk, inventory, PDA) has the keys and the mouse: the exe tells it, and Anomaly's _g
	_G.level = { top_input_receiver = not o.old_exe and function() return G.dialog end or nil }
	rawset(_G, "Check_UI", function() return G.dialog end)
	db.actor.character_reputation = function() return G.rep end
	db.actor.alive = function() return G.alive end
	if not o.no_messages then
		ActorMenu.get_messages_menu = function() return E.messages end
	end
end

-- the game's tasks: task_manager keeps a CGeneralTask for each; stage_complete in its definition is
-- the stage where it can be handed in. news_manager tells the player, with a beep.
local function task_world(o)
	G.goals, G.people, G.news, G.sounds, G.tm = {}, { [0] = { character_name = function() return "Me" end } }, {}, {}, { task_info = {} }
	local manager = { get_task_manager = function() return G.tm end, task_ini = {
		r_float_ex = function(_, id, key)
			assert(key == "stage_complete")
			return G.goals[id]
		end } }
	rawset(_G, "task_manager", not o.no_tasks and manager or false)
	rawset(_G, "news_manager", { send_task = function(actor, what, tsk)
		assert(actor == db.actor)
		G.news[#G.news + 1] = what .. " " .. tsk:get_id()
		return true
	end })
	_G.alife_object = function(id)
		if id == nil or id >= 65535 then printf("!ALIFE OBJECT ID IS %s!", tostring(id)) return end
		return G.people[id]
	end
	_G.sound_object = setmetatable({ s2d = 2 }, { __call = function(_, name)
		local f = io.open(H.ROOT .. "/sounds/" .. name:gsub("\\", "/") .. ".ogg", "rb")
		assert(f, "File not found " .. name):close()
		return { play = function(_, who, delay, how)
			assert(who == db.actor and delay == 0 and how == 2)
			G.sounds[#G.sounds + 1] = name
		end }
	end })
	for id, t in pairs(o.tasks or {}) do G.give(id, t) end
end

-- t: title, goal (stage_complete), giver (a name), stage
function G.give(id, t)
	G.goals[id] = t.goal
	local who
	if t.giver then
		who = #G.people + 1
		G.people[who] = { character_name = function() return t.giver end }
	end
	G.tm.task_info[id] = { id = id, current_title = t.title or id, stage = t.stage or 0, task_giver_id = t.giver_id or who }
end

local function engine_task(id) return { get_id = function() return id end } end
function G.stage(id, n) G.tm.task_info[id].stage = n end
-- check_task, when the title or the text of a task has changed
function G.updated(id) news_manager.send_task(db.actor, "updated", engine_task(id)) end
-- bind_stalker_ext.actor_on_task_callback, and then task_manager.task_callback
function G.complete(id)
	news_manager.send_task(db.actor, "complete", engine_task(id))
	G.tm.task_info[id] = nil
end
function G.fail(id)
	news_manager.send_task(db.actor, "fail", engine_task(id))
	G.tm.task_info[id] = nil
end

-- a message or a window in the message window, as it is on the screen
function G.on_screen_y(y) return y + E.messages.pos.y end

function G.leave_level()
	for _, fn in ipairs(E.callbacks.actor_on_net_destroy or {}) do fn() end
end

function G.enter_level()
	G.new_level()
	G.started = G.now
	for _, fn in ipairs(E.callbacks.actor_on_first_update or {}) do fn() end
end

function G.options(values)
	for k, v in pairs(values) do E.mcm[k] = v end
	for _, fn in ipairs(E.callbacks.on_option_change or {}) do fn() end
end

-- AmmoCheck (Mags Redux): hides the ammo by turning its place around, and back
function G.ammo_check(hide)
	local w = G.states.m_ui_weapon_cur_ammo
	local p = w:GetWndPos()
	if hide == (p.x > 0) then w:SetWndPos(vector2():set(-p.x, p.y)) end
end

-- o.rep, o.goodwill: the values at the start; o.no_messages: an exe without script
-- access to the message window; o.old_exe: one that does not tell whether a dialog is open;
-- o.no_relations: no reputation to read;
-- o.tasks: id -> G.give's t, there when the save is loaded; o.no_tasks: no task manager;
-- o.mcm: the options; o.no_gamma: Anomaly alone; o.text_mode: the panel as text; o.w, o.h: screen
function G.boot(o)
	o = o or {}
	U.install_ui()
	U.reset_requests()
	G.now, G.started, G.seen, G.hud_draw = 100000, 100000, {}, true
	G.text_mode = o.text_mode
	G.gamma, G.suffix, G.psy_health = not o.no_gamma, o.suffix or "", 1
	_G.time_global = function() return G.now end
	G.w, G.h = o.w or 1920, o.h or 1080
	_G.device = function() return { width = G.w, height = G.h } end
	_G.get_console_cmd = function(_, name) return name ~= "hud_draw" or G.hud_draw end
	_G.get_hud = function()
		return {
			GetCustomStatic = function(_, n)
				local s = G.statics[n]
				return s and { wnd = function() return s end } or nil
			end,
			AddDialogToRender = function(_, w) G.rendered[w] = true end,
			RemoveDialogToRender = function(_, w) G.rendered[w] = nil end,
		}
	end
	_G.CScriptXmlInit = E.make_xml
	rawset(_G, "ActorMenu", { get_maingame = function() return { m_ui_hud_states = G.states } end })
	_G.db = { actor = {
		health = 1, power = 1, radiation = 0,
		alive = function() return true end,
		cast_Actor = function() return { conditions = function() return { GetPsyBar = function() return G.psy end } end } end,
	} }
	local full = { head = 11, torso = 11, leftarm = 5, rightarm = 5, leftleg = 5, rightleg = 5 }
	local p = { health = {}, maxhp = full, timedhp = {}, preview = { health = {}, bonus = {} } }
	for k, v in pairs(full) do p.health[k], p.timedhp[k] = v, 0 end
	G.body = p
	rawset(_G, "zzz_player_injuries", G.gamma and p or false)
	rawset(_G, "zzz_player_injuries_mcm", G.gamma and { get_config = function(k)
		return k == "TEXT_BASED_PATCH" and (G.text_mode or false)
	end } or false)
	G.new_level()
	reputation_world(o)
	task_world(o)
	H.unload_all() -- the game loads the scripts anew with each save
	E.boot({ mcm = o.mcm })
	ui_bmc_health.on_game_start()
	ui_bmc_rep.on_game_start()
	G.enter_level()
end

return G
