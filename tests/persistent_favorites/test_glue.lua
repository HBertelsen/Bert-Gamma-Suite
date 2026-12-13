-- Persistent Favorites: the shared list against a stand-in SortingPlus
local H = require("harness")
local T = {}

local E -- engine state for one test

local function engine(mcm, with_sp)
	E = { dir = H.fresh_dir("bpf"), state = {}, cb = {}, mcm = mcm or {}, sets = {} }
	_G.getFS = function() return { update_path = function(_, root, f) return E.dir .. (f or "") end } end
	_G.alife_storage_manager = { get_state = function() return E.state end }
	_G.RegisterScriptCallback = function(name, fn) E.cb[name] = fn end
	_G.ui_mcm = {
		get = function(k) return E.mcm[(k:gsub("^persistent_favorites/", ""))] end,
		set = function(k, v) E.sets[k] = v; E.mcm[(k:gsub("^persistent_favorites/", ""))] = v end,
	}
	-- false hides the stand-in SortingPlus; nil lets the script loader find it again
	if with_sp then rawset(_G, "zzz_rax_sortingplus_mcm", nil) else rawset(_G, "zzz_rax_sortingplus_mcm", false) end
end

local function file_path() return E.dir .. "bpf_favorites.txt" end

local function write_file(text)
	local f = assert(io.open(file_path(), "wb")); f:write(text); f:close()
end

local function file_lists() return bpf_store.read(file_path()) end

local function sp() return zzz_rax_sortingplus_mcm end

-- a save is loaded: SortingPlus reads its lists from the save data, then the first update runs
-- seen: the save was made with the addon running (it has lined this save up before)
local function load_save(fav, junk, seen)
	E.state = { rax_favorite_itms = {}, rax_junk_itms = {} }
	if seen == true then seen = { fav = true, junk = true } end
	if seen then E.state.bpf_seen_fav = seen.fav; E.state.bpf_seen_junk = seen.junk end
	for _, s in ipairs(fav or {}) do E.state.rax_favorite_itms[s] = "favorites" end
	for _, s in ipairs(junk or {}) do E.state.rax_junk_itms[s] = "junk" end
	sp().load_state(E.state)
	bpf_favorites.on_game_start()
	E.cb.actor_on_first_update()
end

local function new_game()
	E.state = {}
	bpf_favorites.on_game_start()
	E.cb.actor_on_first_update()
end

function T.first_load_seeds_the_file()
	engine(nil, true)
	load_save({ "medkit" }, { "vodka" })
	local l = file_lists()
	H.ok(l and l.fav.medkit, "medkit saved")
	H.ok(l.junk.vodka, "vodka saved")
end

function T.marking_writes_at_once()
	engine(nil, true)
	load_save({}, {})
	sp().set_favorite("bandage", true)
	H.ok(file_lists().fav.bandage, "set_favorite recorded")
	sp().key_toggle_junk("bread")
	H.ok(file_lists().junk.bread, "SortingPlus's own key handler recorded")
	sp().key_toggle_fav("bread")
	H.ok(file_lists().fav.bread and not file_lists().junk.bread, "favorite wins, junk mark goes")
end

function T.new_game_gets_the_shared_list()
	engine(nil, true)
	write_file("fav medkit\njunk vodka\n")
	new_game()
	H.ok(sp().is_favorite("medkit"), "medkit marked in the new run")
	H.ok(sp().is_junk("vodka"), "vodka junk in the new run")
end

function T.seen_save_is_brought_in_line()
	engine(nil, true)
	write_file("fav medkit\nfav bandage\n")
	load_save({ "medkit", "bread" }, {}, true)
	H.ok(sp().is_favorite("medkit"))
	H.ok(sp().is_favorite("bandage"), "missing one added")
	H.eq(sp().is_favorite("bread"), false, "extra one removed")
	H.eq(file_lists().fav.bread, nil, "the file is the authority")
end

function T.junk_off_leaves_junk_alone()
	engine({ junk = false }, true)
	write_file("junk vodka\n")
	load_save({}, { "bread" })
	H.ok(sp().is_junk("bread"), "save's junk kept")
	H.eq(sp().is_junk("vodka"), false, "file's junk not applied")
	sp().set_junk("sausage", true)
	H.eq(file_lists().junk.sausage, nil, "junk not saved")
end

function T.favorites_off_leaves_favorites_alone()
	engine({ favorites = false }, true)
	write_file("fav medkit\njunk vodka\n")
	load_save({ "bread" }, {})
	H.ok(sp().is_favorite("bread"), "save's favorite kept")
	H.eq(sp().is_favorite("medkit"), false, "file's favorite not applied")
	H.ok(sp().is_junk("vodka"), "junk still carried")
	sp().set_favorite("sausage", true)
	H.eq(file_lists().fav.sausage, nil, "favorite not saved")
end

function T.new_game_first_then_old_save_keeps_its_marks()
	engine(nil, true)
	new_game() -- the first run with the addon is a fresh one: nothing to seed
	load_save({ "medkit" }, { "vodka" })
	H.ok(sp().is_favorite("medkit"), "the old save keeps its favorite")
	H.ok(sp().is_junk("vodka"), "and its junk mark")
	H.ok(file_lists().fav.medkit and file_lists().junk.vodka, "both join the shared list")
end

function T.unseen_old_save_merges_into_the_list()
	engine(nil, true)
	write_file("fav bandage\n")
	load_save({ "medkit", "bread" }, {})
	for _, s in ipairs({ "bandage", "medkit", "bread" }) do
		H.ok(sp().is_favorite(s), s .. " marked")
		H.ok(file_lists().fav[s], s .. " in the file")
	end
end

function T.clear_removes_the_marks_now()
	engine(nil, true)
	write_file("fav medkit\njunk vodka\n")
	load_save({ "medkit" }, { "vodka" }, true)
	E.mcm.clear = true
	E.cb.on_option_change()
	H.eq(sp().is_favorite("medkit"), false, "favorite gone in this run")
	H.eq(sp().is_junk("vodka"), false, "junk mark gone in this run")
	load_save({}, {}, true)
	H.eq(sp().is_favorite("medkit"), false, "and stays gone after a reload")
end

function T.favorites_off_still_clears_a_junk_mark_that_became_favorite()
	engine({ favorites = false }, true)
	load_save({}, {}, true)
	sp().set_junk("bread", true)
	sp().set_favorite("bread", true) -- SortingPlus drops the junk mark
	H.eq(file_lists().junk.bread, nil, "the file follows")
	load_save({ "bread" }, {}, true)
	H.ok(sp().is_favorite("bread"), "a reload keeps the favorite")
end

function T.junk_off_still_clears_a_favorite_that_became_junk()
	engine({ junk = false }, true)
	load_save({}, {}, true)
	sp().set_favorite("bread", true)
	sp().set_junk("bread", true) -- SortingPlus drops the favorite
	H.eq(file_lists().fav.bread, nil, "the file follows")
	load_save({}, { "bread" }, true)
	H.ok(sp().is_junk("bread"), "a reload keeps the junk mark")
end

function T.turning_favorites_on_later_keeps_them()
	engine({ favorites = false }, true)
	load_save({ "medkit" }, {})        -- the file is made without favorites
	E.mcm.favorites = true
	-- the same save again, as it was saved: lined up for junk marks only
	load_save({ "medkit" }, {}, { junk = true })
	H.ok(sp().is_favorite("medkit"), "not wiped by the empty favorites list")
	H.ok(file_lists().fav.medkit, "now kept")
end

function T.clear_empties_the_file()
	engine(nil, true)
	write_file("fav medkit\njunk vodka\n")
	load_save({ "medkit" }, { "vodka" })
	E.mcm.clear = true
	E.cb.on_option_change()
	local l = file_lists()
	H.eq(next(l.fav), nil, "no favorites left in the file")
	H.eq(next(l.junk), nil, "no junk left in the file")
	H.eq(E.sets["persistent_favorites/clear"], false, "the tick is reset")
end

function T.double_toggle_ends_right()
	engine(nil, true)
	load_save({}, {})
	sp().set_favorite("medkit", true)
	sp().set_favorite("medkit", false)
	H.eq(file_lists().fav.medkit, nil)
end

function T.unknown_section_kept()
	engine(nil, true)
	write_file("fav item_from_a_removed_mod\nfav medkit\n")
	load_save({}, {})
	sp().set_favorite("bandage", true)
	H.ok(file_lists().fav.item_from_a_removed_mod, "kept in the file")
end

function T.no_sortingplus_logs_once()
	engine(nil, false)
	bpf_favorites.on_game_start()
	E.cb.actor_on_first_update()
	E.cb.actor_on_first_update()
	local n = 0
	for _, l in ipairs(H.log) do if l:find("!BPF SortingPlus not found", 1, true) then n = n + 1 end end
	H.eq(n, 1)
end

-- a file that cannot be written must never stop a save from loading
function T.a_file_error_does_not_stop_the_load()
	engine(nil, true)
	E.dir = "/nonexistent_dir_bpf/"
	H.install_base()
	load_save({ "medkit" }, {})
	H.ok(sp().is_favorite("medkit"), "the run keeps its marks")
	H.ok(H.log_contains("!BPF"), "the error is logged")
	sp().set_favorite("bandage", true)
	H.ok(sp().is_favorite("bandage"), "marking still works")
	bpf_favorites.clear()
end

return T
