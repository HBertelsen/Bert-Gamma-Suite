local H = require("harness")
local T = {}

local NOUNS = {
	bac_n_mut_bloodsucker_one = "a bloodsucker", bac_n_mut_unknown_one = "something",
	bac_n_fac_dolg_one = "a Duty soldier", bac_n_fac_stalker_one = "a loner",
	bac_n_facname_dolg = "Duty", bac_n_facname_stalker = "Loners",
	l01_escape = "Cordon", l02_garbage = "Garbage",
}

-- every bac_ base has 2 variants echoing the base name
local function fake_tr(id)
	if NOUNS[id] then return NOUNS[id] end
	local base, n = id:match("^(bac_[%w_]-)_(%d+)$")
	if base and not base:find("^bac_n_") and tonumber(n) <= 2 then
		return "<" .. base .. "#" .. n .. " $you $level $met_level $days $times $name $killer>"
	end
	return id
end

local function npc(extra)
	local t = { id = 501, name = "Vasya Gnoy", faction = "dolg", rank = "veteran",
		icon = "ui_inGame2_neutral_2", level = "l01_escape" }
	for k, v in pairs(extra or {}) do t[k] = v end
	return t
end

local function fresh()
	return bac_registry.new_registry()
end

-- roll that accepts every chance-based step
local function yes(n) return 1 end
-- roll that refuses every chance-based step
local function no(n) return n end

function T.first_meeting_creates_entry()
	local reg = fresh()
	local e, new = bac_registry.meet(reg, npc(), "talk", 3, 10)
	H.ok(new, "new acquaintance")
	H.eq(e.name, "Vasya Gnoy")
	H.eq(e.faction, "dolg")
	H.eq(e.met_day, 3)
	H.eq(e.met_level, "l01_escape")
	H.eq(e.times, 1)
	H.eq(e.talks, 1)
	H.eq(e.last_day, 3)
	H.eq(e.status, "alive")
	H.eq(bac_registry.count(reg), 1)
end

function T.meeting_kinds_update_counters()
	local reg = fresh()
	bac_registry.meet(reg, npc(), "talk", 3)
	bac_registry.meet(reg, npc(), "talk", 3)
	local e = bac_registry.meet(reg, npc(), "trade", 3)
	H.eq(e.times, 1, "same day is the same meeting")
	H.eq(e.talks, 2)
	H.eq(e.trades, 1)
	bac_registry.meet(reg, npc(), "trade", 3)
	H.eq(e.trades, 1, "one trade session per day")
	bac_registry.meet(reg, npc({ level = "l02_garbage" }), "greet", 5)
	H.eq(e.times, 2)
	H.eq(e.last_level, "l02_garbage")
	bac_registry.meet(reg, npc(), "companion", 6)
	H.ok(e.companion)
	bac_registry.meet(reg, npc(), "helped", 7)
	H.eq(e.helped, 1)
	H.eq(e.times, 4)
	bac_registry.meet(reg, npc(), "trade", 8)
	H.eq(e.trades, 2)
end

function T.id_reused_by_another_npc_starts_over()
	local reg = fresh()
	local a = bac_registry.meet(reg, npc(), "talk", 1)
	bac_registry.meet(reg, npc(), "trade", 1)
	H.ok(bac_registry.lookup(reg, 501, "Vasya Gnoy"))
	H.eq(bac_registry.lookup(reg, 501, "Other Guy"), nil, "name must match")
	local b, new = bac_registry.meet(reg, npc({ name = "Other Guy" }), "talk", 4)
	H.ok(new, "a different person")
	H.eq(b.trades, 0)
	H.eq(bac_registry.lookup(reg, 501, "Vasya Gnoy"), nil)
	H.ok(a ~= b)
end

function T.relationship_labels()
	local e = { times = 1, trades = 0, helped = 0, talks = 1 }
	H.eq(bac_registry.relationship(e), "once")
	e.times = 2
	H.eq(bac_registry.relationship(e), "known")
	e.times = 6
	H.eq(bac_registry.relationship(e), "friend")
	e.trades = 1
	H.eq(bac_registry.relationship(e), "friend", "one trade does not make a partner")
	e.trades = 3
	H.eq(bac_registry.relationship(e), "trader")
	e.companion = true
	H.eq(bac_registry.relationship(e), "comrade")
	e.helped = 1
	H.eq(bac_registry.relationship(e), "saved")
end

local function entry(extra)
	local reg = fresh()
	local e = bac_registry.meet(reg, npc(), "talk", 1)
	for k, v in pairs(extra or {}) do e[k] = v end
	return e
end

function T.greeting_priority_order()
	local ctx = { day = 20, level = "l02_garbage", you = "Krot", hostile = true, hurt = true, night = true }
	local e = entry({ helped = 1, companion = true, trades = 5, times = 9, last_day = 2 })
	local order = {}
	local function step()
		local b = bac_registry.greeting_base(e, ctx, yes)
		order[#order + 1] = b
		return b
	end
	H.eq(step(), "bac_greet_hostile"); ctx.hostile = false
	H.eq(step(), "bac_greet_hurt"); ctx.hurt = false
	H.eq(step(), "bac_greet_saved"); e.helped = 0
	H.eq(step(), "bac_greet_comrade"); e.companion = false
	H.eq(step(), "bac_greet_trader"); e.trades = 0
	H.eq(step(), "bac_greet_long"); e.last_day = 19
	H.eq(step(), "bac_greet_many"); e.times = 2
	H.eq(step(), "bac_greet_night"); ctx.night = false
	H.eq(step(), "bac_greet_fac_dolg")
end

function T.greeting_chance_steps_fall_through_to_again()
	local ctx = { day = 20, level = "l02_garbage", you = "Krot", night = true }
	local e = entry({ helped = 1, companion = true, trades = 5, times = 9, last_day = 19 })
	H.eq(bac_registry.greeting_base(e, ctx, no), "bac_greet_again")
	e.last_day = 2
	H.eq(bac_registry.greeting_base(e, ctx, no), "bac_greet_long", "long absence always shows")
	ctx.hurt = true
	H.eq(bac_registry.greeting_base(e, ctx, no), "bac_greet_hurt", "situations always win")
end

function T.pick_greeting_fills_vars()
	local e = entry({ times = 4, last_day = 8 })
	local s = bac_registry.pick_greeting(e, { day = 20, level = "l02_garbage", you = "Krot" }, fake_tr, 3)
	H.ok(s)
	H.contains(s, "Krot")
	H.contains(s, "Garbage")
	H.contains(s, "Cordon", "met_level translated")
	H.contains(s, " 12 ", "days since last meeting")
	H.contains(s, " 4 ", "times met before")
	H.not_contains(s, "$")
	-- missing templates -> nil, not a raw id
	H.eq(bac_registry.pick_greeting(e, { day = 20 }, function(id) return id end, 3), nil)
end

function T.faction_greeting_falls_back_when_missing()
	local function tr(id)
		if id:find("^bac_greet_fac_") then return id end
		return fake_tr(id)
	end
	local e = entry({ last_day = 19 })
	local r = 0
	-- accept everything: faction step is chosen but has no lines -> again
	local s = bac_registry.pick_greeting(e, { day = 20, level = "l02_garbage", you = "Krot" }, tr, 5, yes)
	H.contains(s, "<bac_greet_again#")
end

function T.should_greet_throttles()
	local reg = fresh()
	local e = bac_registry.meet(reg, npc(), "talk", 1)
	local now = { day = 1, real = 1000 }
	H.eq(bac_registry.should_greet(reg, e, now), false, "met today already")
	now.day = 3
	H.ok(bac_registry.should_greet(reg, e, now))
	bac_registry.mark_greeted(reg, e, now)
	H.eq(e.greet_day, 3)
	H.eq(bac_registry.should_greet(reg, e, now), false, "once per day")
	-- other person, same moment: global real-time cooldown
	local o = bac_registry.meet(reg, npc({ id = 777, name = "Petro" }), "talk", 1)
	H.eq(bac_registry.should_greet(reg, o, now), false, "cooldown between any two greetings")
	now.real = 1000 + bac_registry.COOLDOWN_REAL + 1
	H.ok(bac_registry.should_greet(reg, o, now))
	o.status = "dead"
	H.eq(bac_registry.should_greet(reg, o, now), false, "never the dead")
end

function T.death_text_per_cause()
	local e = entry({ times = 3 })
	local function d(cause, by_player)
		return bac_registry.death_text(e, { cause = cause, by_player = by_player, level = "l02_garbage" }, fake_tr, 4, yes)
	end
	local m = d({ cat = "mutant", key = "bloodsucker" })
	H.contains(m, "<bac_dead_mutant#")
	H.contains(m, "a bloodsucker")
	H.contains(m, "Vasya Gnoy")
	H.contains(m, "Garbage")
	H.contains(m, "<bac_dead_epitaph#", "epitaph after the notice")
	H.contains(d({ cat = "stalker", key = "dolg" }), "a Duty soldier")
	H.contains(d({ cat = "stalker", key = "dolg" }, true), "<bac_dead_player#")
	H.contains(d({ cat = "anomaly", key = "electric" }), "<bac_dead_unknown#")
	H.contains(d(nil), "<bac_dead_unknown#")
	H.contains(d({ cat = "mutant", key = "weird" }), "something", "unknown mutant noun")
end

function T.record_death_once()
	local reg = fresh()
	local e = bac_registry.meet(reg, npc(), "talk", 1)
	H.ok(bac_registry.record_death(e, { day = 5, level = "l02_garbage", cause = { cat = "mutant", key = "bloodsucker" } }))
	H.eq(e.status, "dead")
	H.eq(e.death.day, 5)
	H.eq(bac_registry.record_death(e, { day = 6 }), false, "second report ignored")
	H.eq(e.death.day, 5)
end

function T.cap_drops_least_important()
	local reg = fresh()
	for i = 1, 30 do
		local e = bac_registry.meet(reg, npc({ id = i, name = "N" .. i }), "talk", i)
		if i <= 5 then e.status = "dead" e.death = { day = i } end
		if i == 1 then e.helped = 1 end
	end
	bac_registry.cap(reg, 20)
	H.eq(bac_registry.count(reg), 20)
	H.ok(reg.people[1], "someone you saved is kept")
	H.eq(reg.people[2], nil, "old dead strangers go first")
	H.ok(reg.people[30], "recent ones stay")
end

function T.contacts_view_sorted_and_labelled()
	local reg = fresh()
	local a = bac_registry.meet(reg, npc({ id = 1, name = "Alive Old" }), "talk", 2)
	local b = bac_registry.meet(reg, npc({ id = 2, name = "Alive New" }), "trade", 9)
	local c = bac_registry.meet(reg, npc({ id = 3, name = "Dead One" }), "talk", 5)
	bac_registry.record_death(c, { day = 6, level = "l02_garbage", cause = { cat = "mutant", key = "bloodsucker" } })
	local rows = bac_registry.contacts_view(reg, fake_tr)
	H.eq(#rows, 3)
	H.eq(rows[1].name, "Alive New")
	H.eq(rows[2].name, "Alive Old")
	H.eq(rows[3].name, "Dead One")
	H.ok(rows[3].dead)
	H.eq(rows[1].faction, "Duty")
	H.eq(rows[1].rel, "once", "a single trade is not a partnership")
	local alive = bac_registry.contacts_view(reg, fake_tr, "alive")
	H.eq(#alive, 2)
	local dead = bac_registry.contacts_view(reg, fake_tr, "dead")
	H.eq(#dead, 1)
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
	for _, b in ipairs(bac_registry.REQUESTED_BASES) do
		if variants(b) < 1 then missing[#missing + 1] = b end
	end
	H.eq(#missing, 0, "missing: " .. table.concat(missing, ", "))
end

function T.real_lines_render_cleanly()
	H.load_strings()
	local facs = bac_registry.FACTION_KEYS
	local r = bac_util.rng(5)
	local bad = {}
	for i = 1, 300 do
		local e = entry({ faction = facs[r(#facs)], times = r(9), last_day = r(19),
			helped = r(4) == 1 and 1 or 0, companion = r(4) == 1, trades = r(5) })
		local ctx = { day = 20, level = "l02_garbage", you = "Krot", hostile = r(6) == 1,
			hurt = r(6) == 1, night = r(3) == 1 }
		local g = bac_registry.pick_greeting(e, ctx, H.tr, i)
		local cats = { "mutant", "stalker", "anomaly" }
		local dt = bac_registry.death_text(e, { cause = { cat = cats[r(3)], key = r(2) == 1 and "bloodsucker" or "dolg" },
			by_player = r(5) == 1, level = "l02_garbage" }, H.tr, i)
		for _, s in ipairs({ g or "NIL", dt }) do
			if s == "NIL" or s:find("%$[%a_]") or s:find("bac_") or s:find("  ", 1, true) then
				bad[#bad + 1] = s
			end
		end
	end
	H.eq(#bad, 0, "bad line: " .. tostring(bad[1]))
end

return T
