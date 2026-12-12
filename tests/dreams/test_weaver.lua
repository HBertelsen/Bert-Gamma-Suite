local H = require("harness")
local T = {}

local NOUNS = {
	bdr_n_mut_bloodsucker_one = "a bloodsucker", bdr_n_mut_bloodsucker_many = "bloodsuckers",
	bdr_n_mut_unknown_one = "something", bdr_n_mut_unknown_many = "things",
	bdr_n_fac_bandit_one = "a bandit", bdr_n_fac_bandit_many = "bandits",
	bdr_n_haz_electric = "an Electro", bdr_n_haz_unknown = "the Zone",
	l01_escape = "Cordon", l02_garbage = "Garbage",
}

local function fake_tr(id)
	if NOUNS[id] then return NOUNS[id] end
	local base, n = id:match("^(bdr_[%w_]-)_(%d+)$")
	if base and not base:find("^bdr_n_") and tonumber(n) <= 2 then
		return "<" .. base .. "#" .. n .. " $target $targets $attacker $name $level $item $money>"
	end
	return id
end

local function yes(n) return 1 end
local function no(n) return n end

local function mem_with(events, day)
	local mem = bdr_memory.new_memory()
	for _, e in ipairs(events) do
		bdr_memory.record(mem, e[1], e[2], e[3] or day)
	end
	return mem
end

-------------------------------------------------------------------------------
-- memory
-------------------------------------------------------------------------------

function T.memory_keeps_only_recent_days()
	local mem = bdr_memory.new_memory()
	bdr_memory.record(mem, "kill", { cat = "mutant", key = "flesh" }, 1)
	bdr_memory.record(mem, "kill", { cat = "mutant", key = "dog" }, 3)
	bdr_memory.record(mem, "kill", { cat = "mutant", key = "boar" }, 5)
	H.eq(#mem.events, 2, "day 1 pruned on day 5")
	H.eq(#bdr_memory.recent(mem, 5), 2)
	H.eq(#bdr_memory.recent(mem, 5, 1), 1)
end

function T.record_once_per_day()
	local mem = bdr_memory.new_memory()
	H.ok(bdr_memory.record_once(mem, "rain", {}, 2))
	H.eq(bdr_memory.record_once(mem, "rain", {}, 2), nil)
	H.ok(bdr_memory.record_once(mem, "rain", {}, 3))
	H.ok(bdr_memory.record_once(mem, "place", { level = "a" }, 3, "level"))
	H.ok(bdr_memory.record_once(mem, "place", { level = "b" }, 3, "level"))
	H.eq(bdr_memory.record_once(mem, "place", { level = "a" }, 3, "level"), nil)
end

function T.memory_is_capped()
	local mem = bdr_memory.new_memory()
	for i = 1, bdr_memory.MAX_EVENTS + 40 do
		bdr_memory.record(mem, "kill", { cat = "mutant", key = "flesh" }, 4)
	end
	H.eq(#mem.events, bdr_memory.MAX_EVENTS)
end

function T.signals_from_events()
	local mem = mem_with({
		{ "kill", { cat = "mutant", key = "bloodsucker" } },
		{ "kill", { cat = "mutant", key = "bloodsucker" } },
		{ "kill", { cat = "mutant", key = "flesh" } },
		{ "kill", { cat = "human", key = "bandit" } },
		{ "neardeath", { cat = "mutant", key = "bloodsucker" } },
		{ "place", { level = "l01_escape" }, 3 },
		{ "place", { level = "l02_garbage" } },
		{ "artefact", { name = "Jellyfish" } },
		{ "money", { n = 1500 } }, { "money", { n = 900 } },
		{ "rain", {} },
	}, 4)
	local s = bdr_memory.signals(mem, 4, { psy_low = true, fallen = { name = "Ivan", level = "l01_escape" } })
	H.eq(s.kills_mutant[1].key, "bloodsucker")
	H.eq(s.kills_mutant[1].n, 2)
	H.eq(s.kills_human[1].key, "bandit")
	H.eq(s.neardeath.key, "bloodsucker")
	H.eq(s.places[1], "l02_garbage", "most recent place first")
	H.eq(s.places[2], "l01_escape")
	H.eq(s.artefact, "Jellyfish")
	H.eq(s.money, 2400)
	H.ok(s.rain)
	H.ok(s.psy_low)
	H.eq(s.fallen.name, "Ivan")
	H.eq(s.quiet, false)
	H.eq(s.bloody, false)
end

function T.quiet_and_bloody_days()
	local q = bdr_memory.signals(mem_with({ { "place", { level = "l01_escape" } } }, 2), 2)
	H.ok(q.quiet)
	local ev = {}
	for i = 1, 3 do ev[#ev + 1] = { "kill", { cat = "human", key = "bandit" } } end
	local b = bdr_memory.signals(mem_with(ev, 2), 2)
	H.ok(b.bloody, "three people is a bloody day")
	local boss = bdr_memory.signals(mem_with({ { "kill", { cat = "mutant", key = "chimera" } } }, 2), 2)
	H.eq(boss.boss, "chimera")
end

-------------------------------------------------------------------------------
-- mood
-------------------------------------------------------------------------------

local function sig(extra)
	local s = { kills_mutant = {}, kills_human = {}, places = { "l02_garbage" }, mutant_total = 0, human_total = 0 }
	for k, v in pairs(extra or {}) do s[k] = v end
	return s
end

function T.nightmare_triggers()
	for _, t in ipairs({
		{ neardeath = { cat = "mutant", key = "bloodsucker" } }, { companion_dead = "Petro" },
		{ psy_low = true }, { bloody = true }, { emission = true }, { boss = "chimera" },
	}) do
		H.eq(bdr_weaver.mood(sig(t), yes), "nightmare")
		H.ok(bdr_weaver.mood(sig(t), no) ~= "nightmare", "not always")
	end
end

function T.peace_on_quiet_days_and_strange_at_random()
	H.eq(bdr_weaver.mood(sig({ quiet = true }), no), "peace")
	H.eq(bdr_weaver.mood(sig({ quiet = false }), no), "memory")
	H.eq(bdr_weaver.mood(sig({ quiet = true }), yes), "strange", "the Zone does what it wants")
end

-------------------------------------------------------------------------------
-- motifs and text
-------------------------------------------------------------------------------

function T.nightmare_always_has_the_near_death()
	local s = sig({ neardeath = { cat = "mutant", key = "bloodsucker" }, kills_mutant = { { key = "bloodsucker", n = 2 } } })
	for seed = 1, 30 do
		local c = bdr_weaver.choose_motifs(s, "nightmare", fake_tr, bdr_util.rng(seed))
		H.eq(c[1].key, "neardeath", "seed " .. seed)
		H.eq(c[1].vars.attacker, "a bloodsucker")
	end
end

function T.motifs_come_from_signals()
	local s = sig({ kills_mutant = { { key = "bloodsucker", n = 3 } }, kills_human = { { key = "bandit", n = 1 } },
		artefact = "Jellyfish", money = 12400, rain = true })
	local seen = {}
	for seed = 1, 200 do
		for _, c in ipairs(bdr_weaver.choose_motifs(s, "memory", fake_tr, bdr_util.rng(seed))) do
			seen[c.key] = c
		end
	end
	for _, k in ipairs({ "kill_mutant", "kill_human", "place", "artefact", "money", "rain", "home", "zone" }) do
		H.ok(seen[k], "motif " .. k)
	end
	H.eq(seen.kill_mutant.vars.targets, "bloodsuckers")
	H.eq(seen.money.vars.money, "12 400")
	H.eq(seen.neardeath, nil, "nothing nearly killed us")
	H.eq(seen.controller, nil)
end

function T.peace_dreams_stay_gentle()
	local s = sig({ quiet = true, kills_mutant = { { key = "bloodsucker", n = 1 } }, emission = true })
	for seed = 1, 100 do
		for _, c in ipairs(bdr_weaver.choose_motifs(s, "peace", fake_tr, bdr_util.rng(seed))) do
			H.ok(c.key ~= "kill_mutant" and c.key ~= "emission" and c.key ~= "zone", c.key)
		end
	end
end

function T.fallen_former_character_motif()
	local s = sig({ fallen = { name = "Ivan Krotov", level = "l01_escape" } })
	local found
	for seed = 1, 100 do
		for _, c in ipairs(bdr_weaver.choose_motifs(s, "strange", fake_tr, bdr_util.rng(seed))) do
			if c.key == "fallen" then found = c end
		end
	end
	H.ok(found, "dreams of a former self")
	H.eq(found.vars.name, "Ivan Krotov")
	H.eq(found.vars.level, "Cordon")
end

function T.compose_open_motifs_close_title()
	local d = bdr_weaver.compose(sig({ neardeath = { cat = "mutant", key = "bloodsucker" } }), fake_tr, 3, yes)
	H.eq(d.mood, "nightmare")
	H.contains(d.title, "<bdr_title_nightmare#")
	H.contains(d.text, "<bdr_open_nightmare#")
	H.contains(d.text, "<bdr_m_neardeath#")
	H.contains(d.text, "<bdr_close_nightmare#")
	H.eq(d.motifs[1], "neardeath")
end

function T.missing_nouns_drop_the_motif()
	local s = sig({ kills_mutant = { { key = "weird", n = 1 } } })
	local tr = function(id)
		if id:find("^bdr_n_mut_") then return id end
		return fake_tr(id)
	end
	for seed = 1, 50 do
		for _, c in ipairs(bdr_weaver.choose_motifs(s, "memory", tr, bdr_util.rng(seed))) do
			H.ok(c.key ~= "kill_mutant")
		end
	end
end

-------------------------------------------------------------------------------
-- real templates
-------------------------------------------------------------------------------

local function variants(base)
	local n = 0
	while H.strings[base .. "_" .. (n + 1)] do n = n + 1 end
	return n
end

function T.real_templates_cover_every_base()
	H.load_strings()
	local missing = {}
	for _, b in ipairs(bdr_weaver.REQUESTED_BASES) do
		if variants(b) < 1 then missing[#missing + 1] = b end
	end
	H.eq(#missing, 0, "missing: " .. table.concat(missing, ", "))
end

function T.real_dreams_render_cleanly()
	H.load_strings()
	local r = bdr_util.rng(17)
	local muts = { "bloodsucker", "snork", "chimera", "blind_dog", "weird" }
	local facs = { "bandit", "dolg", "army", "monolith" }
	local bad, moods = {}, {}
	for i = 1, 400 do
		local s = sig({
			kills_mutant = r(2) == 1 and { { key = muts[r(#muts)], n = r(4) } } or {},
			kills_human = r(3) == 1 and { { key = facs[r(#facs)], n = 1 } } or {},
			neardeath = r(4) == 1 and { cat = ({ "mutant", "faction", "hazard" })[r(3)], key = ({ "bloodsucker", "bandit", "electric" })[r(3)] } or nil,
			companion_dead = r(6) == 1 and "Petro" or nil,
			fallen = r(5) == 1 and { name = "Ivan Krotov", level = "l01_escape" } or nil,
			emission = r(6) == 1, artefact = r(4) == 1 and "Jellyfish" or nil,
			money = r(5) == 1 and 12400 or nil, rain = r(3) == 1, psy_low = r(8) == 1,
			quiet = r(3) == 1,
		})
		local d = bdr_weaver.compose(s, H.tr, i)
		moods[d.mood] = true
		local all = d.title .. " | " .. d.text
		if all:find("%$[%a_]") or all:find("bdr_") or all:find("  ", 1, true) or d.title == "" or #d.text < 40 then
			bad[#bad + 1] = all
		end
	end
	H.eq(#bad, 0, "bad dream: " .. tostring(bad[1]))
	for _, m in ipairs(bdr_weaver.MOODS) do H.ok(moods[m], "mood seen: " .. m) end
end

return T
