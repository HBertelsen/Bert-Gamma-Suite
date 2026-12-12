local H = require("harness")
local M = require("mock_engine")
local U = require("ui_mock")
local T = {}

local function boot(opts, m_data)
	opts = opts or {}
	rawset(_G, "bac_tracker", nil)
	rawset(_G, "bzm_tracker", nil)
	M.install(opts)
	M.install_world(opts)
	U.install_ui()
	local values = { ["last_words/chance"] = opts.chance or 100, ["last_words/stash_chance"] = opts.stash or 0 }
	_G.ui_mcm = { get = function(k) return values[k] end }
	blw_lastwords.on_game_start()
	if opts.before_load then opts.before_load() end
	M.fire("load_state", m_data or {})
	M.fire("actor_on_first_update")
end

local function scene()
	local victim = M.stalker("Vasya Gnoy", "dolg", M.vec(20, 0, 0))
	local petro = M.stalker("Petro", "dolg", M.vec(22, 0, 0))
	local ivan = M.stalker("Ivan Shpak", "dolg", M.vec(25, 0, 0))
	local park = M.make_smart("the Car Park")
	local wh = M.make_smart("the Army Warehouses")
	local sq = M.make_squad({ faction = "dolg", members = { victim, petro, ivan }, target_id = wh.id })
	M.fire("squad_on_enter_smart", sq, park)
	ivan._dead = true
	M.fire("squad_on_npc_death", sq, _G.alife():object(ivan._id), nil)
	table.remove(sq.members, 3)
	return victim, sq
end

local function find_note()
	for _, it in ipairs(M.created) do
		if it._sec == "blw_note" then return it end
	end
end

function T.note_is_written_from_what_happened()
	boot({})
	local victim = scene()
	local bs = M.monster("bloodsucker_strong")
	victim._dead = true
	M.fire("npc_on_death_callback", victim, bs)
	local note = find_note()
	H.ok(note, "note spawned")
	H.eq(note._parent, victim._id, "inside the corpse")
	local f = blw_lastwords.last_facts()
	H.eq(f.name, "Vasya Gnoy")
	H.eq(f.friend, "Petro")
	H.eq(f.lost, "Ivan Shpak")
	H.eq(f.from, "the Car Park")
	H.eq(f.target, "the Army Warehouses")
	H.eq(f.cat, "mutant")
	local stored = blw_lastwords.get_note(note._id)
	H.ok(stored and stored.body ~= nil, "text stored")
	H.eq(H.log_contains("!BLW"), false, table.concat(H.log, " | "))
end

function T.no_note_for_story_zombied_or_zero_chance()
	boot({})
	local story = M.stalker("Sidorovich", "trader")
	M.story[story._id] = "esc_m_trader"
	M.fire("npc_on_death_callback", story, M.actor)
	local zomb = M.stalker("Zombie", "zombied")
	M.fire("npc_on_death_callback", zomb, M.actor)
	H.eq(find_note(), nil)
	H.unload_all()
	boot({ chance = 0 })
	local v = M.stalker("Nobody", "stalker")
	M.fire("npc_on_death_callback", v, M.actor)
	H.eq(find_note(), nil, "chance 0")
end

function T.reading_opens_the_note_marks_stash_and_copies_to_journal()
	boot({ stash = 100 })
	local entries = {}
	_G.bzm_tracker = { get_run = function() return {} end, add_entry = function(kind, text) table.insert(entries, { kind = kind, text = text }) return true end }
	local victim = scene()
	M.fire("npc_on_death_callback", victim, M.monster("dog_weak"))
	local note = find_note()
	note.parent = function() return M.actor end
	H.eq(blw_lastwords.menu_read(note), H.tr("st_item_read"))
	blw_lastwords.read_note(note)
	H.ok(ui_blw_note.get_dialog() and ui_blw_note.get_dialog():IsShown(), "note window shown")
	H.eq(#M.stashes, 1, "stash marked")
	H.eq(entries[1].kind, "found_note")
	blw_lastwords.read_note(note)
	H.eq(#M.stashes, 1, "stash only once")
	H.eq(#entries, 1, "journal copy only once")
end

function T.unknown_note_shows_fallback()
	boot({})
	local stray = M.spawn("blw_note", { sec = "blw_note" })
	blw_lastwords.read_note(stray)
	local dlg = ui_blw_note.get_dialog()
	H.ok(dlg and dlg:IsShown(), "shown")
	H.eq(H.log_contains("!BLW"), false, table.concat(H.log, " | "))
end

function T.save_load_prunes_notes_of_items_that_no_longer_exist()
	boot({})
	local victim = scene()
	M.fire("npc_on_death_callback", victim, M.actor)
	local note = find_note()
	local m = {}
	M.fire("save_state", m)
	H.ok(m.blw and m.blw.notes[note._id], "saved")
	-- the corpse was cleaned up
	M.objects[note._id] = nil
	H.unload_all()
	boot({}, m)
	H.eq(blw_lastwords.get_note(note._id), nil, "pruned")
end

function T.acquaintance_always_writes_to_you()
	boot({ chance = 0 })
	_G.bac_tracker = { knows = function(id) return true end, player_name = function() return "Krot" end }
	local victim = scene()
	M.fire("npc_on_death_callback", victim, M.monster("dog_weak"))
	H.ok(find_note(), "guaranteed for acquaintances")
	H.eq(blw_lastwords.last_facts().you, "Krot")
end

function T.every_xml_node_requested_by_the_note_window_exists()
	boot({})
	U.reset_requests()
	ui_blw_note.open({ head = "Scrawled on a map:", body = "We were heading north.", sign = "- V" })
	local missing = U.missing_nodes("ui_blw.xml", H.ROOT .. "/configs/ui/ui_blw.xml")
	H.ok(#U.requested > 3, "recorded")
	H.eq(#missing, 0, "missing nodes: " .. table.concat(missing, ", "))
end

function T.item_section_is_defined()
	local f = io.open(H.ROOT .. "/configs/items/items/items_blw.ltx", "r")
	H.ok(f, "items_blw.ltx exists")
	local s = f:read("*a")
	f:close()
	H.contains(s, "[blw_note]:identity_immunities")
	H.contains(s, "use1_action_functor")
	H.contains(s, "blw_lastwords.read_note")
	H.contains(s, "blw_lastwords.menu_read")
end

function T.targets_are_named_like_the_game_names_smarts()
	boot({})
	local victim = M.stalker("Vasya Gnoy", "dolg", M.vec(20, 0, 0))
	-- the squad's target is the actor (squads hunt the player): no place to name
	local sq = M.make_squad({ faction = "dolg", members = { victim }, target_id = 0 })
	local nameless = M.make_smart(nil)
	M.fire("squad_on_enter_smart", sq, nameless)
	M.fire("npc_on_death_callback", victim, M.monster("dog_weak"))
	local f = blw_lastwords.last_facts()
	H.eq(f.target, nil, "the actor is not a place")
	H.eq(f.from, nil, "a smart without a display name is left out")
	local b = blw_lastwords.get_note(M.created[#M.created]._id).body
	H.not_contains(b, "smart_")
	H.not_contains(b, "Sasha Krot")
end

function T.emission_deaths_are_not_blamed_on_the_victims_faction()
	boot({})
	local victim = M.stalker("Vasya Gnoy", "dolg", M.vec(20, 0, 0))
	M.surge = true
	-- the surge kills with npc:kill(npc)
	M.fire("npc_on_death_callback", victim, victim)
	H.eq(blw_lastwords.last_facts().cat, "emission")
	M.surge = false
	local other = M.stalker("Petro", "stalker", M.vec(22, 0, 0))
	M.fire("npc_on_death_callback", other, other)
	H.eq(blw_lastwords.last_facts().cat, "unknown", "killed by itself, no storm: unknown")
end

function T.notes_whose_id_now_belongs_to_another_object_are_pruned()
	boot({})
	local victim = scene()
	M.fire("npc_on_death_callback", victim, M.actor)
	local note = find_note()
	local m = {}
	M.fire("save_state", m)
	-- the note was destroyed and its id went to something else
	H.unload_all()
	boot({ before_load = function() M.spawn("bread", { id = note._id, sec = "bread" }) end }, m)
	H.ok(M.objects[note._id] and M.objects[note._id]._sec == "bread", "id reused")
	H.eq(blw_lastwords.get_note(note._id), nil, "pruned")
end

return T
