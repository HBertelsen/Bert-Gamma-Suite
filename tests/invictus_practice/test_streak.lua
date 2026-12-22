-- Invictus Practice: the longest play without dying or quickloading.
local H = require("harness")
local E = require("bip_engine")
local T = {}

local function best_is(ms, msg) H.eq(bip_invictus_practice.best_streak(), ms, msg) end

function T.setup() E.install() end

function T.test_before_the_game_it_is_zero()
	best_is(0)
end

function T.test_it_grows_while_you_live()
	E.new_game()
	best_is(0)
	E.play(5000)
	best_is(5000)
end

function T.test_a_death_ends_it()
	E.new_game()
	local m = E.save()
	E.play(60000)
	E.die()
	best_is(60000)
	E.load(m)
	E.play(20000)
	best_is(60000, "the best one stays")
	E.play(50000)
	best_is(70000, "until a longer one, counted from the death")
end

function T.test_a_quickload_ends_it()
	E.new_game()
	E.play(30000)
	local m = E.save()
	E.play(10000)
	E.load(m)
	best_is(40000)
	E.play(35000)
	best_is(40000)
	E.play(10000)
	best_is(45000)
end

function T.test_a_level_change_does_not()
	E.new_game()
	E.play(30000)
	E.changing = true
	local m = E.save()
	E.changing = false
	E.load(m)
	E.play(10000)
	best_is(40000)
end

function T.test_closing_the_game_does_not()
	E.new_game()
	E.play(30000)
	local m = E.save()
	E.restart_game()
	E.load(m)
	E.play(10000)
	best_is(40000)
	E.load(m)
	E.play(15000)
	best_is(40000, "a quickload in the new process does")
end

function T.test_a_crash_does_not()
	E.new_game()
	E.play(30000)
	local m = E.save()
	E.play(5000)
	E.crash()
	E.restart_game()
	E.load(m)
	E.play(10000)
	best_is(40000)
end

function T.test_dying_and_then_closing_the_game_ends_it()
	E.new_game()
	local m = E.save()
	E.play(30000)
	E.die()
	E.restart_game()
	E.load(m)
	E.play(10000)
	best_is(30000)
end

function T.test_a_run_from_before_starts_at_zero()
	E.write(bip_invictus_practice.run_file("r1"), "invictus_practice 1\ndeaths=3\nquickloads=14\nplayed_ms=900000\ndied=0\nend\n")
	E.load({ bip_run = "r1", bip_time_ms = 500000 })
	best_is(0)
	E.play(1000)
	best_is(1000)
end

function T.test_a_new_game_has_its_own()
	E.new_game()
	E.play(30000)
	E.new_game()
	best_is(0)
end

return T
