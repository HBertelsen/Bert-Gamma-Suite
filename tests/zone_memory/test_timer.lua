-- The run timer: clock, sessions, saves, HUD lines (bzm_timer, pure Lua)
local H = require("harness")
local T = {}

local function run(pt)
	local r = bzm_model.new_run({ id = "r1", name = "Krot", day = 1, money = 500 })
	r.playtime_s = pt or 0
	return r
end

function T.clock_counts_hours_past_a_day()
	H.eq(bzm_timer.clock(0, true), "0:00:00")
	H.eq(bzm_timer.clock(59.9, true), "0:00:59")
	H.eq(bzm_timer.clock(3600 + 61, true), "1:01:01")
	H.eq(bzm_timer.clock(47 * 3600 + 12 * 60 + 9, true), "47:12:09")
	H.eq(bzm_timer.clock(125 * 3600, false), "125:00")
	H.eq(bzm_timer.clock(nil, true), "0:00:00")
	H.eq(bzm_timer.clock(-5, true), "0:00:00")
end

function T.a_new_run_starts_session_one()
	local r = run(0)
	H.eq(bzm_timer.begin(r, 1000), "new")
	H.eq(r.timer.sessions, 1)
	H.eq(r.timer.session_pt0, 0)
	H.eq(bzm_timer.session_s(r), 0)
end

-- begin(run, now, token found on disk, process clock); changing(run, now, token, clock)
function T.loading_a_save_is_a_new_session_a_level_change_is_not()
	local r = run(0)
	bzm_timer.begin(r, 1000, nil, 5)
	r.playtime_s = 600
	bzm_timer.changing(r, 1600, "tokA", 600)
	H.eq(bzm_timer.begin(r, 1630, "tokA", 630), "same", "level change")
	H.eq(r.timer.sessions, 1)
	H.eq(r.timer.changing, nil, "mark cleared")
	H.eq(r.timer.token, nil, "token cleared")
	H.eq(bzm_timer.session_s(r), 600)
	r.playtime_s = 900
	H.eq(bzm_timer.begin(r, 5000, nil, 4000), "new", "loaded later")
	H.eq(r.timer.sessions, 2)
	H.eq(r.timer.session_pt0, 900)
	-- an old level-change mark (an autosave loaded much later) is a new session
	bzm_timer.changing(r, 6000, "tokB", 5000)
	H.eq(bzm_timer.begin(r, 6000 + bzm_timer.CHANGE_WINDOW + 1, "tokB", 5600), "new")
	H.eq(r.timer.sessions, 3)
end

function T.the_transition_save_loaded_again_is_a_new_session()
	-- level change, then death a few minutes later and the autosave of the change loaded:
	-- the first load used the token up
	local r = run(0)
	bzm_timer.begin(r, 0, nil, 1)
	bzm_timer.changing(r, 100, "tokA", 100)
	local saved = bzm_util.deep_copy(r)
	H.eq(bzm_timer.begin(r, 130, "tokA", 130), "same")
	H.eq(bzm_timer.begin(saved, 300, nil, 300), "new", "token already taken")
	H.eq(saved.timer.sessions, 2)
	-- another run's token does not count either
	local r2 = run(0)
	bzm_timer.begin(r2, 0, nil, 1)
	bzm_timer.changing(r2, 100, "mine", 100)
	H.eq(bzm_timer.begin(r2, 120, "someone_else", 120), "new")
end

function T.a_restart_after_a_crash_is_a_new_session()
	-- the game crashed while loading the new level; restarted and loaded the autosave quickly:
	-- the process clock went back
	local r = run(0)
	bzm_timer.begin(r, 0, nil, 1)
	bzm_timer.changing(r, 100, "tokA", 2400)
	H.eq(bzm_timer.begin(r, 200, "tokA", 90), "new")
	-- without a process clock (nil) the token and the window decide
	bzm_timer.changing(r, 300, "tokB", nil)
	H.eq(bzm_timer.begin(r, 320, "tokB", nil), "same")
end

function T.longest_session_is_kept()
	local r = run(0)
	bzm_timer.begin(r, 0)
	r.playtime_s = 3000
	bzm_timer.tick(r)
	H.eq(r.timer.longest, 3000)
	bzm_timer.begin(r, 99999)
	r.playtime_s = 3500
	bzm_timer.tick(r)
	H.eq(r.timer.longest, 3000, "a shorter session does not replace it")
	H.eq(bzm_timer.session_s(r), 500)
end

function T.saves_count_but_not_during_a_level_change()
	local r = run(0)
	bzm_timer.begin(r, 0)
	bzm_timer.saved(r)
	bzm_timer.saved(r)
	H.eq(r.timer.saves, 2)
	bzm_timer.changing(r, 50, "tok", 50)
	bzm_timer.saved(r)
	H.eq(r.timer.saves, 2, "the transition save is not counted")
end

function T.old_runs_without_a_timer_record_work()
	local r = run(120)
	H.eq(bzm_timer.session_s(r), 120)
	bzm_timer.tick(r)
	bzm_timer.saved(r)
	H.eq(r.timer.saves, 1)
end

function T.per_zone_day()
	local r = run(7200)
	r.day = 4
	H.eq(bzm_timer.per_day(r), 1800)
	r.who.start_day = 3
	H.eq(bzm_timer.per_day(r), 3600)
end

function T.lines_are_off_by_default_and_in_a_fixed_order()
	H.eq(table.concat(bzm_timer.LINES, ","),
		"day,session,kills,headshots,accuracy,distance,money,artefacts,stashes,tasks,story,close_calls,invictus")
	local r = run(0)
	H.eq(#bzm_timer.hud_lines(r, function() return false end, H.tr), 0)
end

function T.each_line_reads_the_run()
	local r = run(0)
	bzm_timer.begin(r, 0)
	r.playtime_s = 65
	r.day = 34
	for i = 1, 3 do bzm_model.kill(r, { cat = "faction", key = "bandit", weapon = "wpn_ak74", headshot = i == 1 }) end
	bzm_model.kill(r, { cat = "mutant", key = "dog", weapon = "wpn_ak74" })
	for i = 1, 10 do bzm_model.shot(r, "wpn_ak74") end
	for i = 1, 4 do bzm_model.bullet_hit(r, "wpn_ak74", false) end
	bzm_model.walked(r, 2500)
	bzm_model.money(r, 12345)
	bzm_model.artefact(r, "af_medusa", "Jellyfish", 1500)
	bzm_model.stash(r)
	bzm_model.task(r, "stalker", true, "Wolf")
	r.story = { ll = { 3, 4 }, ms = { 5 } }
	r.body.under10 = 2
	r.invictus = { attempt = true, status = "standing" }
	local all = bzm_timer.hud_lines(r, function() return true end, H.tr)
	H.eq(#all, #bzm_timer.LINES)
	local text = table.concat(all, "\n")
	H.contains(text, "Day 34")
	H.contains(text, "0:01:05")
	H.contains(text, "4 (3 / 1)")
	H.contains(text, "Headshots 1")
	H.contains(text, "40%")
	H.contains(text, "2.5 km")
	H.contains(text, "12 345")
	H.contains(text, "Artefacts 1")
	H.contains(text, "Stashes 1")
	H.contains(text, "Tasks 1")
	H.contains(text, "3/" .. bzm_story.total_steps())
	H.contains(text, "Close calls 2")
	H.contains(text, "standing")
	-- only the chosen ones, in order
	local some = bzm_timer.hud_lines(r, function(id) return id == "money" or id == "day" end, H.tr)
	H.eq(#some, 2)
	H.contains(some[1], "Day 34")
	H.contains(some[2], "12 345")
end

function T.lines_without_data_say_so_quietly()
	local r = run(0)
	local t = bzm_timer.hud_lines(r, function(id) return id == "accuracy" or id == "invictus" end, H.tr)
	H.eq(#t, 2)
	H.contains(t[1], "-")
	H.contains(t[2], "-")
end

return T
