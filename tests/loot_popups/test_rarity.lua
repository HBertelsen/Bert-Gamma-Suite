-- Lightweight Loot Popups: llp_rarity, price-within-kind ranking into five tiers.
local H = require("harness")
local T = {}

local R = function() return llp_rarity end

-- a fake ini over { [sec] = {inv_name, class, kind, cost} }; stops the walk on a true return, like the engine
local function fake_ini(t)
	return {
		section_for_each = function(_, fn)
			local keys = {}
			for k in pairs(t) do keys[#keys + 1] = k end
			table.sort(keys)
			for _, k in ipairs(keys) do
				local r = fn(k)
				if type(r) ~= "boolean" then error("callback must return a boolean, got " .. type(r)) end
				if r == true then return end
			end
		end,
		r_string_ex = function(_, sec, key) return t[sec] and t[sec][key] end,
		r_float_ex = function(_, sec, key) return t[sec] and t[sec][key] end,
	}
end

local function ladder(group, n) -- items g_1..g_n costing 1..n
	local items = {}
	for i = 1, n do items[i] = { sec = group .. "_" .. i, group = group, cost = i } end
	return items
end

function T.tier_cut_points()
	H.eq(R().tier_of_share(0), 1); H.eq(R().tier_of_share(0.4999), 1)
	H.eq(R().tier_of_share(0.5), 2); H.eq(R().tier_of_share(0.7499), 2)
	H.eq(R().tier_of_share(0.75), 3); H.eq(R().tier_of_share(0.8999), 3)
	H.eq(R().tier_of_share(0.9), 4); H.eq(R().tier_of_share(0.9699), 4)
	H.eq(R().tier_of_share(0.97), 5); H.eq(R().tier_of_share(0.99), 5)
end

function T.rank_within_its_kind()
	local items = ladder("med", 100)
	items[#items + 1] = { sec = "lonely", group = "gun", cost = 1e6 }
	local r = R().rank(items)
	H.eq(r.med_50, 1); H.eq(r.med_51, 2); H.eq(r.med_75, 2); H.eq(r.med_76, 3)
	H.eq(r.med_90, 3); H.eq(r.med_91, 4); H.eq(r.med_97, 4); H.eq(r.med_98, 5); H.eq(r.med_100, 5)
	H.eq(r.lonely, 1, "the only item of its kind is common, whatever it costs")
end

function T.equal_prices_share_the_lower_tier()
	local r = R().rank({ { sec = "a", group = "g", cost = 1 }, { sec = "b", group = "g", cost = 2 },
		{ sec = "c", group = "g", cost = 2 }, { sec = "d", group = "g", cost = 2 } })
	H.eq(r.b, 1); H.eq(r.c, 1); H.eq(r.d, 1)
end

function T.group_from_kind_or_class()
	H.eq(R().group_of(" W_Rifle ", "WP_AK74"), "w_rifle")
	H.eq(R().group_of(nil, "WP_AK74"), "weapon"); H.eq(R().group_of("", "G_F1"), "grenade")
	H.eq(R().group_of(nil, "E_HLMET"), "helmet"); H.eq(R().group_of(nil, "E_STLK"), "outfit")
	H.eq(R().group_of(nil, "SCRPTART"), "artefact"); H.eq(R().group_of(nil, "ARTEFACT"), "artefact")
	H.eq(R().group_of(nil, "AMMO_S"), "ammo"); H.eq(R().group_of(nil, "S_VOG25"), "ammo")
	H.eq(R().group_of(nil, "S_OG7B"), "ammo"); H.eq(R().group_of(nil, "S_M209"), "ammo")
	H.eq(R().group_of(nil, "S_ACTOR"), "s_actor")
	H.eq(R().group_of(nil, "II_FOOD"), "ii_food"); H.eq(R().group_of(nil, nil), "misc")
end

function T.scan_reads_items_and_skips_the_rest()
	local ranks, groups = R().scan(fake_ini({
		medkit = { inv_name = "st_medkit", class = "II_MEDKI", kind = "i_medical", cost = 300 },
		no_name = { class = "II_MEDKI", cost = 300 },
		free = { inv_name = "x", class = "II_MEDKI", cost = 0 },
		no_class = { inv_name = "x", cost = 300 },
		bread = { inv_name = "st_bread", class = "II_FOOD", cost = 50 },
	}))
	H.eq(ranks.medkit, 1); H.eq(groups.medkit, "i_medical")
	H.eq(ranks.bread, 1, "the walk did not stop after the first item"); H.eq(groups.bread, "ii_food")
	H.eq(ranks.no_name, nil); H.eq(ranks.free, nil); H.eq(ranks.no_class, nil)
end

function T.samples_prefer_the_given_kind()
	local items = ladder("med", 100)
	for _, it in ipairs(ladder("gun", 4)) do items[#items + 1] = it end
	local ranks = R().rank(items)
	local groups = {}
	for _, it in ipairs(items) do groups[it.sec] = it.group end
	local s = R().samples(ranks, groups, "med")
	H.eq(s[2], "med_51"); H.eq(s[3], "med_76"); H.eq(s[4], "med_91"); H.eq(s[5], "med_100")
	H.eq(s[1], nil, "no sample for common")
	local g = R().samples(ranks, groups, "gun") -- gun_3 uncommon, gun_4 rare; the rest from med
	H.eq(g[2], "gun_3"); H.eq(g[3], "gun_4"); H.eq(g[4], "med_91")
	H.eq(R().samples({}, {}, "med")[2], nil)
end

function T.tint_wraps_the_whole_entry()
	H.eq(R().tint("Medkit x2", nil), "Medkit x2")
	H.eq(R().tint("Medkit x2", { 98, 160, 232 }), "%c[255,98,160,232]Medkit x2%c[default]")
end

return T
