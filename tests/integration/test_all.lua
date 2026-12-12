-- All four Living Zone addons loaded together, talking to each other.
local H = require("harness")
local M = require("mock_engine")
local U = require("ui_mock")
local T = {}

local function boot()
	M.install({})
	M.install_world({})
	U.install_ui()
	bzm_archive.set_base_path(H.fresh_dir("integ"))
	local values = { ["last_words/chance"] = 0, ["last_words/stash_chance"] = 0, ["dreams/chance"] = 100,
		["dreams/fallen_chance"] = 0, ["acquaintances/greet_chance"] = 100 }
	_G.ui_mcm = { get = function(k) return values[k] end }
	math.randomseed(7)
	bzm_tracker.on_game_start()
	bzm_remember.on_game_start()
	blw_lastwords.on_game_start()
	bac_tracker.on_game_start()
	bdr_dreams.on_game_start()
	M.fire("load_state", {})
	M.fire("actor_on_first_update")
	M.advance(1, 3000, 3)
	return bzm_tracker.get_run()
end

local function errors()
	local bad = {}
	for _, l in ipairs(H.log) do
		if l:find("!BZM") or l:find("!BLW") or l:find("!BAC") or l:find("!BDR") then bad[#bad + 1] = l end
	end
	return bad
end

function T.a_friend_dies_leaves_a_note_and_haunts_your_sleep()
	local run = boot()
	H.ok(run, "Zone Memory run")
	-- meet Vasya
	local v = M.stalker("Vasya Gnoy", "dolg", M.vec(3, 0, 0))
	M.fire("npc_on_use", v, M.actor)
	H.ok(bac_tracker.knows(v._id, "Vasya Gnoy"))
	-- Vasya dies to a bloodsucker
	v._dead = true
	M.fire("npc_on_death_callback", v, M.monster("bloodsucker_strong"))
	-- Acquaintances -> death notice + Zone Memory timeline
	local e = bac_registry.lookup(bac_tracker.get_registry(), v._id, "Vasya Gnoy")
	H.eq(e.status, "dead")
	local tl = run.timeline[#run.timeline]
	local found_tl = false
	for _, x in ipairs(run.timeline) do
		if x.k == "acquaintance_died" and x.name == "Vasya Gnoy" then found_tl = true end
	end
	H.ok(found_tl, "timeline entry")
	-- Last Words -> a note is guaranteed for someone you knew, and it speaks to you
	local note_item
	for _, it in ipairs(M.created) do if it._sec == "blw_note" then note_item = it end end
	H.ok(note_item, "note in the corpse")
	local stored = blw_lastwords.get_note(note_item._id)
	H.ok(stored.you, "written to you")
	-- reading it copies it into the journal
	blw_lastwords.read_note(note_item)
	local kinds = {}
	for _, j in ipairs(run.journal) do kinds[j.kind] = (kinds[j.kind] or 0) + 1 end
	H.eq(kinds.found_note, 1)
	-- the day weighs on you: sleep, wake, dream
	M.info.sleep_active = true
	M.fire("actor_on_sleep", 7)
	M.advance(7 * 3600, 500)
	M.info.sleep_active = nil
	M.advance(3, 3000, 3)
	H.ok(ui_bdr_dream.get_dialog() and ui_bdr_dream.get_dialog():IsShown(), "dream shown")
	kinds = {}
	for _, j in ipairs(run.journal) do kinds[j.kind] = (kinds[j.kind] or 0) + 1 end
	H.eq(kinds.dream, 1, "dream in the journal")
	-- views render the new kinds
	local jv = bzm_views.journal(run, H.tr)
	local labels = 0
	for _, j in ipairs(jv) do
		if j.header:find("(dream)", 1, true) or j.header:find("(found note)", 1, true) then labels = labels + 1 end
	end
	H.eq(labels, 2)
	local tlv = bzm_views.timeline(run, H.tr)
	local txt = ""
	for _, l in ipairs(tlv) do txt = txt .. l.text .. "\n" end
	H.contains(txt, "Vasya Gnoy, someone you knew, died in")
	local bad = errors()
	H.eq(#bad, 0, table.concat(bad, " | "))
end

function T.all_addons_count_days_like_zone_memory()
	local run = boot()
	-- the game starts at 08:00; ten past midnight is already day 2
	M.set_clock(2012, 5, 13, 0, 10)
	M.advance(0, 3000, 3)
	H.eq(run.day, 2)
	local v = M.stalker("Vasya Gnoy", "dolg")
	M.fire("npc_on_use", v, M.actor)
	local e = bac_registry.lookup(bac_tracker.get_registry(), v._id, "Vasya Gnoy")
	H.eq(e.met_day, 2, "Acquaintances")
	v._dead = true
	M.fire("npc_on_death_callback", v, M.monster("dog_weak"))
	H.eq(e.death.day, 2)
	for _, it in ipairs(M.created) do
		if it._sec == "blw_note" then H.eq(blw_lastwords.get_note(it._id).day, 2, "Last Words") end
	end
	M.fire("monster_on_death_callback", M.monster("dog_weak"), M.actor)
	local ev = bdr_dreams.get_data().mem.events
	H.eq(ev[#ev].d, 2, "Dreams")
end

function T.contacts_window_and_journal_coexist()
	boot()
	local a = M.stalker("Alpha", "stalker")
	M.fire("npc_on_use", a, M.actor)
	local dlg = ui_bac_contacts.open_dialog()
	H.eq(#dlg.rows, 1)
	local j = ui_bzm_journal.open_dialog()
	H.ok(j)
	local bad = errors()
	H.eq(#bad, 0, table.concat(bad, " | "))
end

return T
