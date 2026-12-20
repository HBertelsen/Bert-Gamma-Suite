-- Lightweight Loot Popups: rarity colours in the popup and the PDA message.
local H = require("harness")
local E = require("llp_engine")
local T = {}

local DEB = 300 -- a little more than the flush debounce (250 ms)
local BEIGE = "240,217,182"

local function fixture()
	E.ladder("med", 100)
	E.price("bandage", 0.5, "med")  -- common
	E.price("medkit", 80.5, "med")  -- 81 of 103 cheaper: rare
	E.price("vodka", 95.5, "med")   -- 97 of 103 cheaper: epic
end

function T.setup()
	E.install()
	_G.GetARGB = function(a, r, g, b) return string.format("%d,%d,%d", r, g, b) end
	fixture()
end

-- Text colour of every shown row, by its text.
local function probe(keep_cache)
	local HUD = llp_loot_popups.HUD
	local seen = {}
	for i = 1, #HUD.rows do
		local row = HUD.rows[i]
		rawset(row, "SetTextColor", function(_, c) seen[row:GetText()] = c end)
	end
	if not keep_cache then HUD.acache = {} end
	HUD:Update()
	return seen
end

function T.popup_names_get_their_tier_colour()
	E.start({})
	E.pickup("bandage")
	E.pickup("medkit")
	E.advance(DEB)
	E.advance(600)
	local c = probe()
	H.eq(c["Medkit"], "98,160,232")
	H.eq(c["Bandage"], BEIGE)
end

function T.pda_message_tints_names()
	E.start({ mode = "pda" })
	E.pickup("bandage")
	E.pickup("bandage")
	E.pickup("medkit")
	E.advance(DEB)
	H.eq(E.news[1].text, "Bandage x2, %c[255,98,160,232]Medkit%c[default]")
end

function T.colour_from_epic_leaves_rare_plain()
	E.start({ mode = "pda", rarity_from = "epic" })
	E.pickup("medkit")
	E.pickup("vodka")
	E.advance(DEB)
	H.eq(E.news[1].text, "Medkit, %c[255,178,120,226]Vodka%c[default]")

	E.install()
	_G.GetARGB = function(a, r, g, b) return string.format("%d,%d,%d", r, g, b) end
	fixture()
	E.start({})
	E.pickup("medkit")
	E.advance(DEB)
	E.advance(600)
	H.eq(probe()["Medkit"], "98,160,232", "rare is blue from uncommon")
	E.mcm["llp_loot_popups/rarity_from"] = "epic"
	llp_loot_popups.load_options()
	-- acache is not reset: only load_options -> Relayout may force the redraw
	H.eq(probe(true)["Medkit"], BEIGE, "rare is plain once the lowest colour is epic")
end

function T.rarity_off_changes_nothing()
	E.start({ mode = "pda", rarity = false })
	E.pickup("medkit")
	E.advance(DEB)
	H.eq(E.news[1].text, "Medkit")
end

function T.handed_in_quest_items_stay_plain()
	E.start({})
	news_manager.relocate_item(db.actor, "out", "medkit", 1)
	E.advance(600)
	H.eq(probe()["- Medkit"], BEIGE)
end

function T.unknown_item_is_plain()
	E.start({ mode = "pda" })
	E.pickup("walkie")
	E.advance(DEB)
	H.eq(E.news[1].text, "Walkie-talkie")
end

function T.scan_failure_leaves_everything_plain()
	ini_sys.section_for_each = function() error("boom") end
	E.start({ mode = "pda" })
	E.pickup("medkit")
	E.advance(DEB)
	E.pickup("medkit")
	E.advance(DEB)
	H.eq(#E.news, 2)
	H.eq(E.news[1].text, "Medkit")
	H.eq(E.news[2].text, "Medkit")
	H.ok(H.log_contains("rarity scan"), "the failure is logged")
	local n = 0
	for _, l in ipairs(H.log) do
		if l:find("rarity scan", 1, true) then n = n + 1 end
	end
	H.eq(n, 1, "logged once")
end

function T.switching_rarity_on_later_builds_the_ranking()
	E.start({ mode = "pda", rarity = false })
	E.mcm["llp_loot_popups/rarity"] = true
	E.callbacks.on_option_change()
	E.advance(2000)
	E.news = {}
	E.pickup("medkit")
	E.advance(DEB)
	H.eq(E.news[1].text, "%c[255,98,160,232]Medkit%c[default]")
end

function T.the_ranking_is_scanned_once_and_only_while_rarity_is_on()
	local scans = 0
	local orig = ini_sys.section_for_each
	ini_sys.section_for_each = function(...) scans = scans + 1; return orig(...) end
	E.start({ mode = "pda", rarity = false })
	E.pickup("medkit")
	E.advance(DEB)
	H.eq(scans, 0, "no scan while rarity is off")
	E.mcm["llp_loot_popups/rarity"] = true
	E.callbacks.on_option_change()
	H.eq(scans, 1, "one scan when rarity is switched on")
	E.advance(2000)
	E.pickup("medkit")
	E.advance(DEB)
	E.mcm["llp_loot_popups/rarity_from"] = "rare"
	E.callbacks.on_option_change()
	E.pickup("vodka")
	E.advance(DEB)
	H.eq(scans, 1, "still one scan after more loot and option changes")
end

function T.preview_shows_one_item_per_coloured_tier()
	E.items = {}
	E.ladder("med", 100)
	E.price("bandage", 0.5, "med")
	E.price("medkit", 80.5, "med")
	E.price("vodka", 95.5, "med")
	E.price("compass", 1000, "med") -- legendary
	E.price("walkie", 9000, "other")
	E.start({})
	E.mcm["llp_loot_popups/mode"] = "pda"
	E.callbacks.on_option_change()
	E.advance(2000)
	local t = E.news[1].text
	H.ok(t:find("^Loot popup preview\\nBandage x3, "), "starts with the plain preview: " .. t)
	for _, code in ipairs({ "%c[255,126,196,98]", "%c[255,98,160,232]", "%c[255,178,120,226]", "%c[255,238,150,54]" }) do
		H.ok(t:find(code, 1, true), "has " .. code .. " in " .. t)
	end
end

function T.preview_sample_never_merges_with_the_fixed_medkit_row()
	E.items = {}
	E.price("bandage", 1, "med")
	E.price("medkit", 2, "med") -- the only uncommon item, so it is its tier's sample
	E.start({})
	E.mcm["llp_loot_popups/mode"] = "pda"
	E.callbacks.on_option_change()
	E.advance(2000)
	local t = E.news[1].text
	local _, n = t:gsub("Medkit", "")
	H.eq(n, 2, "fixed Medkit row plus its own sample entry: " .. t)
	H.ok(not t:find("Medkit x2", 1, true), "never merged: " .. t)
end

function T.debug_log_reports_the_scan()
	E.start({ debug_log = true })
	E.pickup("medkit")
	E.advance(DEB)
	local hit
	for _, l in ipairs(H.log) do
		if l:find("rarity scan:", 1, true) then hit = l end
	end
	H.ok(hit, "scan stats logged")
	H.ok(hit:find("103 items", 1, true), "item count in: " .. tostring(hit))
end

function T.no_scan_stats_without_debug_log()
	E.start({})
	E.pickup("medkit")
	E.advance(DEB)
	local seen = false
	for _, l in ipairs(H.log) do
		if l:find("rarity scan:", 1, true) then seen = true end
	end
	H.ok(not seen, "nothing logged")
end

return T
