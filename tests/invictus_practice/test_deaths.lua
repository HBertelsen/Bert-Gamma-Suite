-- Invictus Practice: the death log, and what gets the blame.
local H = require("harness")
local E = require("bip_engine")
local T = {}

local function log() return bip_invictus_practice.death_log() end

-- dies in a new game after fn, and returns what the player reads as the cause
local function killed_by(fn, who_id)
	E.install()
	E.new_game()
	fn()
	E.die(who_id)
	H.eq(#log(), 1)
	H.ok(not H.log_contains("!BIP "), "nothing went wrong")
	return H.tr(log()[1].by)
end

function T.setup() E.install() end

function T.test_no_deaths_no_log()
	H.eq(#log(), 0)
	E.new_game()
	H.eq(#log(), 0)
end

function T.test_when_where_and_by_what()
	E.new_game()
	E.play(60000)
	local m = E.save()
	E.play(5000)
	E.hit("fire_wound", E.npc("bandit"))
	E.die(4711)
	E.load(m)
	E.level = "l02_garbage"
	E.play(2000)
	E.hit("wound", E.mutant("bloodsucker_strong"))
	E.die(4711)
	E.load(m) -- an older save: the log stays
	H.eq(#log(), 2)
	H.eq(log()[1].ms, 65000)
	H.eq(H.tr(log()[1].level), "Cordon")
	H.eq(H.tr(log()[1].by), "Bandit")
	H.eq(log()[2].ms, 62000, "the run time, which rolled back")
	H.eq(H.tr(log()[2].level), "Garbage")
	H.eq(H.tr(log()[2].by), "Bloodsucker")
end

function T.test_a_prevented_death_is_not_logged()
	E.new_game()
	RegisterScriptCallback("actor_on_before_death", function(_, flags) flags.ret_value = false end)
	E.die()
	H.eq(#log(), 0)
end

function T.test_who_hit_you()
	H.eq(killed_by(function() E.hit("fire_wound", E.npc("greh_npc")) end), "Sin")
	H.eq(killed_by(function() E.hit("fire_wound", E.npc("arena_enemy")) end), "Stalker", "a faction without a name")
	H.eq(killed_by(function() E.hit("telepatic", E.mutant("psysucker_normal")) end), "Psysucker", "its kind, not its class")
	H.eq(killed_by(function() E.hit("wound", E.mutant("new_beast")) end), "Mutant", "one a mod added")
	H.eq(killed_by(function() E.hit("fire_wound", E.helicopter()) end), "Helicopter")
	H.eq(killed_by(function() E.hit("chemical_burn", E.anomaly()) end), "Anomaly")
	H.eq(killed_by(function() E.hit("explosion", E.anomaly()) end), "Explosion", "a landmine is a zone too")
	H.eq(killed_by(function() E.hit("strike", E.thing()) end), "Flying object")
	H.eq(killed_by(function() E.hit("fire_wound", E.thing()) end), "Unknown")
end

function T.test_your_own_hits()
	H.eq(killed_by(function() E.hit("strike") end), "Fall")
	H.eq(killed_by(function() E.hit("explosion") end), "Explosion")
	H.eq(killed_by(function() E.hit("burn") end), "Fire")
	H.eq(killed_by(function() E.hit("light_burn") end), "Fire")
	H.eq(killed_by(function() E.hit("shock") end), "Electricity")
	H.eq(killed_by(function() E.hit("chemical_burn") end), "Acid")
	H.eq(killed_by(function() E.hit("telepatic") end), "Psy")
end

function T.test_a_hit_from_nobody()
	E.new_game()
	E.fire("actor_on_before_hit", { type = hit.explosion, power = 1 }, 0, { ret_value = true })
	E.die()
	H.eq(H.tr(log()[1].by), "Explosion")
end

function T.test_emissions_and_storms_hit_in_your_name()
	H.eq(killed_by(function() E.surge = true E.hit("telepatic") end), "Emission")
	H.eq(killed_by(function() E.psy_storm = true E.hit("shock") end), "Psy-storm")
	H.eq(killed_by(function() E.surge = true end), "Emission", "killed by the script, without a hit")
	H.eq(killed_by(function() E.surge = true E.hit("strike") end, 4711), "Fall", "during an emission")
	H.eq(killed_by(function() E.surge = true E.hit("fire_wound", E.npc("bandit")) end, 4711), "Bandit", "during an emission")
end

function T.test_the_last_hit_counts_for_a_minute()
	H.eq(killed_by(function()
		E.hit("wound", E.mutant("bloodsucker_strong"))
		E.hit("fire_wound", E.npc("bandit"))
		E.play(59000)
		db.actor.bleeding = 0.5
	end), "Bandit", "bled out from the bandit's bullet")
	-- the engine still says the bandit (4711)
	H.eq(killed_by(function()
		E.hit("fire_wound", E.npc("bandit"))
		E.play(61000)
		db.actor.radiation = 0.7
	end, 4711), "Radiation")
end

function T.test_without_a_hit()
	H.eq(killed_by(function() db.actor.bleeding, db.actor.radiation = 0.4, 0.1 end), "Bleeding")
	H.eq(killed_by(function() db.actor.bleeding, db.actor.radiation = 0.1, 0.4 end), "Radiation")
	H.eq(killed_by(function() end), "Unknown")
end

function T.test_radiation_only_adds_up()
	H.eq(killed_by(function()
		E.hit("fire_wound", E.npc("bandit"))
		E.hit("radiation", E.anomaly())
	end), "Bandit")
end

function T.test_an_error_never_loses_the_death()
	E.new_game()
	_G.level = nil
	db.actor.id = function() error("gone") end
	E.hit("strike")
	E.die()
	local d = E.counts()
	H.eq(d, 1)
	H.eq(H.tr(log()[1].by), "Unknown")
	H.eq(H.tr(log()[1].level), "Unknown")
	H.eq(#bip_invictus_practice.read_run(E.save().bip_run).log, 1, "on disk")
end

function T.test_the_log_is_on_disk()
	E.new_game()
	E.play(1500)
	local m = E.save()
	E.hit("fire_wound", E.npc("bandit"))
	E.die()
	H.contains(E.read(bip_invictus_practice.run_file(m.bip_run)), "\ndeath=1500 l01_escape st_faction_bandit\n")
	E.restart_game()
	E.load(m)
	H.eq(#log(), 1)
	H.eq(log()[1].by, "st_faction_bandit")
end

function T.test_a_damaged_line_is_skipped()
	E.write(bip_invictus_practice.run_file("r1"), "invictus_practice 1\ndeaths=3\ndeath=\ndeath=x y\ndeath=5 l01_escape st_faction_bandit\nend\n")
	E.load({ bip_run = "r1" })
	H.eq(#log(), 1)
	H.eq((E.counts()), 3)
end

return T
