local H = require("harness")
local M = require("mock_engine")
local U = require("ui_mock")
local T = {}

local function boot(opts, m_data)
	opts = opts or {}
	rawset(_G, "bzm_tracker", nil)
	rawset(_G, "bzm_archive", nil)
	M.install(opts)
	M.install_world(opts)
	U.install_ui()
	local values = { ["dreams/chance"] = 100 }
	for k, v in pairs(opts.mcm or {}) do values["dreams/" .. k] = v end
	_G.ui_mcm = { get = function(k) return values[k] end }
	math.randomseed(opts.seed or 3)
	bdr_dreams.on_game_start()
	M.fire("load_state", m_data or {})
	M.fire("actor_on_first_update")
end

local function no_errors()
	H.eq(H.log_contains("!BDR"), false, table.concat(H.log, " | "))
end

-- sleep: the engine sets sleep_active, sends actor_on_sleep mid-sleep, clears it on waking
local function sleep(hours)
	M.info.sleep_active = true
	M.fire("actor_on_sleep", hours)
	M.advance(hours * 3600, 500)
end

local function wake()
	M.info.sleep_active = nil
	M.advance(3, 3000, 3)
end

local function shown()
	local d = ui_bdr_dream.get_dialog()
	return d and d:IsShown() or false
end

function T.memory_from_what_happens()
	boot()
	M.actor._money = 1000
	M.advance(1, 2500)
	M.fire("monster_on_death_callback", M.monster("bloodsucker_strong"), M.actor)
	M.fire("npc_on_death_callback", M.stalker("Bandit Bob", "bandit"), M.actor)
	M.fire("npc_on_death_callback", M.stalker("Not Mine", "dolg"), M.monster("dog_weak"))
	local comp = M.add_companion("Petro", "stalker")
	local csq = M.companions[next(M.companions)]
	comp._squad = csq.id
	M.squads[csq.id] = csq
	M.fire("npc_on_death_callback", comp, M.monster("dog_weak"))
	M.fire("actor_on_item_take", M.spawn("af_medusa", { sec = "af_medusa" }))
	M.actor._money = 6000
	M.rain = 0.8
	M.fire("actor_on_before_hit", { draftsman = M.monster("bloodsucker_strong"), type = 5 }, 1, {})
	M.actor.health = 0.1
	M.advance(1, 2500)
	M.actor.health = 1
	local s = bdr_memory.signals(bdr_dreams.get_data().mem, 1)
	H.eq(s.kills_mutant[1].key, "bloodsucker")
	H.eq(s.kills_human[1].key, "bandit")
	H.eq(s.human_total, 1, "only our own kills")
	H.eq(s.companion_dead, "Petro")
	H.eq(s.artefact, "Jellyfish")
	H.eq(s.neardeath.cat, "mutant")
	H.eq(s.neardeath.key, "bloodsucker")
	H.eq(s.places[1], "l01_escape")
	H.ok(s.rain)
	H.eq(s.money, 5000)
	no_errors()
end

function T.dream_waits_until_waking_and_shows_once()
	boot()
	sleep(6)
	H.ok(bdr_dreams.pending(), "dream queued")
	M.advance(1, 5000)
	H.eq(shown(), false, "never on top of the sleep screen")
	wake()
	H.ok(shown(), "shown after waking")
	H.eq(bdr_dreams.pending(), nil)
	ui_bdr_dream.get_dialog():Close()
	M.advance(1, 5000, 3)
	H.eq(shown(), false, "only once")
	H.eq(bdr_dreams.get_data().count, 1)
	no_errors()
end

function T.short_naps_and_zero_chance_are_dreamless()
	boot()
	sleep(2)
	wake()
	H.eq(bdr_dreams.pending(), nil)
	H.eq(shown(), false)
	H.unload_all()
	boot({ mcm = { chance = 0 } })
	sleep(8)
	wake()
	H.eq(shown(), false)
end

function T.second_sleep_callback_does_not_replace_the_dream()
	boot()
	M.info.sleep_active = true
	M.fire("actor_on_sleep", 6)
	local first = bdr_dreams.pending()
	M.fire("actor_on_sleep", 6)
	H.ok(bdr_dreams.pending() == first)
end

local function nightmare_setup(opts)
	boot(opts)
	bdr_weaver.NIGHTMARE_CHANCE = 100
	bdr_weaver.STRANGE_CHANCE = 0
	M.fire("actor_on_before_hit", { draftsman = M.monster("bloodsucker_strong"), type = 5 }, 1, {})
	M.actor.health = 0.1
	M.advance(1, 2500)
	M.actor.health = 1
end

function T.nightmare_costs_psy_only_when_enabled()
	nightmare_setup()
	sleep(6)
	wake()
	H.eq(bdr_dreams.get_data().last.mood, "nightmare")
	H.eq(#M.hits, 1, "psy hit")
	H.eq(M.hits[1].type, hit.telepatic)
	H.ok(M.hits[1].power > 0 and M.hits[1].power <= 0.5)
	H.unload_all()
	nightmare_setup({ mcm = { psy_cost = false } })
	sleep(6)
	wake()
	H.eq(bdr_dreams.get_data().last.mood, "nightmare")
	H.eq(#M.hits, 0, "disabled")
end

function T.zone_memory_journal_and_fallen_characters()
	boot({ mcm = { fallen_chance = 100 } })
	local entries = {}
	_G.bzm_tracker = {
		add_entry = function(kind, text) entries[#entries + 1] = { kind = kind, text = text } end,
		get_run = function() return { id = "run_now" } end,
	}
	_G.bzm_archive = { load_index = function() return { runs = {
		{ id = "run_now", name = "Sasha Krot", status = "active" },
		{ id = "run_old", name = "Ivan Krotov", status = "dead", level = "l02_garbage" },
	} } end }
	sleep(6)
	wake()
	local s = bdr_dreams.last_signals()
	H.eq(s.fallen.name, "Ivan Krotov", "an earlier character, never the current one")
	H.eq(#entries, 1)
	H.eq(entries[1].kind, "dream")
	H.ok(#entries[1].text > 40)
	no_errors()
end

function T.without_zone_memory_or_mcm_no_errors()
	boot()
	_G.ui_mcm = nil
	M.fire("monster_on_death_callback", M.monster("dog_weak"), M.actor)
	M.info.sleep_active = true
	M.fire("actor_on_sleep", 6)
	M.advance(3600, 500)
	wake()
	no_errors()
end

function T.save_and_load_keep_memory_and_last_dream()
	boot()
	M.fire("monster_on_death_callback", M.monster("bloodsucker_strong"), M.actor)
	sleep(6)
	wake()
	local m = {}
	M.fire("save_state", m)
	H.ok(m.bdr and m.bdr.mem and #m.bdr.mem.events > 0, "saved")
	H.unload_all()
	boot({}, m)
	H.ok(bdr_dreams.get_data().last, "last dream kept")
	H.eq(bdr_dreams.pending(), nil, "nothing pending after load")
end

function T.dream_screen_closes_on_key_after_grace_or_by_itself()
	boot()
	U.reset_requests()
	local dlg = ui_bdr_dream.open({ mood = "peace", title = "A Quiet Dream", text = "Snow on a quiet courtyard." })
	local missing = U.missing_nodes("ui_bdr.xml", H.ROOT .. "/configs/ui/ui_bdr.xml")
	H.ok(#U.requested >= 5)
	H.eq(#missing, 0, "missing nodes: " .. table.concat(missing, ", "))
	H.ok(dlg:IsShown())
	dlg:OnKeyboard(57, ui_events.WINDOW_KEY_PRESSED)
	H.ok(dlg:IsShown(), "grace time: the key you woke up with does not close it")
	M.time_ms = M.time_ms + 2000
	dlg:OnKeyboard(57, ui_events.WINDOW_KEY_PRESSED)
	H.eq(dlg:IsShown(), false)
	ui_bdr_dream.open({ title = "x", text = "y" })
	M.time_ms = M.time_ms + ui_bdr_dream.AUTO_CLOSE_MS + 1
	dlg:Update()
	H.eq(dlg:IsShown(), false, "closes by itself")
end

function T.last_dream_hotkey()
	boot({ mcm = { last_dream_key = 44 } })
	sleep(6)
	wake()
	ui_bdr_dream.get_dialog():Close()
	M.fire("on_key_press", 44)
	H.ok(shown())
end

function T.strings_exist_for_every_ui_and_mcm_id()
	H.load_strings()
	local missing = {}
	local function need(id) if not H.strings[id] then missing[#missing + 1] = id end end
	local x = io.open(H.ROOT .. "/configs/ui/ui_bdr.xml"):read("*a")
	for id in x:gmatch(">(ui_bdr_[%w_]+)<") do need(id) end
	local mcm = bdr_mcm.on_mcm_load()
	need("ui_mcm_menu_dreams")
	for _, o in ipairs(mcm.gr) do
		if o.type ~= "slide" then
			need("ui_mcm_dreams_" .. o.id)
			need("ui_mcm_dreams_" .. o.id .. "_desc")
		end
		if o.def ~= nil then H.eq(bdr_mcm.DEFAULTS[o.id], o.def) end
	end
	H.eq(#missing, 0, "missing: " .. table.concat(missing, ", "))
end

function T.sleeping_bag_and_forced_sleep_wait_for_the_wake_up_too()
	boot()
	-- sleeping bags, tents and fatigue never set sleep_active; every sleep path gives
	-- actor_is_sleeping until the wake-up effector has finished
	M.info.actor_is_sleeping = true
	M.fire("actor_on_sleep", 6)
	M.advance(6 * 3600, 500)
	M.advance(1, 5000, 3)
	H.eq(shown(), false, "not during the wake-up animation")
	M.info.actor_is_sleeping = nil
	M.advance(3, 3000, 3)
	H.ok(shown(), "after waking")
end

function T.a_companion_killed_by_an_anomaly_is_remembered_once()
	boot()
	local comp, csq = M.add_companion("Petro", "stalker")
	M.squads[csq.id] = csq
	comp._squad = csq.id
	-- anomalies kill without a stalker or monster killer: only squad_on_npc_death reports it
	local function count()
		local n = 0
		for _, e in ipairs(bdr_dreams.get_data().mem.events) do
			if e.k == "companion" then n = n + 1 end
		end
		return n
	end
	M.fire("squad_on_npc_death", csq, _G.alife():object(comp._id), nil)
	H.eq(count(), 1, "remembered from the squad callback alone")
	M.fire("npc_on_death_callback", comp, M.monster("dog_weak"))
	H.eq(count(), 1, "not twice")
	H.eq(bdr_memory.signals(bdr_dreams.get_data().mem, 1).companion_dead, "Petro")
end

return T
