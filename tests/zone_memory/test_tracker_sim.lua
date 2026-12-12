local H = require("harness")
local M = require("mock_engine")
local T = {}

local dir

local function boot(opts, m_data)
	M.install(opts)
	dir = H.fresh_dir("sim")
	bzm_archive.set_base_path(dir)
	bzm_tracker.on_game_start()
	M.fire("load_state", m_data or {})
	M.fire("actor_on_first_update")
	return bzm_tracker.get_run()
end

local function reboot(m_data, opts)
	-- same Lua state is gone after a load in the real game; emulate by reloading modules
	local base = dir
	H.unload_all()
	M.install(opts)
	bzm_archive.set_base_path(base)
	bzm_tracker.on_game_start()
	M.fire("load_state", m_data)
	M.fire("actor_on_first_update")
	return bzm_tracker.get_run()
end

local function play_day_one()
	local actor = M.actor
	-- walk 300 m
	for i = 1, 30 do
		actor._pos = M.vec(actor._pos.x + 10, 0, 0)
		M.advance(10, 1000)
	end
	-- kill a bandit with a headshot
	local bandit = M.stalker("Vasya Gnoy", "bandit", M.vec(actor._pos.x + 40, 0, 0))
	M.fire("actor_on_weapon_fired", actor, actor._active, 29, 0, 0, 0)
	M.fire("npc_on_hit_callback", bandit, 0.9, M.vec(), actor, 15)
	bandit._dead = true
	M.fire("npc_on_death_callback", bandit, actor)
	-- a dog bites me
	local dog = M.monster("dog_weak")
	M.fire("actor_on_before_hit", { type = 5, power = 0.3, draftsman = dog }, 3, { ret_value = true })
	M.fire("actor_on_hit_callback", actor, 0.3, M.vec(), dog, 3)
	dog._dead = true
	M.fire("monster_on_death_callback", dog, actor)
	-- trade and a task
	local sid = M.stalker("Sidorovich", "trader")
	M.fire("actor_on_item_buy", M.spawn("bread", { sec = "bread" }), 300, sid)
	M.fire("actor_on_item_sell", M.spawn("af_fireball", { sec = "af_fireball" }), 4000, sid)
	M.tm.task_info["t1"] = { task_giver_id = sid._id }
	M.fire("actor_on_task_callback", { get_id = function() return "t1" end }, task.completed, M.tm, "t1")
	-- found an artefact
	M.fire("actor_on_item_take", M.spawn("af_medusa", { sec = "af_medusa" }))
	-- ate something
	M.fire("actor_on_item_use", M.spawn("bread", { sec = "bread" }), "bread")
end

local function to_next_day(m_day)
	M.set_clock(2012, 5, m_day, 0, 10)
	M.advance(0, 3000, 3)
end

function T.ironman_run_from_start_to_death()
	local run = boot({ ironman = { uuid = "u1", death_count = 0, death_limit = 1 } })
	H.ok(run, "run created")
	H.eq(run.status, "active")
	H.eq(run.mode.ironman, true)
	H.eq(run.mid_run_install, false)
	H.eq(run.day, 1)
	H.eq(run.who.name, "Sasha Krot")
	H.eq(run.who.faction, "stalker")
	H.ok(run.seen.levels.l01_escape, "start level visited")

	play_day_one()
	H.eq(run.factions.bandit.kills, 1)
	H.eq(run.weapons.wpn_ak74.kills, 2, "bandit and dog both killed with the AK")
	H.eq(run.weapons.wpn_ak74.shots, 1)
	H.eq(run.weapons.wpn_ak74.headshots, 1, "headshot via hit bone")
	H.eq(run.mutants.blind_dog.kills, 1)
	H.eq(run.mutants.blind_dog.taken, 0.3)
	H.eq(run.body.by_part.leftleg, 0.3)
	H.eq(run.body.by_type.wound, 0.3)
	H.eq(run.econ.spent, 300)
	H.eq(run.econ.earned, 4000)
	H.eq(run.econ.traders.Sidorovich.sold, 4000)
	H.eq(run.factions.trader.tasks, 1)
	H.eq(run.econ.artefacts.af_medusa, 1)
	H.eq(run.body.food.bread, 1)
	H.ok(run.travel.meters >= 250 and run.travel.meters <= 310, "walked ~300m, got " .. run.travel.meters)
	H.ok(run.places.l01_escape.secs >= 30, "time on level counted")
	H.ok(run.playtime_s >= 30, "playtime counted")

	-- level change: level_changing() is true in the transition save
	M.level_changing = true
	local m = {}
	M.fire("save_state", m)
	M.fire("on_level_changing")
	H.ok(m.bzm_run, "saved into m_data")
	run = reboot(m, { ironman = { uuid = "u1", death_count = 0, death_limit = 1 }, level = "l02_garbage" })
	H.eq(run.places.l02_garbage.visits, 1)
	H.eq(run.places.l01_escape.visits, 1, "reload on same run did not double count")
	H.eq(run.factions.bandit.kills, 1, "state survived save/load")

	to_next_day(13)
	H.eq(run.day, 2)
	H.eq(#run.journal, 1)
	H.eq(run.journal[1].day, 1)
	H.eq(run.journal[1].kind, "day")
	to_next_day(14)
	to_next_day(15)
	H.eq(run.day, 4)
	H.eq(#run.journal, 3, "one entry per closed day")

	-- save mirrors to the archive
	M.fire("save_state", {})
	local idx = bzm_archive.load_index(true)
	H.eq(#idx.runs, 1)
	H.eq(idx.runs[1].status, "active")

	-- death by bloodsucker
	local bs = M.monster("bloodsucker_strong")
	M.fire("actor_on_before_hit", { type = 5, power = 0.9, draftsman = bs }, 15, { ret_value = true })
	M.fire("actor_on_hit_callback", M.actor, 0.9, M.vec(), bs, 15)
	M.actor.health = 0
	local flags = { ret_value = true }
	M.fire("actor_on_before_death", bs:id(), flags)
	M.fire("actor_on_death")
	idx = bzm_archive.load_index(true)
	H.eq(idx.runs[1].status, "dead")
	local saved = bzm_archive.load_run(run.id)
	H.eq(saved.status, "dead")
	H.eq(saved.death.cat, "mutant")
	H.eq(saved.death.key, "bloodsucker")
	H.eq(saved.death.level, "l02_garbage")
	H.ok(saved.death.gear and #saved.death.gear >= 1, "gear snapshot")
	H.eq(saved.journal[#saved.journal].kind, "last")
	H.eq(#saved.journal, 4)
	H.ok(type(saved.obituary) == "string", "obituary stored")
	H.eq(saved.mutants.bloodsucker.killed_by, 1)
	H.ok(saved.legacy and saved.legacy.level == "l02_garbage", "legacy stored")
	H.ok(saved.ended_real ~= nil, "ended")
end

function T.ironman_extra_life_keeps_run_active_and_reconciles()
	local im = { uuid = "u2", death_count = 0, death_limit = 2 }
	local run = boot({ ironman = im })
	local m = {}
	M.fire("save_state", m)
	local bs = M.monster("bloodsucker_strong")
	M.fire("actor_on_before_death", bs:id(), { ret_value = true })
	M.fire("actor_on_death")
	local idx = bzm_archive.load_index(true)
	H.eq(idx.runs[1].status, "active", "not final")
	H.eq(idx.runs[1].lives_lost, 1)
	-- player continues from the save made before death
	run = reboot(m, { ironman = { uuid = "u2", death_count = 1, death_limit = 2 } })
	H.eq(run.mode.lives_lost, 1, "reconciled from archive")
	local found = false
	for _, e in ipairs(run.timeline) do if e.k == "life_lost" then found = true end end
	H.ok(found, "life_lost on the timeline")
	H.eq(run.buf.lives_lost, 1, "journal will mention it")
end

function T.mid_run_install_is_flagged()
	local run = boot({ stats = { level_changes = 4, killed_stalkers = 12 }, offset_sec = 9 * 86400 })
	H.eq(run.mid_run_install, true)
	H.eq(run.day, 10, "zone day from game start date")
end

function T.normal_run_reload_does_not_duplicate()
	local run = boot({})
	local id = run.id
	local m = {}
	M.fire("save_state", m)
	run = reboot(m, {})
	H.eq(run.id, id)
	M.fire("save_state", {})
	H.eq(#bzm_archive.load_index(true).runs, 1)
	-- a death in a normal run is a lost life, the run stays active
	M.fire("actor_on_before_death", 0, { ret_value = true })
	M.fire("actor_on_death")
	local idx = bzm_archive.load_index(true)
	H.eq(idx.runs[1].status, "active")
	H.eq(idx.runs[1].lives_lost, 1)
end

function T.retire_archives_and_stops()
	local run = boot({})
	bzm_tracker.retire()
	local saved = bzm_archive.load_run(run.id)
	H.eq(saved.status, "retired")
	H.ok(type(saved.obituary) == "string")
	H.eq(bzm_archive.load_index(true).runs[1].status, "retired")
end

function T.player_notes_are_added()
	local run = boot({})
	bzm_tracker.add_note("Hid the good rifle under the bridge.")
	H.eq(run.journal[1].kind, "note")
	H.eq(run.journal[1].text, "Hid the good rifle under the bridge.")
	bzm_tracker.add_note("   ")
	H.eq(#run.journal, 1, "blank note ignored")
end

function T.other_addons_add_journal_entries_and_timeline_events()
	local run = boot({})
	H.ok(bzm_tracker.add_entry("dream", "You are standing in a forest that used to be a room."))
	H.ok(bzm_tracker.add_entry("found_note", "Found a note on Vasya's body: we were heading north."))
	H.ok(bzm_tracker.add_entry("weird_kind", "Unknown kinds become notes."))
	H.eq(bzm_tracker.add_entry("dream", "  "), false, "blank ignored")
	H.eq(run.journal[1].kind, "dream")
	H.eq(run.journal[2].kind, "found_note")
	H.eq(run.journal[3].kind, "note")
	local n = #run.timeline
	H.ok(bzm_tracker.add_timeline("acquaintance_died", { name = "Vasya Gnoy", level = "l02_garbage", junk = {} }))
	H.eq(#run.timeline, n + 1)
	local e = run.timeline[#run.timeline]
	H.eq(e.k, "acquaintance_died")
	H.eq(e.name, "Vasya Gnoy")
	H.eq(e.junk, nil, "only plain values are kept")
	H.eq(e.day, run.day)
	H.eq(bzm_tracker.add_timeline("death", { level = "x" }), false, "addons cannot fake core events")
end

function T.companion_join_and_loss_are_detected()
	local run = boot({})
	local npc = M.add_companion("Petro", "stalker")
	M.advance(5, 6000)
	H.eq(run.buf.companions_new[1], "Petro")
	npc._dead = true
	for k in pairs(M.companions) do M.companions[k] = nil end
	M.advance(5, 6000)
	H.eq(run.buf.companions_lost[1], "Petro")
end

function T.callback_errors_never_escape()
	local run = boot({})
	-- garbage arguments must not raise
	M.fire("npc_on_death_callback", nil, nil)
	M.fire("actor_on_hit_callback", nil, "x", nil, {}, nil)
	M.fire("actor_on_item_take", {})
	H.ok(true)
end

function T.mcm_defaults_and_overrides()
	M.install({})
	H.eq(bzm_mcm.get("journal"), true)
	H.eq(bzm_mcm.get("journal_events"), 4)
	H.eq(bzm_mcm.get("journal_key"), -1)
	_G.ui_mcm = { get = function(k) if k == "zone_memory/journal_events" then return 6 end end }
	H.eq(bzm_mcm.get("journal_events"), 6)
	H.eq(bzm_mcm.get("notify"), true, "falls back when MCM has no value")
	local op = bzm_mcm.on_mcm_load()
	H.eq(op.id, "zone_memory")
	local ids = {}
	for _, o in ipairs(op.gr) do ids[o.id] = true end
	for _, k in ipairs({ "journal", "quiet_days", "notify", "journal_events", "journal_key", "pda_tab", "count_deaths", "rumours", "archive_interval", "debug" }) do
		H.ok(ids[k], "mcm option " .. k)
		H.ok(H.strings["ui_mcm_zone_memory_" .. k], "mcm string for " .. k)
	end
	H.ok(H.strings["ui_mcm_menu_zone_memory"], "mcm menu name")
	-- every option has its text, every list entry its label; the timer lines start off
	for _, o in ipairs(op.gr) do
		if o.type == "desc" or o.type == "slide" then
			H.ok(H.strings[o.text], "mcm text " .. tostring(o.text))
		else
			H.ok(H.strings["ui_mcm_zone_memory_" .. o.id], "mcm string for " .. o.id)
		end
		for _, c in ipairs(o.content or {}) do
			H.ok(H.strings["ui_mcm_lst_" .. c[2]], "list label " .. c[2])
			H.ok(c[1] ~= nil)
		end
		if o.id:find("^hud_") and o.type == "check" then H.eq(o.def, false, o.id .. " off by default") end
		if o.def ~= nil and o.type ~= "desc" then H.eq(o.def, bzm_mcm.DEFAULTS[o.id], "default of " .. o.id) end
	end
	H.eq(op.gr[#op.gr].id, "debug", "debug stays last")
	H.eq(bzm_mcm.get("timer"), true, "the timer is on by default")
end

function T.rumours_of_the_fallen_reach_a_new_character()
	-- an earlier character died in Cordon
	M.install({})
	local dir = H.fresh_dir("rumour")
	bzm_archive.set_base_path(dir)
	local old = bzm_model.new_run({ id = "old1", name = "Vasya Old", faction = "stalker", level = "l01_escape", day = 1 })
	old.status = "dead"
	old.day = 12
	old.death = { cat = "mutant", key = "bloodsucker", level = "l01_escape", place = "in Cordon, near the bridge", hour = 1, minute = 0 }
	old.ended_real = 5
	bzm_archive.save_run(old)
	-- a new run starts in Cordon
	H.unload_all()
	M.install({ level = "l01_escape" })
	bzm_archive.set_base_path(dir)
	bzm_tracker.on_game_start()
	M.fire("load_state", {})
	M.fire("actor_on_first_update")
	for _, ev in ipairs(M.time_events or {}) do ev.f(unpack(ev.p)) end
	H.eq(#M.news, 1, "one rumour")
	H.contains(M.news[1][2], "Vasya Old")
	-- not repeated on the next visit
	local run = bzm_tracker.get_run()
	H.ok(run.flags.rumoured.old1, "remembered")
	M.time_events = {}
	M.news = {}
	bzm_rumours.on_level_enter(run)
	for _, ev in ipairs(M.time_events or {}) do ev.f(unpack(ev.p)) end
	H.eq(#M.news, 0, "told once")
end

function T.achievements_use_the_game_name()
	local run = boot({})
	H.strings["st_achievement_15_name"] = "Bookworm Food"
	M.fire("actor_on_achievement_earned", "bookworm_food", "st_achievement_15_unlock")
	H.eq(run.buf.achievements[1], "Bookworm Food")
end

function T.save_without_data_adopts_the_archived_ironman_run()
	-- installed mid-run, archived, then the player reloads a save from before the install
	local im = { uuid = "u77", death_count = 0, death_limit = 1 }
	local run = boot({ ironman = im, stats = { level_changes = 3 } })
	local id = run.id
	bzm_model.kill(run, { cat = "faction", key = "bandit", weapon = "w", dist = 5 })
	M.fire("save_state", {})
	run = reboot({}, { ironman = im, stats = { level_changes = 3 } })
	H.eq(run.id, id, "same run adopted")
	H.eq(run.factions.bandit.kills, 1, "data kept")
	H.eq(#bzm_archive.load_index(true).runs, 1, "no duplicate")
end

function T.save_without_data_adopts_a_normal_mid_run_by_name_and_game_start()
	local run = boot({ stats = { level_changes = 3 } })
	local id = run.id
	M.fire("save_state", {})
	run = reboot({}, { stats = { level_changes = 3 } })
	H.eq(run.id, id, "adopted")
	-- a brand new game with the same name must NOT adopt
	run = reboot({}, { stats = { level_changes = 0 } })
	H.ok(run.id ~= id, "new game gets a new run")
end

function T.rumour_errors_are_guarded()
	M.install({})
	local dir = H.fresh_dir("rumour_guard")
	bzm_archive.set_base_path(dir)
	local old = bzm_model.new_run({ id = "o2", name = "Old", faction = "stalker", level = "l01_escape", day = 1 })
	old.status = "dead"; old.death = { cat = "mutant", key = "dog", level = "l01_escape" }; old.ended_real = 1
	bzm_archive.save_run(old)
	H.unload_all()
	M.install({ level = "l01_escape" })
	bzm_archive.set_base_path(dir)
	bzm_tracker.on_game_start()
	M.fire("load_state", {})
	M.fire("actor_on_first_update")
	bzm_obituary.killer_text = function() error("boom") end
	for _, ev in ipairs(M.time_events or {}) do
		local ok, res = pcall(ev.f, unpack(ev.p))
		H.ok(ok, "time event must not raise")
		H.eq(res, true, "and must finish")
	end
	H.ok(H.log_contains("!BZM"), "logged")
end

function T.run_timer_counts_sessions_saves_and_skips_gaps()
	local IM = { ironman = { uuid = "u1", death_count = 0, death_limit = 1 } }
	local run = boot(IM)
	H.eq(run.timer.sessions, 1, "a new run is session one")
	M.advance(0, 4000, 4)
	H.ok(run.playtime_s >= 3.9, "play counted")
	-- the player saves
	local m = {}
	M.fire("save_state", m)
	local manual = { bzm_run = bzm_util.deep_copy(m.bzm_run) }
	H.eq(run.timer.saves, 1)
	-- a level change: level_changing() is true in the transition save, which is not counted
	M.level_changing = true
	local m2 = {}
	M.fire("save_state", m2)
	M.fire("on_level_changing")
	H.eq(run.timer.saves, 1, "transition save not counted")
	local trans = { bzm_run = bzm_util.deep_copy(m2.bzm_run) }
	local trans_file = bzm_util.deep_copy(m2.bzm_run) -- the same save, loaded again later
	IM.level = "l02_garbage"
	run = reboot(trans, IM)
	H.eq(run.timer.sessions, 1, "a level change is the same session")
	H.eq(run.timer.changing, nil, "mark cleared")
	-- the autosave of that level change, loaded again (after a death, say): a new session
	H.ok(trans_file.timer.changing and trans_file.timer.token, "the saved file carries the mark")
	local again = reboot({ bzm_run = trans_file }, IM)
	H.eq(again.timer.sessions, 2, "the token was used up by the first load")
	-- later, the player loads the manual save: a new session
	IM.level = nil
	run = reboot(manual, IM)
	H.eq(run.timer.sessions, 2)
	H.eq(run.timer.saves, 1)
	-- a 30 s frame gap (pause, hitch) is not play
	M.advance(0, 1000, 1)
	local before = run.playtime_s
	M.advance(0, 30000, 1)
	H.ok(run.playtime_s - before < 0.001, "gap skipped")
	M.advance(0, 10000, 10)
	H.ok(run.timer.longest >= 9, "longest session kept, got " .. tostring(run.timer.longest))
	H.eq(H.log_contains("!BZM"), false, table.concat(H.log, " | "))
end

return T
