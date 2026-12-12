local H = require("harness")
local T = {}

local function base_run()
	return bzm_model.new_run({
		id = "run_1",
		name = "Sasha",
		faction = "stalker",
		icon = "ui_inGame2_neutral_1",
		level = "l01_escape",
		place = "Rookie Village",
		day = 1,
		hour = 8, minute = 0,
		created_real = 1000,
		money = 2500,
		rank = 0, rank_name = "novice",
		mode = { ironman = true },
	})
end

function T.new_run_has_all_tables()
	local run = base_run()
	H.eq(run.v, bzm_model.SCHEMA)
	H.eq(run.status, "active")
	H.eq(run.who.name, "Sasha")
	H.eq(run.who.start_level, "l01_escape")
	H.eq(run.day, 1)
	H.eq(run.econ.max_money, 2500)
	H.ok(run.factions and run.mutants and run.weapons and run.body and run.places and run.travel)
	H.ok(run.timeline and run.journal and run.buf and run.records and run.hazards)
	H.eq(run.buf.day, 1)
end

function T.kills_update_all_counters()
	local m = bzm_model
	local run = base_run()
	m.kill(run, { cat = "faction", key = "bandit", weapon = "wpn_ak74", weapon_name = "AK-74", dist = 35, headshot = true, level = "l02_garbage" })
	m.kill(run, { cat = "faction", key = "bandit", weapon = "wpn_ak74", weapon_name = "AK-74", dist = 120, level = "l02_garbage" })
	m.kill(run, { cat = "mutant", key = "blind_dog", weapon = "wpn_pm", weapon_name = "PM", dist = 5, level = "l02_garbage" })
	H.eq(run.factions.bandit.kills, 2)
	H.eq(run.mutants.blind_dog.kills, 1)
	H.eq(run.weapons.wpn_ak74.kills, 2)
	H.eq(run.weapons.wpn_ak74.longest, 120)
	H.eq(run.weapons.wpn_ak74.name, "AK-74")
	H.eq(run.places.l02_garbage.kills, 3)
	H.eq(run.records.longest_kill.d, 120)
	H.eq(run.buf.kill_total, 3)
	H.eq(run.buf.headshots, 1)
	H.eq(run.buf.kills["faction:bandit"].n, 2)
	H.eq(run.buf.kills["mutant:blind_dog"].n, 1)
	H.eq(run.buf.long_shot.d, 120)
end

function T.first_kill_of_a_mutant_kind_is_a_milestone_once()
	local m = bzm_model
	local run = base_run()
	m.kill(run, { cat = "mutant", key = "bloodsucker", weapon = "x", dist = 3 })
	m.kill(run, { cat = "mutant", key = "bloodsucker", weapon = "x", dist = 3 })
	local n = 0
	for _, e in ipairs(run.timeline) do
		if e.k == "first_kill" and e.key == "bloodsucker" then n = n + 1 end
	end
	H.eq(n, 1)
end

function T.damage_and_highlights()
	local m = bzm_model
	local run = base_run()
	m.damage_taken(run, { cat = "faction", key = "bandit", amount = 0.6, htype = "fire_wound", part = "torso" })
	m.damage_taken(run, { cat = "mutant", key = "blind_dog", amount = 0.2, htype = "wound", part = "leftleg" })
	m.damage_taken(run, { cat = "hazard", key = "electric", amount = 0.2, htype = "shock", part = "torso" })
	m.damage_dealt(run, { cat = "faction", key = "bandit", amount = 2.5 })
	m.kill(run, { cat = "faction", key = "bandit", weapon = "w", dist = 10 })
	m.task(run, "dolg", true, "Colonel Petrenko")
	m.task(run, "dolg", true, "Colonel Petrenko")
	m.task(run, "ecolog", false, "Sakharov")
	H.eq(run.body.hits, 3)
	H.eq(run.body.by_part.torso, 0.8)
	H.eq(run.body.by_type.fire_wound, 0.6)
	H.eq(run.hazards.electric, 0.2)
	H.eq(run.factions.bandit.taken, 0.6)
	H.eq(run.factions.bandit.hits_taken, 1)
	H.eq(run.factions.bandit.dealt, 2.5)
	H.eq(run.factions.dolg.tasks, 2)
	H.eq(run.factions.ecolog.tasks_failed, 1)
	H.eq(run.buf.hits_taken, 3)
	H.eq(run.buf.attackers["faction:bandit"].dmg, 0.6)
	local hl = m.highlights(run)
	H.eq(hl.blood.key, "bandit")
	H.eq(hl.blood.n, 1)
	H.eq(hl.employer.key, "dolg")
	H.eq(hl.employer.n, 2)
	H.eq(hl.enemy.key, "bandit")
	H.eq(hl.enemy.cat, "faction")
	H.ok(math.abs(hl.enemy.share - 0.6) < 1e-9, "share of all damage taken")
end

function T.highlights_on_empty_run_are_nil()
	local hl = bzm_model.highlights(base_run())
	H.eq(hl.blood, nil)
	H.eq(hl.employer, nil)
	H.eq(hl.enemy, nil)
end

function T.roll_day_returns_old_buffer_and_tracks_records()
	local m = bzm_model
	local run = base_run()
	for i = 1, 4 do m.kill(run, { cat = "faction", key = "army", weapon = "w", dist = 1 }) end
	local old = m.roll_day(run, 2)
	H.eq(old.day, 1)
	H.eq(old.kill_total, 4)
	H.eq(run.day, 2)
	H.eq(run.buf.day, 2)
	H.eq(run.buf.kill_total, 0)
	H.eq(run.records.best_day.n, 4)
	H.eq(run.records.best_day.day, 1)
	H.eq(run.travel.nights, 1)
	m.kill(run, { cat = "faction", key = "army", weapon = "w", dist = 1 })
	m.roll_day(run, 3)
	H.eq(run.records.best_day.n, 4, "best day kept")
end

function T.timeline_cap_keeps_milestones()
	local m = bzm_model
	local run = base_run()
	m.timeline(run, { k = "new_level", level = "l01_escape" })
	for i = 1, m.TIMELINE_MAX + 50 do
		m.timeline(run, { k = "task", n = i })
	end
	H.eq(#run.timeline, m.TIMELINE_MAX)
	H.eq(run.timeline[1].k, "new_level", "milestone survives the cap")
	H.eq(run.timeline[#run.timeline].n, m.TIMELINE_MAX + 50, "newest kept")
end

function T.goodwill_tracks_start_min_max_end()
	local m = bzm_model
	local run = base_run()
	m.goodwill(run, "dolg", 200)
	m.goodwill(run, "dolg", -100)
	m.goodwill(run, "dolg", 1450)
	local f = run.factions.dolg
	H.eq(f.gw_start, 200)
	H.eq(f.gw_min, -100)
	H.eq(f.gw_max, 1450)
	H.eq(f.gw_end, 1450)
end

function T.near_death_counts_once_until_recovered()
	local m = bzm_model
	local run = base_run()
	m.health_sample(run, 0.5)
	m.health_sample(run, 0.08, { cat = "mutant", key = "bloodsucker" })
	m.health_sample(run, 0.05, { cat = "mutant", key = "bloodsucker" })
	H.eq(run.body.under10, 1)
	H.eq(run.buf.near_death, 1)
	H.eq(run.buf.near_death_by.key, "bloodsucker")
	m.health_sample(run, 0.6)
	m.health_sample(run, 0.09)
	H.eq(run.body.under10, 2)
	H.ok(math.abs(run.body.lowest - 0.05) < 1e-9)
	H.eq(run.records.lowest_hp.day, 1)
end

function T.levels_visits_and_first_visit_milestone()
	local m = bzm_model
	local run = base_run()
	m.enter_level(run, "l02_garbage")
	m.enter_level(run, "l01_escape")
	m.enter_level(run, "l02_garbage")
	H.eq(run.places.l02_garbage.visits, 2)
	H.eq(run.places.l02_garbage.first_day, 1)
	local firsts = 0
	for _, e in ipairs(run.timeline) do if e.k == "new_level" then firsts = firsts + 1 end end
	H.eq(firsts, 2)
	H.eq(run.buf.levels[1], "l02_garbage")
	H.eq(#run.buf.levels, 2, "unique ordered levels")
	H.eq(#run.buf.new_levels, 2)
	m.level_time(run, "l02_garbage", 30)
	m.level_time(run, "l02_garbage", 15)
	H.eq(run.places.l02_garbage.secs, 45)
end

function T.economy_items_and_misc()
	local m = bzm_model
	local run = base_run()
	m.trade(run, { faction = "stalker", trader = "Sidorovich", amount = 3000, buy = true })
	m.trade(run, { faction = "stalker", trader = "Sidorovich", amount = 5000, buy = false })
	m.money(run, 9000)
	m.artefact(run, "af_medusa", "Jellyfish", 1200)
	m.artefact(run, "af_fireball", "Fireball", 4000)
	m.stash(run)
	m.item_used(run, "medkit", "med")
	m.item_used(run, "bread", "food")
	m.slept(run, 7)
	m.walked(run, 1500)
	m.emission(run)
	m.psi_storm(run)
	m.surrendered(run, "bandit")
	m.helped(run, "stalker")
	m.companion(run, "join", "Petro", "stalker")
	m.companion(run, "lost", "Petro", "stalker")
	m.rank(run, 1, "trainee")
	m.achievement(run, "geologist", "Geologist")
	m.jam(run, "wpn_ak74", "AK-74")
	m.shot(run, "wpn_ak74", "AK-74")
	m.bullet_hit(run, "wpn_ak74", true)
	m.radiation(run, 0.7)
	m.crafted(run, 2)
	m.life_lost(run)
	m.weather(run, "rain")
	H.eq(run.econ.spent, 3000)
	H.eq(run.econ.earned, 5000)
	H.eq(run.econ.traders.Sidorovich.bought, 3000)
	H.eq(run.econ.traders.Sidorovich.sold, 5000)
	H.eq(run.factions.stalker.bought, 3000)
	H.eq(run.econ.max_money, 9000)
	H.eq(run.econ.best_find.sec, "af_fireball")
	H.eq(run.econ.artefacts.af_medusa, 1)
	H.eq(run.econ.stashes, 1)
	H.eq(run.body.meds.medkit, 1)
	H.eq(run.body.food.bread, 1)
	H.eq(run.travel.sleep_h, 7)
	H.eq(run.travel.meters, 1500)
	H.eq(run.travel.emissions, 1)
	H.eq(run.travel.psi_storms, 1)
	H.eq(run.factions.bandit.surrendered, 1)
	H.eq(run.factions.stalker.helped, 1)
	H.eq(run.factions.stalker.companions, 1)
	H.eq(run.weapons.wpn_ak74.jams, 1)
	H.eq(run.weapons.wpn_ak74.shots, 1)
	H.eq(run.weapons.wpn_ak74.hits, 1)
	H.eq(run.weapons.wpn_ak74.headshots, 1)
	H.eq(run.mode.lives_lost, 1)
	local b = run.buf
	H.eq(b.bought, 3000); H.eq(b.sold, 5000)
	H.eq(#b.artefacts, 2); H.eq(b.stashes, 1)
	H.eq(b.meds, 1); H.eq(b.ate, 1); H.eq(b.slept, 7); H.eq(b.walked, 1500)
	H.eq(b.emissions, 1); H.eq(b.psi_storms, 1)
	H.eq(b.companions_new[1], "Petro"); H.eq(b.companions_lost[1], "Petro")
	H.eq(b.rank_up, "trainee"); H.eq(b.achievements[1], "Geologist")
	H.eq(b.jams, 1); H.eq(b.jam_weapon, "AK-74")
	H.eq(b.rad_peak, 0.7); H.eq(b.crafted, 2); H.eq(b.lives_lost, 1)
	H.ok(b.rain, "rain flagged"); H.eq(b.last_weather, "rain")
end

function T.killed_by_and_task_lists()
	local m = bzm_model
	local run = base_run()
	m.killed_by(run, "mutant", "bloodsucker")
	H.eq(run.mutants.bloodsucker.killed_by, 1)
	m.task(run, "stalker", true, "Sidorovich")
	H.eq(run.buf.tasks[1].giver, "Sidorovich")
	H.eq(run.buf.tasks[1].faction, "stalker")
end

function T.timeline_events_remember_the_run_time()
	local run = bzm_model.new_run({ id = "t", day = 1 })
	run.playtime_s = 99.7
	local e = bzm_model.timeline(run, { k = "stash" })
	H.eq(e.pt, 99)
	H.eq(bzm_model.timeline(run, { k = "task", pt = 5 }).pt, 5, "a given time is kept")
end

function T.headshot_kills_are_tallied_for_the_run()
	local run = bzm_model.new_run({ id = "t", day = 1 })
	bzm_model.kill(run, { cat = "faction", key = "bandit", headshot = true })
	bzm_model.roll_day(run, 2)
	bzm_model.kill(run, { cat = "faction", key = "bandit", headshot = true })
	bzm_model.kill(run, { cat = "mutant", key = "dog" })
	H.eq(run.tally.headshots, 2, "survives the day roll")
end

return T
