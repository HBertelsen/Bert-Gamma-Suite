local H = require("harness")
local T = {}

-- flags as the tracker reads them from the game
local function flags(extra)
	local f = {
		story_disabled = false, ironman = true, ironman_off = false, died_twice = false,
		game_type = 3, eco_type = 3, game_changed = false, eco_changed = false,
		debug = false, achieved = false,
	}
	for k, v in pairs(extra or {}) do f[k] = v end
	return f
end

local function run()
	return { day = 1 }
end

function T.conditions_in_order()
	H.eq(table.concat(bzm_invictus.CONDITIONS, ","), "story,ironman,died_twice,gameplay,economy,unchanged,debug")
end

function T.all_conditions_hold()
	local e = bzm_invictus.evaluate(flags())
	H.ok(e.ok)
	H.eq(#e.failed, 0)
	local r = run()
	H.eq(bzm_invictus.update(r, flags(), { day = 1, h = 8, m = 0 }), nil, "no event on a good start")
	H.eq(r.invictus.attempt, true)
	H.eq(r.invictus.status, "standing")
end

function T.each_condition_maps_to_its_key()
	local cases = {
		{ { story_disabled = true }, "story" },
		{ { ironman = false }, "ironman" },
		{ { ironman_off = true }, "ironman" },
		{ { died_twice = true }, "died_twice" },
		{ { game_type = 2 }, "gameplay" },
		{ { eco_type = 1 }, "economy" },
		{ { game_changed = true }, "unchanged" },
		{ { eco_changed = true }, "unchanged" },
		{ { debug = true }, "debug" },
	}
	for _, c in ipairs(cases) do
		local e = bzm_invictus.evaluate(flags(c[1]))
		H.eq(e.ok, false)
		H.eq(e.failed[1], c[2])
	end
	local e = bzm_invictus.evaluate(flags({ debug = true, game_type = 2 }))
	H.eq(table.concat(e.failed, ","), "gameplay,debug", "listed in CONDITIONS order")
end

function T.not_an_attempt_when_broken_from_the_start()
	local r = run()
	bzm_invictus.update(r, flags({ game_type = 2 }), { day = 1, h = 8, m = 0 })
	H.eq(r.invictus.attempt, false)
	H.eq(r.invictus.status, "broken")
	H.eq(r.invictus.broken.cond, "gameplay")
	H.eq(r.invictus.broken.day, 1)
end

function T.mid_run_install_after_ironman_was_turned_off()
	local r = run()
	r.mid_run_install = true
	bzm_invictus.update(r, flags({ ironman_off = true }), { day = 30, h = 12, m = 0 })
	H.eq(r.invictus.status, "broken")
	H.eq(r.invictus.broken.cond, "ironman")
	H.eq(r.invictus.attempt, false)
end

function T.break_is_reported_once_and_the_first_cause_kept()
	local r = run()
	bzm_invictus.update(r, flags(), { day = 1, h = 8, m = 0 })
	H.eq(bzm_invictus.update(r, flags({ died_twice = true }), { day = 41, h = 3, m = 12 }), "broken")
	H.eq(r.invictus.status, "broken")
	H.eq(r.invictus.broken.cond, "died_twice")
	H.eq(r.invictus.broken.day, 41)
	H.eq(r.invictus.broken.h, 3)
	H.eq(bzm_invictus.update(r, flags({ died_twice = true, debug = true }), { day = 45, h = 0, m = 0 }), nil)
	H.eq(r.invictus.broken.cond, "died_twice", "first cause kept")
	H.eq(table.concat(r.invictus.failed, ","), "died_twice,debug", "current failures listed")
	H.eq(r.invictus.attempt, true, "it was an attempt")
end

function T.achieved()
	local r = run()
	bzm_invictus.update(r, flags(), { day = 1, h = 8, m = 0 })
	H.eq(bzm_invictus.update(r, flags({ achieved = true }), { day = 90, h = 1, m = 0 }), "achieved")
	H.eq(r.invictus.status, "achieved")
	H.eq(r.invictus.achieved_day, 90)
	H.eq(bzm_invictus.update(r, flags({ achieved = true }), { day = 91, h = 1, m = 0 }), nil)
	-- once achieved it stays achieved
	bzm_invictus.update(r, flags({ achieved = true, debug = true }), { day = 92, h = 1, m = 0 })
	H.eq(r.invictus.status, "achieved")
end

function T.installed_after_it_was_already_earned()
	local r = run()
	r.mid_run_install = true
	bzm_invictus.update(r, flags({ achieved = true, game_changed = true }), { day = 120, h = 1, m = 0 })
	H.eq(r.invictus.attempt, true)
	H.eq(r.invictus.status, "achieved", "the game granted it; changes afterwards do not matter")
end

function T.death_while_standing_is_fallen()
	local r = run()
	bzm_invictus.update(r, flags(), { day = 1, h = 8, m = 0 })
	bzm_invictus.on_death(r)
	H.eq(r.invictus.status, "fallen")
	local b = run()
	bzm_invictus.update(b, flags({ debug = true }), { day = 1, h = 8, m = 0 })
	bzm_invictus.on_death(b)
	H.eq(b.invictus.status, "broken")
	local none = run()
	bzm_invictus.on_death(none)
	H.eq(none.invictus, nil, "never checked: nothing to say")
end

return T
