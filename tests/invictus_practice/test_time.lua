-- Invictus Practice: the run time (rolls back with the save) and the real play time (does not).
local H = require("harness")
local E = require("bip_engine")
local T = {}

local function B() return bip_invictus_practice end

local function times_are(run, played, msg)
	local r, p = B().times()
	H.eq(r, run, (msg or "") .. " run time")
	H.eq(p, played, (msg or "") .. " real play time")
end

function T.setup()
	E.install()
end

function T.test_before_first_update_times_are_zero()
	times_are(0, 0)
end

function T.test_both_times_count_play()
	E.new_game()
	times_are(0, 0, "a new game")
	E.play(60000)
	times_are(60000, 60000)
end

function T.test_load_rolls_back_only_the_run_time()
	E.new_game()
	E.play(60000)
	local m = E.save()
	E.play(20000)
	times_are(80000, 80000)
	E.load(m)
	times_are(60000, 80000, "after a quickload")
	E.play(5000)
	E.die()
	E.load(m)
	times_are(60000, 85000, "after a death")
end

function T.test_time_since_the_save_is_real_but_not_run()
	E.new_game()
	E.play(1000)
	local m = E.save()
	E.play(30000)
	-- quit to the menu without saving, close the game, start it again
	E.leave()
	E.new_session()
	E.load(m)
	times_are(1000, 31000)
end

function T.test_crash_keeps_the_last_written_time()
	E.new_game()
	E.play(10000)
	local m = E.save()
	E.play(30000)
	E.crash()
	E.load(m)
	times_are(10000, 10000, "only the time since the save is lost")
end

function T.test_pause_and_hitches_do_not_count()
	E.new_game()
	E.play(1000)
	-- paused: the game's clock stands still while frames go on
	for _ = 1, 50 do E.fire("actor_on_update", {}, 0) end
	times_are(1000, 1000, "paused")
	E.time_ms = E.time_ms + 5000
	E.fire("actor_on_update", {}, 0)
	times_are(6000, 6000, "a slow frame of 5 seconds is play")
	E.time_ms = E.time_ms + 5001
	E.fire("actor_on_update", {}, 0)
	times_are(6000, 6000, "a longer gap is not")
	E.play(1000)
	times_are(7000, 7000, "and the clock goes on")
end

function T.test_the_loading_screen_does_not_count()
	E.new_game()
	times_are(0, 0, "a new game")
	local m = E.save()
	for _ = 1, 3 do E.load(m) end
	times_are(0, 0, "three loads")
	E.play(1000)
	times_are(1000, 1000, "and then it counts")
end

function T.test_the_device_is_fetched_once()
	E.new_game()
	E.play(5000, 10)
	H.ok(E.device_calls <= 1, E.device_calls .. " wrappers made")
end

function T.test_level_change_loses_nothing()
	E.new_game()
	E.play(12000)
	E.changing = true
	local m = E.save()
	E.changing = false
	E.load(m)
	times_are(12000, 12000)
	local d, q = E.counts()
	H.eq(d, 0)
	H.eq(q, 0, "leaving the level keeps the level change's token")
end

function T.test_dead_time_does_not_count()
	E.new_game()
	E.play(3000)
	E.die()
	E.play(8000)
	times_are(3000, 3000)
end

function T.test_clock_goes_on_when_the_player_lives()
	E.new_game()
	E.play(3000)
	E.die()
	-- a mod in the same late tier, after this addon, kept the player alive
	E.alive = true
	E.play(8000)
	times_are(11000, 11000)
end

function T.test_update_from_0_1_0_starts_at_zero()
	E.write(B().run_file("r1"), "invictus_practice 1\ndeaths=3\nquickloads=14\ndied=0\nend\n")
	E.load({ bip_run = "r1" })
	times_are(0, 0)
	E.play(2000)
	times_are(2000, 2000)
	local d, q = E.counts()
	H.eq(d, 3)
	H.eq(q, 15, "the counts go on")
end

function T.test_lost_file_starts_at_the_run_time()
	E.new_game()
	E.play(60000)
	local m = E.save()
	E.leave()
	local path = B().run_file(m.bip_run)
	E.write(path, "")
	E.write(path .. ".bak", "")
	E.load(m)
	times_are(60000, 60000, "never less than the run time")
end

function T.test_runs_have_their_own_times()
	E.new_game()
	E.play(9000)
	local a = E.save()
	E.new_game()
	times_are(0, 0, "a new game")
	E.play(4000)
	E.load(a)
	times_are(9000, 9000)
end

function T.test_bad_times_read_as_zero()
	E.write(B().run_file("r1"), "invictus_practice 1\nplayed_ms=x\nend\n")
	H.eq(B().read_run("r1").played_ms, 0)
	E.write(B().run_file("r1"), "invictus_practice 1\nplayed_ms=-5\nend\n")
	H.eq(B().read_run("r1").played_ms, 0)
	E.load({ bip_run = "r1", bip_time_ms = "x" })
	times_are(0, 0)
end

function T.test_hundreds_of_hours()
	local ms = 400 * 3600 * 1000 + 700
	E.write(B().run_file("r1"), "invictus_practice 1\nplayed_ms=" .. string.format("%d", ms) .. "\nend\n")
	E.load({ bip_run = "r1", bip_time_ms = ms })
	E.play(100)
	local m = E.save()
	E.load(m)
	times_are(ms + 100, ms + 100, "every millisecond kept")
end

function T.test_an_error_every_frame_is_logged_once()
	E.new_game()
	_G.time_global = function() error("no clock") end
	E.play(1000)
	local n = 0
	for _, l in ipairs(H.log) do if l:find("!BIP update:", 1, true) then n = n + 1 end end
	H.eq(n, 1)
end

function T.test_clock_text()
	H.eq(B().clock(0), "0:00:00")
	H.eq(B().clock(999), "0:00:00")
	H.eq(B().clock(21012000), "5:50:12")
	H.eq(B().clock(90000000), "25:00:00", "past 24 hours")
	H.eq(B().clock(21012000, false), "5:50")
end

return T
