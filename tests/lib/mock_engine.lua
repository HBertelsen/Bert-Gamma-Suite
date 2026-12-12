-- Mock X-Ray/Anomaly engine for Zone Memory simulation tests.
local H = require("harness")
local M = {}

---------------------------------------------------------------------------
-- vectors
---------------------------------------------------------------------------
local V = {}
V.__index = V
function M.vec(x, y, z) return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, V) end
function V:distance_to(o)
	local dx, dy, dz = self.x - o.x, self.y - o.y, self.z - o.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end
function V:distance_to_sqr(o)
	local d = self:distance_to(o)
	return d * d
end
function V:set(o, y, z)
	if type(o) == "number" then self.x, self.y, self.z = o, y or 0, z or 0 return self end
	self.x, self.y, self.z = o.x, o.y, o.z
	return self
end

---------------------------------------------------------------------------
-- calendar time
---------------------------------------------------------------------------
local function days_from_civil(y, m, d)
	y = (m <= 2) and (y - 1) or y
	local era = math.floor(y / 400)
	local yoe = y - era * 400
	local mp = (m + 9) % 12
	local doy = math.floor((153 * mp + 2) / 5) + d - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	return era * 146097 + doe - 719468
end
local function civil_from_days(z)
	z = z + 719468
	local era = math.floor(z / 146097)
	local doe = z - era * 146097
	local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
	local y = yoe + era * 400
	local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
	local mp = math.floor((5 * doy + 2) / 153)
	local d = doy - math.floor((153 * mp + 2) / 5) + 1
	local m = mp < 10 and mp + 3 or mp - 9
	return (m <= 2) and (y + 1) or y, m, d
end

local CT = {}
CT.__index = CT
local function ctime(abs_sec) return setmetatable({ abs = abs_sec }, CT) end
function CT:get()
	local days = math.floor(self.abs / 86400)
	local rem = self.abs % 86400
	local y, m, d = civil_from_days(days)
	return y, m, d, math.floor(rem / 3600), math.floor((rem % 3600) / 60), rem % 60, 0
end
function CT:diffSec(o) return self.abs - o.abs end

---------------------------------------------------------------------------
-- objects
---------------------------------------------------------------------------
local objects = {}
M.objects = objects

local Obj = {}
Obj.__index = Obj
function Obj:id() return self._id end
function Obj:section() return self._sec end
function Obj:position() return self._pos end
function Obj:character_name() return self._name end
function Obj:character_community() return self._comm end
function Obj:character_icon() return self._icon or "ui_inGame2_neutral_1" end
function Obj:character_rank() return self._rank or 0 end
function Obj:character_reputation() return 0 end
function Obj:alive() return not self._dead end
function Obj:money() return self._money or 0 end
function Obj:active_item() return self._active end
function Obj:item_in_slot(n) return self._slots and self._slots[n] end
function Obj:iterate_belt(fn) for _, o in ipairs(self._belt or {}) do fn(self, o) end end
function Obj:iterate_inventory(fn)
	if self._inv then
		for _, o in ipairs(self._inv) do fn(self, o) end
		return
	end
	for _, o in pairs(self._slots or {}) do fn(self, o) end
	for _, o in ipairs(self._belt or {}) do fn(self, o) end
end
function Obj:condition() return self._cond or 1 end
function Obj:clsid() return self._cls or 0 end
function Obj:give_game_news(...) table.insert(M.news, { ... }) end
function Obj:relation(o) return self._relation or 1 end
function Obj:best_enemy() return self._enemy end
function Obj:see(o) return true end
function Obj:bone_name(id) return self._bones and self._bones[id] or ("bone_" .. tostring(id)) end

local next_id = 100
function M.spawn(kind, t)
	t = t or {}
	next_id = next_id + 1
	local o = setmetatable({
		_id = t.id or next_id, _sec = t.sec or kind, _pos = t.pos or M.vec(10, 0, 10),
		_name = t.name, _comm = t.comm, _kind = kind, _cond = t.cond,
	}, Obj)
	objects[o._id] = o
	return o
end

---------------------------------------------------------------------------
-- install
---------------------------------------------------------------------------
function M.install(opts)
	opts = opts or {}
	H.install_base()
	for k in pairs(objects) do objects[k] = nil end
	M.news = {}
	M.callbacks = {}
	M.time_ms = 0
	M.start_abs = days_from_civil(2012, 5, 12) * 86400 + 8 * 3600
	M.now_abs = M.start_abs + (opts.offset_sec or 0)
	M.level_name = opts.level or "l01_escape"
	M.weather = opts.weather or "w_rain1"
	M.rain = opts.rain or 0.5
	M.stats = { level_changes = 0, killed_stalkers = 0, killed_monsters = 0, emissions = 0, psi_storms = 0, stashes_found = 0, enemies_surrendered = 0, wounded_helped = 0, items_crafted = 0, self_repairs = 0, tasks_completed = 0 }
	for k, v in pairs(opts.stats or {}) do M.stats[k] = v end
	M.ironman = opts.ironman
	M.goodwill = opts.goodwill or { dolg = 100, bandit = -500 }
	M.companions = {}
	M.surge = false
	M.psi = false

	_G.AC_ID = 0
	_G.vector = function() return M.vec() end
	_G.time_global = function() return M.time_ms end
	-- true while the engine saves for a level transition (_g.script level_changing)
	M.level_changing = false
	_G.level_changing = function() return M.level_changing end
	_G.task = { completed = 1, fail = 2, in_progress = 0 }
	_G.USE_MARSHAL = true

	-- actor
	local actor = setmetatable({
		_id = 0, _sec = "actor", _pos = M.vec(0, 0, 0), _name = opts.name or "Sasha Krot",
		_comm = "actor_stalker", _rank = 0, _money = 2500, _kind = "actor",
		health = 1, psy_health = 1, satiety = 1, radiation = 0, bleeding = 0, power = 1,
	}, Obj)
	objects[0] = actor
	M.actor = actor
	actor._slots = {}
	local ak = M.spawn("wpn_ak74", { sec = "wpn_ak74", cond = 0.8 })
	actor._active = ak
	actor._slots[3] = ak
	actor._belt = { M.spawn("af_medusa", { sec = "af_medusa" }) }
	_G.db = { actor = actor, storage = {} }

	_G.game.get_game_time = function() return ctime(M.now_abs) end
	_G.game.CTime = function() return ctime(0) end
	_G.level = {
		name = function() return M.level_name end,
		present = function() return true end,
		get_time_hours = function() return math.floor((M.now_abs % 86400) / 3600) end,
		get_time_minutes = function() return math.floor((M.now_abs % 3600) / 60) end,
		get_weather = function() return M.weather end,
		rain_factor = function() return M.rain end,
		object_by_id = function(id) return objects[id] end,
		get_start_time = function() return ctime(M.start_abs) end,
	}
	_G.alife = function()
		return { object = function(_, id) local o = objects[id]; if o then return { id = id, community = function() return o._comm end, character_name = function() return o._name end } end end }
	end
	_G.alife_object = function(id) return _G.alife():object(id) end
	_G.alife_storage_manager = { get_state = function() return { ironman = M.ironman } end }
	_G.IsHardcoreMode = function() return M.ironman ~= nil end

	local ini = {
		wpn_ak74 = { inv_name = "AK-74", class = "WP_AK74" },
		wpn_pm = { inv_name = "PM" },
		af_medusa = { inv_name = "Jellyfish", cost = 1500, class = "ARTEFACT" },
		af_fireball = { inv_name = "Fireball", cost = 6000, class = "ARTEFACT" },
		medkit = { inv_name = "Medkit", kind = "i_medical" },
		bread = { inv_name = "Bread", kind = "i_food" },
		bloodsucker_strong = { kind = "SM_BLOODSUCKER", species = "bloodsucker" },
		dog_weak = { kind = "dog", species = "dog" },
		zone_mine_electric = { class = "ZS_MINE" },
	}
	_G.ini_sys = {
		r_string_ex = function(_, s, k) return ini[s] and ini[s][k] and tostring(ini[s][k]) or nil end,
		r_float_ex = function(_, s, k) return ini[s] and tonumber(ini[s][k]) or nil end,
		section_exist = function(_, s) return ini[s] ~= nil end,
	}
	_G.ui_item = { get_sec_name = function(sec) return ini[sec] and ini[sec].inv_name or sec end }
	_G.IsStalker = function(o) return o and (o._kind == "stalker" or o._kind == "actor") end
	_G.IsMonster = function(o) return o and o._kind == "monster" end
	_G.IsArtefact = function(o) return o and o._sec and o._sec:find("^af_") ~= nil end
	_G.IsWeapon = function(o) return o and o._sec and o._sec:find("^wpn_") ~= nil end
	_G.character_community = function(o)
		if not o then return end
		if IsStalker(o) then return o:character_community() end
		return "monster"
	end
	_G.get_actor_true_community = function() return "stalker" end
	_G.relation_registry = { community_goodwill = function(f, id) return M.goodwill[f] or 0 end }
	_G.ranks = { get_obj_rank_name = function(o) return (o._rank or 0) >= 500 and "experienced" or "novice" end }
	_G.game_statistics = {
		get_statistic_count = function(k) return M.stats[k] or 0 end,
		actor_statistics = setmetatable({}, { __index = function(t, k) return { count = M.stats[k] or 0 } end, __pairs = nil }),
		actor_achievements = { geologist = { unlocked = false } },
		get_actor_visited_levels_count = function() return 2 end,
	}
	_G.axr_companions = { companion_squads = M.companions }
	_G.dynamic_news_helper = { GetPointDescription = function(o) return "in Cordon, near the Rookie Village," end }
	_G.actor_status_thirst = { get_water_deprivation = function() return 0.2 end }
	_G.actor_status_sleep = { get_sleep_deprivation = function() return 0.1 end }
	_G.surge_manager = { is_started = function() return M.surge end }
	_G.psi_storm_manager = { is_started = function() return M.psi end }
	_G.task_manager = { get_task_manager = function() return M.tm end }
	M.tm = { task_info = {} }
	_G.ui_mcm = nil
	-- modded exes present (actor_on_death, actor_on_item_buy/sell, actor_on_task_callback),
	-- but no bullet callbacks unless a test asks for them
	_G.callbacks_gameobject = {}
	_G.CBulletOnInit = opts.bullets and function() end or nil

	-- callbacks
	_G.RegisterScriptCallback = function(name, fn)
		M.callbacks[name] = M.callbacks[name] or {}
		M.callbacks[name][fn] = true
	end
	_G.UnregisterScriptCallback = function(name, fn)
		if M.callbacks[name] then M.callbacks[name][fn] = nil end
	end
	_G.SendScriptCallback = function(name, ...)
		for fn in pairs(M.callbacks[name] or {}) do
			if type(fn) == "function" then fn(...) else fn[name](fn, ...) end
		end
	end
	_G.CreateTimeEvent = function(a, b, t, f, ...) M.time_events = M.time_events or {}; table.insert(M.time_events, { f = f, p = { ... } }) end
	_G.RemoveTimeEvent = function() end
	_G.exec_console_cmd = function() end
	_G.bit_or = function(a, b) return a + b end
	_G.FS = { FS_ListFiles = 1, FS_RootOnly = 2 }
end

---------------------------------------------------------------------------
-- extensions for the trilogy mods
---------------------------------------------------------------------------
function M.install_world(opts)
	opts = opts or {}
	M.levels = opts.levels or { [1] = "l01_escape", [2] = "l02_garbage" }
	M.info = {}
	M.story = {}
	M.created = {}
	M.stashes = {}
	M.hits = {}
	M.squads = {}
	_G.SIMBOARD = { squads = M.squads, smarts = {} }
	_G.has_alife_info = function(k) return M.info[k] and true or false end
	_G.give_info = function(k) M.info[k] = true end
	_G.disable_info = function(k) M.info[k] = nil end
	_G.get_object_story_id = function(id) return M.story[id] end
	_G.game_graph = function()
		return { vertex = function(_, gvid) return { level_id = function() return gvid end } end }
	end
	local base_alife = _G.alife
	_G.alife = function()
		local a = base_alife()
		a.level_name = function(_, lid) return M.levels[lid] or M.level_name end
		local base_object = a.object
		a.object = function(self, id)
			local sq = M.squads[id]
			if sq then return sq end
			local o = objects[id]
			if not o then return nil end
			local se = base_object(self, id)
			se.rank = function() return o._rank or 0 end
			se.position = o._pos
			se.m_game_vertex_id = o._gvid or 1
			se.alive = function() return not o._dead end
			se.name = function() return o._sec end
			se.section_name = function() return o._sec end
			se.clsid = function() return o._kind end
			se.character_icon = function() return o._icon or "ui_icon_npc" end
			return se
		end
		return a
	end
	_G.alife_object = function(id) return _G.alife():object(id) end
	-- like the real one: translated only for a few levels, otherwise the internal name
	_G.smart_terrain = { get_smart_terrain_name = function(se) return se and se:name() or "?" end }
	_G.clsid = { smart_terrain = "smart_terrain", script_actor = "actor", online_offline_group_s = "squad" }
	M.medkits = {}
	_G.dialogs = {
		transfer_medkit = function(a, b) table.insert(M.medkits, { a, b }) end,
		transfer_medkit_to_hip = function(a, b) table.insert(M.medkits, { a, b }) end,
	}
	_G.alife_create_item = function(section, owner, t)
		local item = M.spawn(section, { sec = section })
		item._parent = owner and (type(owner.id) == "function" and owner:id() or owner.id)
		table.insert(M.created, item)
		return { id = item._id, section_name = function() return section end }
	end
	_G.alife_release_id = function(id) objects[id] = nil end
	_G.get_object_squad = function(o) return o and o._squad and M.squads[o._squad] or nil end
	_G.hide_hud_inventory = function() end
	_G.game_object = { friend = 0, neutral = 1, enemy = 2 }
	_G.is_squad_monster = { monster = true, monster_predatory_day = true }
	_G.treasure_manager = { create_random_stash = function(no_spot, hint, bonus, spawn_local) table.insert(M.stashes, { hint = hint, local_ = spawn_local }) end }
	_G.xr_wounded = { is_wounded = function(npc) return npc and npc._wounded or false end }
	local HIT = { burn = 0, shock = 1, chemical_burn = 2, radiation = 3, telepatic = 4, wound = 5, fire_wound = 6, strike = 7, explosion = 8 }
	_G.hit = setmetatable(HIT, { __call = function() return {} end })
	M.actor.hit = function(self, h) table.insert(M.hits, h) end
	M.actor._name = opts.name or M.actor._name
end

-- a server squad on level index lvl with the given member game objects
function M.make_squad(t)
	t = t or {}
	next_id = next_id + 1
	local sq = {
		id = t.id or next_id, player_id = t.faction or "stalker", smart_id = t.smart_id,
		assigned_target_id = t.target_id, current_target_id = t.target_id,
		m_game_vertex_id = t.lvl or 1, position = t.pos or M.vec(), members = t.members or {},
		online = t.online ~= false,
	}
	function sq:squad_members()
		local i = 0
		return function()
			i = i + 1
			local o = self.members[i]
			if not o then return nil end
			return { id = o._id, object = _G.alife():object(o._id) }
		end
	end
	function sq:npc_count() return #self.members end
	function sq:commander_id() return self.members[1] and self.members[1]._id end
	function sq:clsid() return "squad" end
	function sq:name() return "squad_" .. self.id end
	M.squads[sq.id] = sq
	for _, o in ipairs(sq.members) do o._squad = sq.id end
	return sq
end

-- a server smart terrain with a display name
function M.make_smart(display, lvl)
	next_id = next_id + 1
	local sm = { id = next_id, _display = display, m_game_vertex_id = lvl or 1 }
	function sm:name() return "smart_" .. self.id end
	function sm:clsid() return "smart_terrain" end
	-- the game names smarts in st_<smart>_name as "Level. Place"
	if display then H.strings["st_smart_" .. sm.id .. "_name"] = "Cordon. " .. display end
	M.squads[sm.id] = sm -- reachable through alife():object
	return sm
end

function M.fire(name, ...) _G.SendScriptCallback(name, ...) end

-- advance time and run update ticks
function M.advance(game_sec, real_ms, steps)
	steps = steps or 1
	for i = 1, steps do
		M.now_abs = M.now_abs + math.floor(game_sec / steps)
		M.time_ms = M.time_ms + math.floor((real_ms or 1000) / steps)
		M.fire("actor_on_update")
	end
end

function M.set_clock(y, m, d, h, mi)
	M.now_abs = days_from_civil(y, m, d) * 86400 + (h or 0) * 3600 + (mi or 0) * 60
end

function M.stalker(name, comm, pos)
	return M.spawn("stalker", { name = name, comm = comm, pos = pos or M.vec(30, 0, 0) })
end
function M.monster(sec, pos)
	return M.spawn("monster", { sec = sec, pos = pos or M.vec(5, 0, 0) })
end

function M.add_companion(name, comm)
	local npc = M.stalker(name, comm)
	local squad = { id = npc._id + 10000 }
	function squad:squad_members()
		local done = false
		return function()
			if done then return nil end
			done = true
			return { id = npc._id, object = { id = npc._id } }
		end
	end
	M.companions[squad.id] = squad
	return npc, squad
end

return M
