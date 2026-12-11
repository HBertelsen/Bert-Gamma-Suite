local H = require("harness")
local T = {}

function T.serialize_round_trip_nested()
	local u = bzm_util
	local src = {
		name = 'Sasha "Krot" Petrov',
		note = "line one\nline two \\ backslash",
		days = 23,
		ratio = 0.125,
		flags = { true, false },
		list = { "a", "b", "c" },
		nested = { factions = { bandit = { kills = 47 } } },
		[5] = "numeric key",
	}
	local s = u.serialize(src)
	H.ok(type(s) == "string" and s:sub(1, 6) == "return", "serialize returns a 'return' chunk")
	local back = u.deserialize(s)
	H.eq(back.name, src.name)
	H.eq(back.note, src.note)
	H.eq(back.days, 23)
	H.eq(back.ratio, 0.125)
	H.eq(back.flags[2], false)
	H.eq(back.list[3], "c")
	H.eq(back.nested.factions.bandit.kills, 47)
	H.eq(back[5], "numeric key")
end

function T.serialize_is_deterministic()
	local a = bzm_util.serialize({ b = 1, a = 2, c = { z = 1, y = 2 } })
	local b = bzm_util.serialize({ c = { y = 2, z = 1 }, a = 2, b = 1 })
	H.eq(a, b, "sorted keys give identical output")
end

function T.deserialize_rejects_garbage_and_code()
	local t, err = bzm_util.deserialize("return { broken = ")
	H.eq(t, nil)
	H.ok(err, "error message given")
	-- no access to globals while loading
	local t2 = bzm_util.deserialize("return { x = os and os.time and 1 or 2 }")
	H.eq(t2.x, 2, "loaded in empty environment")
	H.eq(bzm_util.deserialize("return 5"), nil, "non-table rejected")
end

function T.fill_replaces_known_and_keeps_unknown()
	local s = bzm_util.fill("Killed $count $targets near $level, $nope.", { count = 3, targets = "bandits", level = "Garbage" })
	H.eq(s, "Killed 3 bandits near Garbage, $nope.")
end

function T.fill_prefers_longest_placeholder()
	H.eq(bzm_util.fill("$target/$targets", { target = "a dog", targets = "dogs" }), "a dog/dogs")
end

function T.rng_is_deterministic_and_in_range()
	local r1, r2 = bzm_util.rng(42), bzm_util.rng(42)
	for i = 1, 50 do
		local a, b = r1(7), r2(7)
		H.eq(a, b)
		H.ok(a >= 1 and a <= 7, "in range")
	end
	local r3 = bzm_util.rng(43)
	local same = 0
	local r4 = bzm_util.rng(42)
	for i = 1, 20 do if r3(1000) == r4(1000) then same = same + 1 end end
	H.ok(same < 5, "different seeds differ")
end

function T.hash_is_stable()
	H.eq(bzm_util.hash("abc"), bzm_util.hash("abc"))
	H.ok(bzm_util.hash("abc") ~= bzm_util.hash("abd"))
end

function T.formatting()
	local u = bzm_util
	H.eq(u.fmt_int(1234567), "1 234 567")
	H.eq(u.fmt_int(-1500), "-1 500")
	H.eq(u.fmt_int(999), "999")
	H.eq(u.fmt_int(12.6), "13")
	H.eq(u.fmt_km(14230), "14.2")
	H.eq(u.fmt_dur(59), "0m")
	H.eq(u.fmt_dur(3 * 3600 + 25 * 60), "3h 25m")
	H.eq(u.fmt_dur(2 * 86400 + 5 * 3600), "2d 5h")
	H.eq(u.fmt_pct(0.413), "41%")
	H.eq(u.fmt_pct(0), "0%")
end

function T.safe_catches_and_logs_once()
	local calls = 0
	local function boom() calls = calls + 1; error("kaboom") end
	H.eq(bzm_util.safe("site_a", boom), nil)
	bzm_util.safe("site_a", boom)
	H.eq(calls, 2)
	local n = 0
	for _, l in ipairs(H.log) do if l:find("!BZM site_a", 1, true) then n = n + 1 end end
	H.eq(n, 1, "logged once per site")
	local a, b = bzm_util.safe("site_b", function(x) return x + 1, "two" end, 1)
	H.eq(a, 2)
	H.eq(b, "two")
end

function T.inc_top_sorted_keys()
	local u = bzm_util
	local t = {}
	u.inc(t, "bandit")
	u.inc(t, "bandit", 4)
	u.inc(t, "dolg", 2)
	H.eq(t.bandit, 5)
	local tops = u.top({ bandit = { kills = 5 }, dolg = { kills = 2 }, army = { kills = 0 } }, "kills", 5)
	H.eq(#tops, 2, "zero values excluded")
	H.eq(tops[1].key, "bandit")
	H.eq(tops[1].value, 5)
	local flat = u.top({ a = 1, b = 3 }, nil, 1)
	H.eq(flat[1].key, "b")
	local ks = u.sorted_keys({ b = 1, a = 1, [2] = 1, [1] = 1 })
	H.eq(ks[1], 1); H.eq(ks[2], 2); H.eq(ks[3], "a"); H.eq(ks[4], "b")
end

function T.cap_list_keeps_flagged_entries()
	local list = {}
	for i = 1, 10 do table.insert(list, { n = i, keep = (i == 2 or i == 3) }) end
	bzm_util.cap_list(list, 5, function(e) return e.keep end)
	H.eq(#list, 5)
	H.eq(list[1].n, 2, "kept milestone survives")
	H.eq(list[2].n, 3)
	H.eq(list[5].n, 10, "newest kept")
	-- if everything is flagged, oldest are dropped anyway
	local all = {}
	for i = 1, 8 do table.insert(all, { n = i }) end
	bzm_util.cap_list(all, 3, function() return true end)
	H.eq(#all, 3)
	H.eq(all[1].n, 6)
end

function T.join_list_and_trim()
	local u = bzm_util
	H.eq(u.join_list({ "Cordon" }, "and"), "Cordon")
	H.eq(u.join_list({ "Cordon", "Garbage" }, "and"), "Cordon and Garbage")
	H.eq(u.join_list({ "A", "B", "C" }, "and"), "A, B and C")
	H.eq(u.trim("  x y  "), "x y")
end

function T.deep_copy_is_independent()
	local a = { x = { y = 1 } }
	local b = bzm_util.deep_copy(a)
	b.x.y = 2
	H.eq(a.x.y, 1)
end

return T
