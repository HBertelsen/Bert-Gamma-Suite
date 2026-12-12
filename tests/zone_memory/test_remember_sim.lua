-- The Zone Remembers in a simulated game: Invictus, story, growth, chapters, black box,
-- graves and the ghost of the best former life.
local H = require("harness")
local M = require("mock_engine")
local T = {}

local IRONMAN = { uuid = "u1", death_count = 0, death_limit = 1 }

local function boot(opts, before)
	opts = opts or {}
	opts.ironman = opts.ironman == nil and IRONMAN or opts.ironman or nil
	M.install(opts)
	bzm_archive.set_base_path(H.fresh_dir("remember"))
	if before then before() end
	if opts.mcm then
		_G.ui_mcm = { get = function(k) return opts.mcm[k:gsub("^zone_memory/", "")] end }
	end
	bzm_tracker.on_game_start()
	bzm_remember.on_game_start()
	M.fire("load_state", {})
	M.fire("actor_on_first_update")
	M.advance(1, 6000, 6)
	return bzm_tracker.get_run()
end

local function news_with(pat)
	local n = 0
	for _, e in ipairs(M.news) do
		local s = tostring(e[1]) .. " | " .. tostring(e[2])
		if s:find(pat, 1, true) then n = n + 1 end
	end
	return n
end

local function timeline_kind(run, k)
	local out = {}
	for _, e in ipairs(run.timeline) do if e.k == k then out[#out + 1] = e end end
	return out
end

local function no_errors()
	H.eq(H.log_contains("!BZM"), false, table.concat(H.log, " | "))
end

local function die(by)
	M.fire("actor_on_before_hit", { type = 5, power = 0.9, draftsman = by }, 15, { ret_value = true })
	M.fire("actor_on_hit_callback", M.actor, 0.9, M.vec(), by, 15)
	M.actor.health = 0
	M.fire("actor_on_before_death", by:id(), { ret_value = true })
	M.fire("actor_on_death")
end

-------------------------------------------------------------------------------
-- Invictus
-------------------------------------------------------------------------------

function T.invictus_attempt_breaks_once_with_its_reason()
	local run = boot()
	H.eq(run.invictus.attempt, true)
	H.eq(run.invictus.status, "standing")
	M.info.ironman_flag_died = true
	M.advance(1, 6000)
	H.eq(run.invictus.status, "broken")
	H.eq(run.invictus.broken.cond, "died_twice")
	H.eq(run.invictus.broken.day, run.day)
	H.eq(news_with("Invictus"), 1, "one message")
	H.eq(#timeline_kind(run, "invictus_broken"), 1)
	M.advance(1, 6000, 3)
	H.eq(news_with("Invictus"), 1, "never twice")
	no_errors()
end

function T.easy_difficulty_is_no_attempt_and_says_nothing()
	local run = boot({ game_type = 2 })
	H.eq(run.invictus.attempt, false)
	H.eq(run.invictus.status, "broken")
	H.eq(run.invictus.broken.cond, "gameplay")
	H.eq(news_with("Invictus"), 0)
end

function T.achieved_is_celebrated_once()
	local run = boot()
	M.achievements.invictus = true
	M.advance(1, 6000, 2)
	H.eq(run.invictus.status, "achieved")
	H.eq(news_with("Invictus"), 1)
end

function T.invictus_watch_can_be_turned_off()
	local run = boot({ mcm = { invictus = false } })
	H.eq(run.invictus, nil)
end

-------------------------------------------------------------------------------
-- story
-------------------------------------------------------------------------------

function T.a_story_step_is_remembered_with_a_chapter_and_a_message()
	local run = boot()
	M.info.degtyarev_transmission = true
	M.advance(1, 6000)
	H.eq(run.story.oa[1], run.day)
	local tl = timeline_kind(run, "story_step")
	H.eq(#tl, 1)
	H.ok(tl[1].item and tl[1].item ~= "", "step title")
	local last = run.progress.chapters[#run.progress.chapters]
	H.eq(last.reason, "story_step")
	H.eq(last.data.line, "oa")
	H.eq(news_with("Operation Afterglow"), 1)
	no_errors()
end

function T.steps_done_before_install_are_recorded_quietly()
	local run = boot({ offset_sec = 20 * 86400, stats = { level_changes = 9, killed_stalkers = 40 }, info = { mortal_sin_red_forest = true, red_forester_mortal_sin = true, living_legend_doctor = true } })
	H.ok(run.mid_run_install, "installed mid-run")
	H.eq(bzm_story.total_done(run), 3)
	H.eq(news_with("Mortal Sin"), 0, "no flood of messages")
	H.eq(#timeline_kind(run, "story_step"), 0)
	H.eq(#timeline_kind(run, "story_catch_up"), 1)
end

-------------------------------------------------------------------------------
-- growth and chapters
-------------------------------------------------------------------------------

function T.start_chapter_and_a_snapshot_per_day()
	local run = boot()
	H.eq(run.progress.chapters[1].reason, "start")
	H.ok(run.progress.chapters[1].gear, "start loadout")
	H.eq(run.progress.days[1].d, 1)
	bzm_model.kill(run, { cat = "faction", key = "bandit", weapon = "wpn_ak74", dist = 10 })
	M.set_clock(2012, 5, 13, 0, 10)
	M.advance(0, 3000, 3)
	H.eq(run.day, 2)
	local d1 = bzm_progress.at_day(run, 1)
	H.eq(d1.d, 1)
	H.eq(d1.kills, 1, "day 1 closes with its kills")
	H.eq(d1.money, 2500)
	H.ok(d1.worth > 0, "carried value")
	H.ok(d1.pt >= 5 and d1.pt == math.floor(d1.pt), "run time at the end of the day, got " .. tostring(d1.pt))
	H.ok(run.progress.chapters[1].pt ~= nil, "the start chapter has its run time")
end

function T.rank_up_and_a_new_level_open_chapters()
	local run = boot()
	M.actor._rank = 900
	-- the tracker and this module tick in no fixed order: the next tick sees it
	M.advance(2, 12000, 2)
	local ch = run.progress.chapters
	H.eq(ch[#ch].reason, "rank_up")
	bzm_model.enter_level(run, "l02_garbage", run.day)
	M.level_name = "l02_garbage"
	M.advance(2, 12000, 2)
	H.eq(ch[#ch].reason, "new_level")
	H.eq(ch[#ch].data.level, "l02_garbage")
end

function T.a_new_level_after_a_level_change_opens_a_chapter()
	-- a level change reloads every script: the new session must still notice the new level
	local run = boot()
	local m = {}
	M.fire("save_state", m)
	local base = bzm_archive.base_path()
	H.unload_all()
	M.install({ ironman = IRONMAN, level = "l02_garbage" })
	bzm_archive.set_base_path(base)
	bzm_tracker.on_game_start()
	bzm_remember.on_game_start()
	M.fire("load_state", m)
	M.fire("actor_on_first_update")
	M.advance(1, 6000, 6)
	run = bzm_tracker.get_run()
	local ch = run.progress.chapters
	H.eq(ch[#ch].reason, "new_level")
	H.eq(ch[#ch].data.level, "l02_garbage")
	-- and back to a level already seen: nothing new
	m = {}
	M.fire("save_state", m)
	H.unload_all()
	M.install({ ironman = IRONMAN, level = "l01_escape" })
	bzm_archive.set_base_path(base)
	bzm_tracker.on_game_start()
	bzm_remember.on_game_start()
	M.fire("load_state", m)
	M.fire("actor_on_first_update")
	M.advance(1, 6000, 6)
	local n = #bzm_tracker.get_run().progress.chapters
	H.eq(n, #ch, "no chapter for a known level")
end

function T.story_already_done_at_a_new_game_is_recorded_silently()
	-- sandbox and some factions start with the Brain Scorcher off
	local run = boot({ info = { bar_deactivate_radar_done = true } })
	H.eq(bzm_story.total_done(run), 1)
	H.eq(#timeline_kind(run, "story_catch_up"), 0, "nothing to report on day 1")
	for _, c in ipairs(run.progress.chapters) do H.ok(c.reason ~= "story", "no chapter") end
end

function T.slow_bleeding_is_seen_by_the_black_box()
	local run = boot()
	for i = 1, 10 do
		M.actor.health = 1 - i * 0.02
		M.advance(1, 1000)
	end
	local id = run.id
	die(M.monster("dog_weak"))
	local hp = 0
	for _, e in ipairs(bzm_archive.load_run(id).blackbox.events) do if e.k == "hp" then hp = hp + 1 end end
	H.ok(hp >= 3, "health drops of 2 % a second still show, got " .. hp)
end

-------------------------------------------------------------------------------
-- death: last minute
-------------------------------------------------------------------------------

function T.the_last_minute_and_what_was_left_in_the_backpack()
	local run = boot()
	M.actor._inv = { M.spawn("medkit", { sec = "medkit" }), M.spawn("medkit", { sec = "medkit" }), M.spawn("bread", { sec = "bread" }) }
	local dog = M.monster("dog_weak")
	M.fire("actor_on_hit_callback", M.actor, 0.2, M.vec(), dog, 3)
	M.fire("actor_on_item_use", M.spawn("bandage", { sec = "bandage" }), "bandage")
	M.fire("monster_on_death_callback", dog, M.actor)
	local saved_id = run.id
	die(M.monster("bloodsucker_strong"))
	local saved = bzm_archive.load_run(saved_id)
	H.ok(saved.blackbox, "stored with the run")
	local kinds = {}
	for _, e in ipairs(saved.blackbox.events) do kinds[e.k] = (kinds[e.k] or 0) + 1 end
	H.ok(kinds.hit >= 2, "hits")
	H.eq(kinds.use, 1)
	H.eq(kinds.kill, 1)
	local last_hit
	for _, e in ipairs(saved.blackbox.events) do if e.k == "hit" then last_hit = e end end
	H.eq(last_hit.key, "bloodsucker")
	H.eq(saved.blackbox.unused[1].name, "Medkit")
	H.eq(saved.blackbox.unused[1].n, 2)
	H.eq(#saved.blackbox.unused, 1, "food is not medicine")
	H.eq(saved.invictus.status, "fallen")
	H.eq(saved.progress.chapters[#saved.progress.chapters].reason, "death")
	local sum = bzm_archive.load_index(true).runs[1]
	H.eq(sum.invictus, "fallen")
	H.ok(sum.pos, "death position in the index")
	no_errors()
end

function T.death_without_hits_or_backpack()
	local run = boot()
	local id = run.id
	M.actor._inv = {}
	M.actor.health = 0
	M.fire("actor_on_before_death", nil, { ret_value = true })
	M.fire("actor_on_death")
	local saved = bzm_archive.load_run(id)
	H.ok(saved.blackbox, "still a last minute")
	H.eq(#saved.blackbox.unused, 0)
	no_errors()
end

-------------------------------------------------------------------------------
-- former lives: graves and the ghost
-------------------------------------------------------------------------------

local function former(id, name, days, level, pos, story)
	local r = bzm_model.new_run({ id = id, name = name, faction = "dolg", level = "l01_escape", day = 1, created_real = 10, money = 100, rank_name = "veteran" })
	r.status = "dead"
	r.day = days
	r.death = { level = level, pos = pos, day = days, cat = "mutant", key = "chimera" }
	r.story = story
	bzm_archive.save_run(r)
end

function T.the_zone_remembers_where_they_fell()
	local run = boot({}, function()
		former("old1", "Ivan Krotov", 61, "l01_escape", { x = 60, y = 0, z = 0 })
		former("old2", "Far Away", 12, "l02_garbage", { x = 0, y = 0, z = 0 })
	end)
	H.eq(news_with("Ivan Krotov"), 0, "too far yet")
	M.actor._pos = M.vec(45, 0, 0)
	M.advance(1, 6000)
	H.eq(news_with("Ivan Krotov"), 1)
	H.eq(news_with("Far Away"), 0, "another level")
	M.advance(1, 6000, 3)
	H.eq(news_with("Ivan Krotov"), 1, "once")
	H.eq(#timeline_kind(run, "grave"), 1)
end

function T.passing_the_best_former_life()
	local run = boot({}, function()
		former("old1", "Ivan Krotov", 2, "l01_escape", { x = 900, y = 0, z = 0 }, { oa = { [1] = 2 } })
	end)
	H.eq(news_with("longer than Ivan Krotov"), 0)
	M.set_clock(2012, 5, 14, 0, 10)
	M.advance(0, 6000, 2)
	H.eq(run.day, 3)
	H.eq(news_with("longer than Ivan Krotov"), 1)
	M.info.degtyarev_transmission = true
	M.info.degtyarev_rally_point_pda = true
	M.advance(1, 6000)
	H.eq(news_with("Further in the story than Ivan Krotov"), 1)
	M.advance(1, 6000, 3)
	H.eq(news_with("longer than Ivan Krotov"), 1, "once")
end

function T.everything_off()
	local run = boot({ mcm = { invictus = false, ghost = false, graves = false, blackbox = false } }, function()
		former("old1", "Ivan Krotov", 1, "l01_escape", { x = 1, y = 0, z = 0 })
	end)
	M.set_clock(2012, 5, 14, 0, 10)
	M.advance(0, 6000, 2)
	H.eq(news_with("Ivan Krotov"), 0)
	local id = run.id
	die(M.monster("dog_weak"))
	H.eq(bzm_archive.load_run(id).blackbox, nil)
end

return T
