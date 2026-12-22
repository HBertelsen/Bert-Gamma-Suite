-- Invictus Practice: what counts as a death and a quickload, and the counter file.
local H = require("harness")
local E = require("bip_engine")
local T = {}

local function B() return bip_invictus_practice end

local function counts_are(d, q, msg)
	local deaths, quickloads = E.counts()
	H.eq(deaths, d, (msg or "") .. " deaths")
	H.eq(quickloads, q, (msg or "") .. " quickloads")
end

function T.setup()
	E.install()
end

function T.test_new_game_starts_at_zero()
	E.new_game()
	counts_are(0, 0)
	local m = E.save()
	H.ok(type(m.bip_run) == "string" and m.bip_run ~= "", "the save carries the run id")
	H.eq(m.bip_transit, nil, "no level change token in a normal save")
end

function T.test_before_first_update_counts_are_zero()
	counts_are(0, 0)
end

function T.test_death_counts_and_is_written()
	E.new_game()
	local id = E.save().bip_run
	E.die()
	counts_are(1, 0)
	local t = B().read_run(id)
	H.eq(t.deaths, 1)
	H.eq(t.died, true)
	local s = E.read(B().run_file(id))
	H.eq(s:match("^[^\n]*"), "invictus_practice 1", "header line")
	H.contains(s, "deaths=1\n")
	H.contains(s, "died=1\n")
	H.eq(B().run_file(id), E.dir .. "invictus_practice_" .. id .. ".txt")
end

function T.test_cancelled_death()
	E.new_game()
	-- another mod cancels the death; ours runs after it (Post tier)
	RegisterScriptCallback("actor_on_before_death", function(_, flags) flags.ret_value = false end)
	E.die()
	counts_are(0, 0)
end

function T.test_no_post_tier_falls_back()
	E.install({ no_post = true })
	E.new_game()
	H.eq(#(E.post.actor_on_before_death or {}), 0)
	H.eq(#(E.normal.actor_on_before_death or {}), 1, "registered in the normal tier")
	E.die()
	counts_are(1, 0)
end

function T.test_quickload_counts()
	E.new_game()
	local m = E.save()
	E.load(m)
	counts_are(0, 1)
	E.load(m)
	counts_are(0, 2)
end

function T.test_load_after_death_is_not_quickload()
	E.new_game()
	local m = E.save()
	E.die()
	E.load(m)
	counts_are(1, 0)
	H.eq(B().read_run(m.bip_run).died, false, "the death's reload clears the mark")
	E.load(m)
	counts_are(1, 1)
end

function T.test_restart_after_death()
	E.new_game()
	local m = E.save()
	E.die()
	-- the game is closed and started again before the load
	E.new_session()
	E.new_session()
	E.load(m)
	counts_are(1, 0)
end

function T.test_level_change_not_counted()
	E.new_game()
	E.changing = true
	local m = E.save()
	E.changing = false
	H.ok(m.bip_transit, "the level change save carries a token")
	H.eq(B().read_run(m.bip_run).transit, m.bip_transit, "the file has the same token")
	E.load(m)
	counts_are(0, 0, "the level change's own load")
	H.eq(B().read_run(m.bip_run).transit, nil, "the token is taken")
	E.load(m)
	counts_are(0, 1, "loading that autosave again later")
end

function T.test_stale_token_is_cleared()
	E.new_game()
	local plain = E.save()
	E.changing = true
	E.save()
	E.changing = false
	-- the transition did not finish; the player loads another save of the run
	E.load(plain)
	counts_are(0, 1)
	H.eq(B().read_run(plain.bip_run).transit, nil)
end

function T.test_counters_survive_older_save()
	E.new_game()
	local a = E.save()
	E.load(a)
	E.load(a)
	E.die()
	E.load(a)
	counts_are(1, 2)
end

function T.test_runs_are_separate()
	E.new_game()
	local a = E.save()
	E.die()
	E.new_game()
	local b = E.save()
	H.ok(a.bip_run ~= b.bip_run, "a new game is a new run")
	counts_are(0, 0)
	E.load(a)
	counts_are(1, 0)
	E.load(b)
	counts_are(0, 1)
end

function T.test_bad_file()
	for _, content in ipairs({ "", "garbage", "invictus_practice 1\ndeaths=x\nquickloads=-4\n" }) do
		E.write(B().run_file("r1"), content)
		local t = B().read_run("r1")
		H.eq(t.deaths, 0, content)
		H.eq(t.quickloads, 0, content)
		H.eq(t.died, false, content)
	end
	H.eq(B().read_run("missing").deaths, 0)
	E.new_game()
	local m = E.save()
	E.write(B().run_file(m.bip_run), "garbage")
	E.load(m)
	counts_are(0, 1)
end

function T.test_write_fails()
	E.dir = E.dir .. "missing/"
	E.new_game()
	E.die()
	counts_are(1, 0, "counted in memory")
	H.ok(H.log_contains("!BIP "), "logged")
end

function T.test_no_folder()
	_G.getFS = function() error("no file system") end
	E.new_game()
	E.die()
	counts_are(1, 0)
	H.ok(H.log_contains("!BIP "), "logged")
end

function T.test_errors_are_caught()
	E.new_game()
	-- a broken m_data must not stop the save or the load
	E.fire("save_state", nil)
	E.fire("load_state", nil)
	E.fire("actor_on_before_death", 0, nil)
	H.ok(H.log_contains("!BIP "), "logged")
end

function T.test_bak_kept()
	E.new_game()
	local m = E.save()
	E.die()
	E.load(m)
	local path = B().run_file(m.bip_run)
	H.contains(E.read(path .. ".bak"), "died=1\n", "the previous version")
	H.contains(E.read(path), "died=0\n")
end

function T.test_death_kept_only_when_engine_kills()
	E.new_game()
	-- the engine kills only when ret_value is still true
	RegisterScriptCallback("actor_on_before_death", function(_, flags) flags.ret_value = nil end)
	E.die()
	counts_are(0, 0)
end

function T.test_older_save_keeps_its_count()
	-- a save from before the install has no run id; reloading it must not start over
	local older = { some_other_mod = 1 }
	E.load(older)
	counts_are(0, 0, "first load after the install")
	E.die()
	counts_are(1, 0)
	E.load(older)
	counts_are(1, 0, "the death's reload")
	E.load(older)
	counts_are(1, 1, "a quickload")
	E.load({ another_older_save = true })
	counts_are(1, 2, "another older save of the same character")
	local m = E.save()
	E.load(m)
	counts_are(1, 3, "the next save carries the run")
end

function T.test_older_saves_of_other_characters_are_apart()
	E.load({})
	E.die()
	E.name = "Someone Else"
	E.load({})
	counts_are(0, 0)
end

function T.test_new_game_ignores_older_saves()
	E.load({})
	E.die()
	E.new_game()
	counts_are(0, 0, "a new game is a new run, even with the same name")
	E.load({})
	counts_are(1, 0, "older saves still have theirs")
end

function T.test_garbled_file_falls_back_to_bak()
	E.new_game()
	local m = E.save()
	E.die()
	E.load(m)
	E.die()
	-- the game crashed while writing: half a file
	local path = B().run_file(m.bip_run)
	E.write(path, "invictus_pra")
	E.crash()
	local t = B().read_run(m.bip_run)
	H.eq(t.deaths, 1, "the previous version")
	-- the death in the half-written file is lost, so this load is a quickload
	E.load(m)
	counts_are(1, 1)
	H.contains(E.read(path .. ".bak"), "invictus_practice 1\n", "a bad file never replaces the backup")
	H.contains(E.read(path), "\nend\n", "a whole file again")
end

return T
