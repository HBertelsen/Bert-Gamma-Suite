local H = require("harness")
local T = {}

local NOUNS = {
	blw_n_fac_bandit_one = "a bandit", blw_n_fac_bandit_many = "bandits",
	blw_n_mut_bloodsucker_one = "a bloodsucker", blw_n_mut_bloodsucker_many = "bloodsuckers",
	blw_n_haz_electric = "an Electro anomaly", blw_n_haz_unknown = "the Zone",
	blw_n_haz_emission = "the Emission",
	blw_n_facname_dolg = "Duty", blw_n_facname_stalker = "the Loners",
	st_rank_veteran = "Veteran", l02_garbage = "Garbage",
}

-- every blw_ base has 2 variants echoing the base name and its placeholders
local function fake_tr(id)
	if NOUNS[id] then return NOUNS[id] end
	local base, n = id:match("^(blw_[%w_]-)_(%d+)$")
	if base and not base:find("^blw_n_") and tonumber(n) <= 2 then
		return "<" .. base .. "#" .. n .. ">."
	end
	return id
end

local function info(extra)
	local t = {
		name = "Vasya Gnoy", faction = "dolg", rank = "veteran",
		mates = { "Petro" }, lost = { "Ivan Shpak" },
		from = "the Car Park", target = "the Army Warehouses",
		place = "near the old tunnel", level = "l02_garbage",
		cause = { cat = "mutant", key = "bloodsucker" },
		hour = 2, minute = 14,
	}
	for k, v in pairs(extra or {}) do t[k] = v end
	return t
end

function T.facts_translate_names_and_killer()
	local f = blw_story.facts(info(), fake_tr)
	H.eq(f.name, "Vasya Gnoy")
	H.eq(f.faction, "Duty")
	H.eq(f.rank, "Veteran")
	H.eq(f.friend, "Petro")
	H.eq(f.lost, "Ivan Shpak")
	H.eq(f.target, "the Army Warehouses")
	H.eq(f.level, "Garbage")
	H.eq(f.killer, "a bloodsucker")
	H.eq(f.time, "02:14")
	H.eq(f.cat, "mutant")
	local s = blw_story.facts(info({ cause = { cat = "stalker", key = "bandit" } }), fake_tr)
	H.eq(s.killer, "bandits", "human killers come in packs")
	local e = blw_story.facts(info({ cause = { cat = "emission" } }), fake_tr)
	H.eq(e.killer, "the Emission")
	local u = blw_story.facts(info({ cause = { cat = "weird" } }), fake_tr)
	H.eq(u.cat, "unknown")
end

function T.compose_has_head_context_final_and_sign()
	local note = blw_story.compose(blw_story.facts(info(), fake_tr), fake_tr, 7)
	H.contains(note.head, "<blw_head#")
	H.contains(note.body, "<blw_final_mutant#")
	H.contains(note.sign, "<blw_sign#")
	local context = note.body:find("<blw_plan#", 1, true) or note.body:find("<blw_lost#", 1, true) or note.body:find("<blw_friend#", 1, true)
	H.ok(context, "a context line: " .. note.body)
	H.not_contains(note.body, "<blw_stash#")
	H.not_contains(note.body, "<blw_to_you#")
end

function T.alone_when_no_mates_and_no_plan()
	local f = blw_story.facts(info({ mates = {}, lost = {}, target = false }), fake_tr)
	local note = blw_story.compose(f, fake_tr, 3)
	H.contains(note.body, "<blw_alone#")
end

function T.stash_and_to_you_only_when_flagged()
	local f = blw_story.facts(info({ stash = true, you = "Krot" }), fake_tr)
	local note = blw_story.compose(f, fake_tr, 5)
	H.contains(note.body, "<blw_stash#")
	H.contains(note.body, "<blw_to_you#")
end

function T.every_cause_has_a_final_line()
	for _, cat in ipairs({ "mutant", "stalker", "anomaly", "emission", "psy", "bleeding", "unknown" }) do
		local note = blw_story.compose(blw_story.facts(info({ cause = { cat = cat, key = "electric" } }), fake_tr), fake_tr, 9)
		H.contains(note.body, "<blw_final_" .. cat .. "#")
	end
end

function T.squad_memory_records_places_and_losses_capped()
	local mem = blw_story.new_memory()
	for i = 1, 8 do blw_story.squad_event(mem, 7, "enter", { place = "P" .. i, day = i }) end
	blw_story.squad_event(mem, 7, "lost", { name = "Ivan", day = 3 })
	local s = mem.squads[7]
	H.eq(#s.places, blw_story.MAX_PLACES)
	H.eq(s.places[#s.places].place, "P8")
	H.eq(s.lost[1].name, "Ivan")
	H.eq(blw_story.last_place(mem, 7, "P8"), "P7", "previous place differs from current")
	blw_story.prune(mem, function(id) return id ~= 7 end)
	H.eq(mem.squads[7], nil, "dead squads pruned")
end

function T.compose_is_deterministic()
	local f = blw_story.facts(info(), fake_tr)
	local a = blw_story.compose(f, fake_tr, 42)
	local b = blw_story.compose(f, fake_tr, 42)
	H.eq(a.body, b.body)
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
	local missing = {}
	for _, b in ipairs(blw_story.REQUESTED_BASES) do
		if variants(b) < 1 then missing[#missing + 1] = b end
	end
	for _, id in ipairs({ "blw_note_name", "blw_note_descr" }) do
		if not H.strings[id] then missing[#missing + 1] = id end
	end
	H.eq(#missing, 0, "missing: " .. table.concat(missing, ", "))
end

function T.real_notes_render_cleanly()
	local r = blw_util.rng(99)
	local cats = { "mutant", "stalker", "anomaly", "emission", "psy", "bleeding", "unknown" }
	local facs = { "stalker", "bandit", "dolg", "freedom", "csky", "ecolog", "killer", "army", "monolith", "renegade", "greh", "isg" }
	local bad = {}
	for i = 1, 300 do
		local inf = info({
			faction = facs[r(#facs)],
			cause = { cat = cats[r(#cats)], key = ({ "bloodsucker", "bandit", "electric" })[r(3)] },
			mates = r(2) == 1 and { "Petro" } or {},
			lost = r(2) == 1 and { "Ivan" } or {},
			target = r(2) == 1 and "the Army Warehouses" or false,
			from = r(2) == 1 and "the Car Park" or false,
			stash = r(3) == 1, you = r(3) == 1 and "Krot" or nil,
		})
		local note = blw_story.compose(blw_story.facts(inf, H.tr), H.tr, i)
		local all = note.head .. " | " .. note.body .. " | " .. note.sign
		if all:find("%$[%a_]") or all:find("blw_") or all:find("  ", 1, true) then
			bad[#bad + 1] = all
		end
	end
	H.eq(#bad, 0, "bad note: " .. tostring(bad[1]))
end

function T.a_reused_squad_id_with_another_faction_starts_fresh()
	local mem = blw_story.new_memory()
	blw_story.squad_event(mem, 9, "enter", { place = "Car Park", day = 1, faction = "dolg" })
	blw_story.squad_event(mem, 9, "lost", { name = "Ivan", day = 1, faction = "dolg" })
	blw_story.squad_event(mem, 9, "enter", { place = "Depot", day = 2, faction = "bandit" })
	H.eq(#blw_story.lost_names(mem, 9), 0, "the bandits do not mourn Duty's dead")
	H.eq(blw_story.last_place(mem, 9, nil), "Depot")
end

return T
