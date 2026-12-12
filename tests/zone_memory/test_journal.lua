local H = require("harness")
local T = {}

-- Fake translator: every bzm_j_/bzm_ob_/bzm_hl_ base has 2 variants that echo the base
-- and list all placeholders the catalog allows, so we can see what the engine fills.
local FAKE_NOUNS = {
	bzm_fac_bandit_one = "a bandit", bzm_fac_bandit_many = "bandits",
	bzm_fac_dolg_one = "a Duty soldier", bzm_fac_dolg_many = "Duty soldiers",
	bzm_mut_bloodsucker_one = "a bloodsucker", bzm_mut_bloodsucker_many = "bloodsuckers",
	bzm_mut_blind_dog_one = "a blind dog", bzm_mut_blind_dog_many = "blind dogs",
	bzm_and = "and",
	l01_escape = "Cordon", l02_garbage = "Garbage",
	st_rank_experienced = "Experienced",
	stalker = "Loner", bandit = "Bandit",
}

local function fake_tr(id)
	if FAKE_NOUNS[id] then return FAKE_NOUNS[id] end
	local base, n = id:match("^(bzm_[%w_]-)_(%d+)$")
	if base and (base:find("^bzm_j_") or base:find("^bzm_ob_") or base:find("^bzm_hl_")) then
		n = tonumber(n)
		if n <= 2 then
			if base:find("^bzm_j_last_") then
				return "<" .. base .. "> and then"
			end
			return "<" .. base .. "#" .. n .. ">."
		end
	end
	return id
end

local function calm_ctx(extra)
	local ctx = {
		level = "l02_garbage", hour = 14, minute = 0, weather = "rain",
		psy = 1, health = 1, bleeding = false, hunger = 0, thirst = 0, sleep = 0,
		money = 5000, alone = false, days_alone = 0, lifetime_kills = 3, day = 4,
	}
	for k, v in pairs(extra or {}) do ctx[k] = v end
	return ctx
end

local function busy_buf()
	local b = bzm_model.new_buf(4)
	b.levels = { "l01_escape", "l02_garbage" }
	b.new_levels = { "l02_garbage" }
	b.kills = {
		["faction:bandit"] = { cat = "faction", key = "bandit", n = 3 },
		["mutant:bloodsucker"] = { cat = "mutant", key = "bloodsucker", n = 1 },
	}
	b.kill_total = 4
	b.near_death = 1
	b.near_death_by = { cat = "mutant", key = "bloodsucker" }
	b.artefacts = { "Jellyfish" }
	b.emissions = 1
	b.sold = 4200
	return b
end

function T.compose_day_uses_opener_events_and_closer()
	local text = bzm_journal.compose_day(busy_buf(), calm_ctx(), fake_tr, 7)
	H.contains(text, "<bzm_j_open_rain#")
	H.contains(text, "<bzm_j_ev_kill_boss#")
	H.contains(text, "<bzm_j_ev_neardeath#")
	H.contains(text, "<bzm_j_ev_emission#")
	H.ok(text:find("<bzm_j_close_", 1, true), "has a closer")
end

function T.compose_day_is_deterministic()
	local a = bzm_journal.compose_day(busy_buf(), calm_ctx(), fake_tr, 99)
	local b = bzm_journal.compose_day(busy_buf(), calm_ctx(), fake_tr, 99)
	H.eq(a, b)
end

function T.quiet_day_writes_quiet_line()
	local text = bzm_journal.compose_day(bzm_model.new_buf(2), calm_ctx(), fake_tr, 3)
	H.contains(text, "<bzm_j_quiet#")
end

function T.psy_low_changes_the_entry()
	local calm = bzm_journal.compose_day(busy_buf(), calm_ctx(), fake_tr, 5)
	local mad = bzm_journal.compose_day(busy_buf(), calm_ctx({ psy = 0.2 }), fake_tr, 5)
	H.ok(calm ~= mad, "differs")
	H.contains(mad, "<bzm_j_psy#")
	H.contains(mad, "<bzm_j_mood_psy_low#")
end

function T.tired_entry_is_short()
	local tired = bzm_journal.compose_day(busy_buf(), calm_ctx({ sleep = 0.95 }), fake_tr, 5)
	H.contains(tired, "<bzm_j_open_tired#")
	local n = 0
	for _ in tired:gmatch("<bzm_j_ev_") do n = n + 1 end
	H.ok(n <= 2, "at most two events when exhausted, got " .. n)
end

function T.mood_flags()
	local m = bzm_journal.mood(calm_ctx({ psy = 0.3, health = 0.2, hunger = 0.9, money = 200 }), bzm_model.new_buf(1))
	H.ok(m.psy_low and m.hurt and m.hungry and m.broke)
	H.eq(m.primary, "psy_low")
	local c = bzm_journal.mood(calm_ctx(), bzm_model.new_buf(1))
	H.eq(c.primary, "calm")
end

function T.last_entry_ends_unfinished()
	local text = bzm_journal.compose_last(busy_buf(), calm_ctx(), "mutant", fake_tr, 11)
	H.contains(text, "<bzm_j_last_mutant>")
	H.ok(not text:match("[%.!%?]%s*$"), "no final punctuation: " .. text)
	local unk = bzm_journal.compose_last(bzm_model.new_buf(1), calm_ctx(), "nonsense", fake_tr, 11)
	H.contains(unk, "<bzm_j_last_unknown>")
end

function T.nouns_fall_back_to_unknown()
	H.eq(bzm_journal.noun("faction", "bandit", false, fake_tr), "a bandit")
	H.eq(bzm_journal.noun("mutant", "bloodsucker", true, fake_tr), "bloodsuckers")
	local unk = bzm_journal.noun("mutant", "space_whale", false, fake_tr)
	H.eq(unk, "bzm_mut_unknown_one", "falls back to the unknown id (fake tr has no text for it)")
end

local function dead_run()
	local run = bzm_model.new_run({ id = "r", name = "Krot", faction = "stalker", level = "l01_escape", day = 1, money = 0, rank_name = "experienced" })
	run.day = 23
	run.status = "dead"
	run.factions.bandit = { kills = 47, dealt = 0, taken = 0, hits_taken = 0, tasks = 0, tasks_failed = 0, bought = 0, sold = 0, surrendered = 0, helped = 0, companions = 0, killed_by = 0 }
	run.factions.dolg = { kills = 0, dealt = 0, taken = 0, hits_taken = 0, tasks = 11, tasks_failed = 0, bought = 0, sold = 0, surrendered = 0, helped = 0, companions = 0, killed_by = 0 }
	run.death = {
		cat = "mutant", key = "bloodsucker", level = "l01_escape",
		place = "in Cordon, near the tunnel", hour = 2, minute = 14, weather = "rain",
		money = 18400, weapon = "AK-74",
	}
	return run
end

function T.obituary_mentions_days_cause_and_stats()
	local text = bzm_obituary.compose(dead_run(), fake_tr, 3)
	H.contains(text, "<bzm_ob_intro#")
	H.contains(text, "<bzm_ob_days_long#")
	H.contains(text, "<bzm_ob_cause_mutant#")
	H.contains(text, "<bzm_ob_stat_")
	H.contains(text, "<bzm_ob_legacy_money#")
	H.contains(text, "<bzm_ob_closing#")
end

function T.obituary_vars_and_killer_text()
	local run = dead_run()
	local vars = bzm_obituary.vars(run, fake_tr)
	H.eq(vars.days, 23)
	H.eq(vars.killer, "a bloodsucker")
	H.eq(vars.time, "02:14")
	H.eq(vars.level, "Cordon")
	H.eq(vars.money, "18 400")
	H.eq(vars.rank, "Experienced")
	run.death = { cat = "stalker", key = "bandit", name = "Vasya Gnoy", level = "l02_garbage", hour = 1, minute = 2 }
	H.eq(bzm_obituary.vars(run, fake_tr).killer, "Vasya Gnoy, a bandit")
end

function T.headline_by_status()
	local run = dead_run()
	H.contains(bzm_obituary.headline(run, fake_tr), "<bzm_hl_mutant#1>")
	run.status = "active"
	run.now.level = "l02_garbage"
	H.contains(bzm_obituary.headline(run, fake_tr), "<bzm_hl_alive#1>")
	run.status = "retired"
	H.contains(bzm_obituary.headline(run, fake_tr), "<bzm_hl_retired#1>")
end

-------------------------------------------------------------------------------
-- real template files (written from docs/zone_memory/templates.md)
-------------------------------------------------------------------------------

local function variants(base)
	local n = 0
	while H.strings[base .. "_" .. (n + 1)] do n = n + 1 end
	return n
end

function T.real_templates_cover_every_requested_base()
	local missing = {}
	for _, base in ipairs(bzm_journal.REQUESTED_BASES) do
		if variants(base) < 1 then table.insert(missing, base) end
	end
	for _, base in ipairs(bzm_obituary.REQUESTED_BASES) do
		if variants(base) < 1 then table.insert(missing, base) end
	end
	H.eq(#missing, 0, "bases without variants: " .. table.concat(missing, ", "))
end

function T.real_nouns_exist_for_known_keys()
	local missing = {}
	for _, k in ipairs(bzm_journal.FACTION_KEYS) do
		for _, s in ipairs({ "_one", "_many" }) do
			if not H.strings["bzm_fac_" .. k .. s] then table.insert(missing, "bzm_fac_" .. k .. s) end
		end
	end
	for _, k in ipairs(bzm_journal.MUTANT_KEYS) do
		for _, s in ipairs({ "_one", "_many" }) do
			if not H.strings["bzm_mut_" .. k .. s] then table.insert(missing, "bzm_mut_" .. k .. s) end
		end
	end
	for _, k in ipairs(bzm_journal.FACTION_KEYS) do
		if not H.strings["bzm_facname_" .. k] then table.insert(missing, "bzm_facname_" .. k) end
	end
	for _, k in ipairs(bzm_journal.HAZARD_KEYS) do
		if not H.strings["bzm_haz_" .. k] then table.insert(missing, "bzm_haz_" .. k) end
	end
	H.eq(#missing, 0, "missing nouns: " .. table.concat(missing, ", "))
end

local function random_buf(r)
	local b = bzm_model.new_buf(r(30))
	local facs = bzm_journal.FACTION_KEYS
	local muts = bzm_journal.MUTANT_KEYS
	if r(2) == 1 then b.levels = { "l01_escape", "l02_garbage" } end
	if r(3) == 1 then b.new_levels = { "l02_garbage" } end
	for i = 1, r(4) - 1 do
		local cat = r(2) == 1 and "faction" or "mutant"
		local key = cat == "faction" and facs[r(#facs)] or muts[r(#muts)]
		b.kills[cat .. ":" .. key] = { cat = cat, key = key, n = r(5) }
		b.kill_total = b.kill_total + b.kills[cat .. ":" .. key].n
	end
	if r(3) == 1 then b.near_death = 1; b.near_death_by = { cat = "mutant", key = muts[r(#muts)] } end
	if r(4) == 1 then b.near_death = 1 end
	if r(3) == 1 then b.hits_taken = 6; b.attackers["faction:bandit"] = { cat = "faction", key = "bandit", dmg = 1 } end
	if r(3) == 1 then b.artefacts = { "Jellyfish", "Flash" } end
	if r(4) == 1 then b.artefacts = { "Moonlight" } end
	if r(4) == 1 then b.stashes = r(2) end
	if r(3) == 1 then b.tasks = { { giver = "Sidorovich", faction = "stalker" } } end
	if r(5) == 1 then b.tasks = { { giver = "A", faction = "dolg" }, { giver = "B", faction = "dolg" } } end
	if r(5) == 1 then b.tasks_failed = 1 end
	if r(3) == 1 then b.sold = 5000 end
	if r(3) == 1 then b.bought = 3000 end
	if r(4) == 1 then b.emissions = 1 end
	if r(5) == 1 then b.psi_storms = 1 end
	if r(3) == 1 then b.slept = 7 end
	if r(6) == 1 then b.companions_lost = { "Petro" } end
	if r(6) == 1 then b.companions_new = { "Ivan" } end
	if r(5) == 1 then b.jams = 3; b.jam_weapon = "AK-74" end
	if r(5) == 1 then b.long_shot = { d = 240, cat = "faction", key = "army" } end
	if r(6) == 1 then b.headshots = 4 end
	if r(8) == 1 then b.rank_up = "veteran" end
	if r(8) == 1 then b.achievements = { "Geologist" } end
	if r(6) == 1 then b.surrendered = 1 end
	if r(6) == 1 then b.helped = 2 end
	if r(4) == 1 then b.rad_peak = 0.8 end
	if r(6) == 1 then b.crafted = 2 end
	if r(8) == 1 then b.lives_lost = 1 end
	if r(5) == 1 then b.walked = 12000 end
	if r(5) == 1 then b.meds = 4 end
	return b
end

function T.real_templates_render_without_leftover_placeholders()
	local r = bzm_util.rng(1234)
	local weathers = { "clear", "cloudy", "rain", "storm", "fog" }
	local bad = {}
	for i = 1, 400 do
		local ctx = calm_ctx({
			weather = weathers[r(5)], psy = r(4) == 1 and 0.2 or 1, sleep = r(5) == 1 and 0.9 or 0,
			health = r(5) == 1 and 0.2 or 1, hunger = r(6) == 1 and 0.9 or 0, thirst = r(6) == 1 and 0.9 or 0,
			money = ({ 100, 5000, 200000 })[r(3)], alone = r(2) == 1, days_alone = r(10), hour = r(24) - 1,
		})
		local text = bzm_journal.compose_day(random_buf(r), ctx, H.tr, i)
		if text:find("%$[%a_]") or text:find("bzm_") then
			table.insert(bad, text)
		end
		local causes = { "mutant", "stalker", "anomaly", "radiation", "psy", "emission", "bleeding", "fall", "hunger", "unknown" }
		local last = bzm_journal.compose_last(random_buf(r), ctx, causes[r(#causes)], H.tr, i)
		if last:find("%$[%a_]") or last:find("bzm_") or last:match("[%.!%?]%s*$") then
			table.insert(bad, "LAST: " .. last)
		end
	end
	H.eq(#bad, 0, "bad renders, first: " .. tostring(bad[1]))
end

function T.real_obituaries_render_for_every_cause()
	local bad = {}
	for i, cat in ipairs(bzm_obituary.CAUSES) do
		local run = dead_run()
		run.death.cat = cat
		run.death.key = (cat == "faction" or cat == "stalker") and "bandit" or (cat == "mutant" and "bloodsucker" or "electric")
		if cat == "stalker" then run.death.name = "Vasya" end
		local text = bzm_obituary.compose(run, H.tr, i)
		local hl = bzm_obituary.headline(run, H.tr)
		for _, s in ipairs({ text, hl }) do
			if s:find("%$[%a_]") or s:find("bzm_") then table.insert(bad, cat .. ": " .. s) end
		end
	end
	H.eq(#bad, 0, "bad obituary renders, first: " .. tostring(bad[1]))
end

function T.real_text_has_no_double_spaces_with_empty_weather()
	local bad = {}
	for i, cat in ipairs(bzm_obituary.CAUSES) do
		for seed = 1, 6 do
			local run = dead_run()
			run.death.cat = cat
			run.death.weather = nil
			run.death.place = nil
			local s = bzm_obituary.compose(run, H.tr, seed) .. " | " .. bzm_obituary.headline(run, H.tr)
			if s:find("  ", 1, true) or s:find(" %.") or s:find(" ,") then table.insert(bad, s) end
		end
	end
	H.eq(#bad, 0, "untidy: " .. tostring(bad[1]))
end

function T.tidy_collapses_spaces_before_punctuation()
	H.eq(bzm_util.tidy("Shot  dead  , in Cordon ."), "Shot dead, in Cordon.")
	H.eq(bzm_util.tidy("  x  "), "x")
end

function T.psy_fragments_do_not_repeat_within_an_entry()
	local frags = {}
	local n = 1
	while H.strings["bzm_j_psy_" .. n] do table.insert(frags, H.strings["bzm_j_psy_" .. n]); n = n + 1 end
	H.ok(#frags > 0)
	for seed = 1, 300 do
		local text = bzm_journal.compose_day(busy_buf(), calm_ctx({ psy = 0.1 }), H.tr, seed)
		for _, f in ipairs(frags) do
			local count, pos = 0, 1
			while true do
				local a, b = text:find(f, pos, true)
				if not a then break end
				count = count + 1
				pos = b + 1
			end
			H.ok(count <= 1, "repeated psy fragment (seed " .. seed .. "): " .. f)
		end
	end
end

function T.faction_group_names_are_used_for_faction_placeholders()
	local tr = function(id)
		if id == "bzm_facname_stalker" then return "the Loners" end
		return fake_tr(id)
	end
	local run = dead_run()
	H.eq(bzm_obituary.vars(run, tr).faction, "the Loners")
	H.eq(bzm_journal.faction_name("dolg", fake_tr), "dolg", "falls back to the vanilla faction string")
end

return T
