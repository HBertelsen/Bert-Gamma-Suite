local H = require("harness")
local T = {}

local function vals(n)
	return { rank = n * 10, rep = n, money = n * 100, worth = n * 50, kills = n, hkills = 0,
		arts = 0, levels = 1, story = 0, meters = n * 1000, near = 0 }
end

local function gear(a, b)
	return { { slot = 3, sec = a or "wpn_ak74", name = "AK-74", cond = 0.812 }, { slot = 7, sec = b or "novice_outfit", name = "Jacket", cond = 0.5 } }
end

function T.fields()
	H.eq(table.concat(bzm_progress.FIELDS, ","), "rank,rep,money,worth,kills,hkills,arts,levels,story,meters,near,pt")
end

function T.one_snapshot_per_day()
	local run = {}
	bzm_progress.add_snapshot(run, 1, vals(1))
	bzm_progress.add_snapshot(run, 1, vals(2))
	bzm_progress.add_snapshot(run, 2, vals(3))
	H.eq(#run.progress.days, 2)
	H.eq(run.progress.days[1].kills, 2, "same day replaced")
	H.eq(run.progress.days[2].d, 2)
	local s = bzm_progress.series(run, "money")
	H.eq(#s.days, 2)
	H.eq(s.values[2], 300)
	-- an earlier day replaces or slots in, the list stays ordered
	bzm_progress.add_snapshot(run, 1, vals(9))
	H.eq(#run.progress.days, 2)
	H.eq(run.progress.days[1].kills, 9)
	bzm_progress.add_snapshot(run, 5, vals(5))
	bzm_progress.add_snapshot(run, 3, vals(3))
	local ds = {}
	for _, x in ipairs(run.progress.days) do ds[#ds + 1] = x.d end
	H.eq(table.concat(ds, ","), "1,2,3,5")
end

function T.long_runs_are_thinned_but_keep_both_ends()
	local run = {}
	for d = 1, 400 do bzm_progress.add_snapshot(run, d, vals(d)) end
	local days = run.progress.days
	H.ok(#days <= bzm_progress.MAX_DAYS, "<= 365, got " .. #days)
	H.eq(days[1].d, 1)
	H.eq(days[#days].d, 400)
	for i = 2, #days do H.ok(days[i].d > days[i - 1].d, "ordered") end
end

function T.at_day_finds_the_nearest_earlier_snapshot()
	local run = {}
	for _, d in ipairs({ 1, 5, 9 }) do bzm_progress.add_snapshot(run, d, vals(d)) end
	H.eq(bzm_progress.at_day(run, 7).d, 5)
	H.eq(bzm_progress.at_day(run, 9).d, 9)
	H.eq(bzm_progress.at_day(run, 50).d, 9)
	H.eq(bzm_progress.at_day({}, 3), nil)
end

function T.chapters_keep_loadouts_only_when_they_change()
	local run = {}
	bzm_progress.chapter(run, "start", { level = "l01_escape" }, gear(), 1)
	bzm_progress.chapter(run, "rank_up", { rank = "experienced" }, gear(), 5)
	bzm_progress.chapter(run, "new_level", { level = "l02_garbage" }, gear("wpn_abakan"), 7)
	local ch = run.progress.chapters
	H.eq(#ch, 3)
	H.ok(ch[1].gear, "start loadout")
	H.eq(ch[2].gear, nil, "same gear: not kept again")
	H.ok(ch[3].gear, "new weapon")
	H.eq(ch[3].gear[1].cond, 0.81, "condition rounded")
	H.eq(ch[3].data.level, "l02_garbage")
end

function T.chapters_and_loadouts_are_bounded()
	local run = {}
	bzm_progress.chapter(run, "start", {}, gear("w0"), 1)
	for i = 1, 80 do
		bzm_progress.chapter(run, "rank_up", {}, gear("w" .. i), i + 1)
	end
	local ch = run.progress.chapters
	H.eq(#ch, bzm_progress.MAX_CHAPTERS)
	H.eq(ch[1].reason, "start", "the start stays")
	H.eq(ch[#ch].day, 81)
	local n = 0
	for _, c in ipairs(ch) do if c.gear then n = n + 1 end end
	H.ok(n <= bzm_progress.MAX_LOADOUTS, "loadouts " .. n)
	H.ok(ch[1].gear, "first loadout kept")
	H.ok(ch[#ch].gear, "latest loadout kept")
end

function T.ghost_is_the_longest_former_life()
	local sums = {
		{ id = "now", name = "Sasha", days = 90, story_done = 3 },
		{ id = "a", name = "Ivan", days = 61, story_done = 20 },
		{ id = "b", name = "Petro", days = 61, story_done = 25 },
		{ id = "c", name = "Lyosha", days = 12, story_done = 2 },
	}
	H.eq(bzm_progress.best_ghost(sums, "now").name, "Petro", "tie broken by story")
	H.eq(bzm_progress.best_ghost({ { id = "now", days = 3 } }, "now"), nil)
end

function T.records_name_their_holders()
	local sums = {
		{ name = "Ivan", days = 61, story_done = 20, kills = 300, max_money = 90000, artefacts = 4 },
		{ name = "Petro", days = 12, story_done = 25, kills = 40, max_money = 120000, artefacts = 0 },
	}
	local r = {}
	for _, x in ipairs(bzm_progress.records(sums)) do r[x.key] = x end
	H.eq(r.days.name, "Ivan")
	H.eq(r.days.value, 61)
	H.eq(r.story_done.name, "Petro")
	H.eq(r.kills.name, "Ivan")
	H.eq(r.max_money.name, "Petro")
	H.eq(r.artefacts.name, "Ivan")
	H.eq(#bzm_progress.records({}), 0)
end

function T.bars_are_bucketed_and_normalised()
	local b = bzm_progress.bars({ 0, 5, 10 }, 40)
	H.eq(#b, 3)
	H.eq(b[1], 0)
	H.eq(b[3], 1)
	H.eq(b[2], 0.5)
	local many = {}
	for i = 1, 100 do many[i] = i end
	local m = bzm_progress.bars(many, 20)
	H.eq(#m, 20)
	H.eq(m[20], 1, "last bucket holds the last value")
	H.ok(m[1] < 0.1)
	local z = bzm_progress.bars({ 0, 0 }, 10)
	H.eq(z[1], 0)
	H.eq(#bzm_progress.bars({}, 10), 0)
	local neg = bzm_progress.bars({ -100, 0, 100 }, 10)
	H.eq(neg[1], 0, "lowest value is the floor")
	H.eq(neg[3], 1)
end

function T.black_box_keeps_the_last_two_minutes()
	local bb = {}
	bzm_progress.bb_push(bb, { k = "hit", src = "dog" }, 10)
	bzm_progress.bb_push(bb, { k = "hp", v = 0.8 }, 100)
	bzm_progress.bb_push(bb, { k = "hit", src = "bloodsucker" }, 200)
	H.eq(#bb.events, 2, "older than 120 s dropped")
	for i = 1, 100 do bzm_progress.bb_push(bb, { k = "hp", v = 0.5 }, 200 + i * 0.1) end
	H.eq(#bb.events, bzm_progress.BB_MAX)
	local fin = bzm_progress.bb_finish(bb, 215)
	H.eq(#fin, bzm_progress.BB_MAX)
	H.ok(fin[1].ago >= fin[#fin].ago, "oldest first")
	H.eq(fin[#fin].ago, 5)
	H.eq(#bzm_progress.bb_finish({}, 3), 0)
	-- a quiet death: nothing new was pushed, old events are still outside the window
	local q = {}
	bzm_progress.bb_push(q, { k = "hit" }, 10)
	bzm_progress.bb_push(q, { k = "hp", v = 0.5 }, 400)
	H.eq(#bzm_progress.bb_finish(q, 600), 0, "older than two minutes before death")
	H.eq(#bzm_progress.bb_finish(q, 450), 1)
end

function T.chapters_remember_the_run_time()
	local run = { playtime_s = 3725.6 }
	local c = bzm_progress.chapter(run, "new_level", { level = "l02_garbage" }, nil, 2)
	H.eq(c.pt, 3725)
	-- a run record without a play time yet
	local none = bzm_progress.chapter({}, "start", {}, nil, 1)
	H.eq(none.pt, 0)
end

return T
