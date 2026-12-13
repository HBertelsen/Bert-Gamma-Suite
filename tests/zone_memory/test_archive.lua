local H = require("harness")
local T = {}

local dir

function T.setup()
	dir = H.fresh_dir("archive")
	bzm_archive.set_base_path(dir)
	bzm_archive.set_clock(function() return 5000 end)
end

local function make_run(id, name, day, status)
	local run = bzm_model.new_run({ id = id, name = name, faction = "stalker", level = "l01_escape", day = 1, created_real = 100, money = 500, rank_name = "novice" })
	run.day = day
	run.status = status or "active"
	bzm_model.kill(run, { cat = "faction", key = "bandit", weapon = "w", dist = 10 })
	table.insert(run.journal, { day = 1, h = 22, m = 5, kind = "day", text = "Rain over Cordon. I killed a bandit." })
	return run
end

local function exists(path)
	local f = io.open(path, "r")
	if f then f:close() return true end
	return false
end

function T.save_and_load_round_trip()
	local run = make_run("r1", "Krot", 5)
	bzm_archive.save_run(run)
	H.ok(exists(dir .. "zone_memory_run_r1.bzm"), "run file written")
	H.ok(exists(dir .. "zone_memory_index.bzm"), "index written")
	local back = bzm_archive.load_run("r1")
	H.eq(back.who.name, "Krot")
	H.eq(back.factions.bandit.kills, 1)
	H.eq(back.updated_real, 5000)
	H.eq(back.journal[1].text, "Rain over Cordon. I killed a bandit.")
end

function T.index_lists_runs_newest_first_and_upserts()
	local clock = 1000
	bzm_archive.set_clock(function() return clock end)
	bzm_archive.save_run(make_run("old", "Old", 3, "dead"))
	clock = 2000
	bzm_archive.save_run(make_run("new", "New", 9))
	clock = 3000
	local again = make_run("old", "Old", 4, "dead")
	again.ended_real = 1500
	bzm_archive.save_run(again)
	local idx = bzm_archive.load_index()
	H.eq(#idx.runs, 2, "upsert, no duplicates")
	H.eq(idx.runs[1].id, "new", "sorted by ended_real or updated_real desc")
	H.eq(idx.runs[2].days, 4, "summary updated")
	H.eq(idx.runs[2].status, "dead")
	H.eq(idx.runs[2].kills, 1)
	H.eq(idx.runs[1].name, "New")
end

function T.corrupt_run_file_is_skipped()
	bzm_archive.save_run(make_run("good", "Good", 2))
	local f = io.open(dir .. "zone_memory_run_bad.bzm", "w")
	f:write("return { this is not lua")
	f:close()
	H.eq(bzm_archive.load_run("bad"), nil)
	H.ok(H.log_contains("!BZM"), "logged")
	local idx = bzm_archive.load_index()
	H.eq(#idx.runs, 1)
end

function T.corrupt_index_rebuilds_from_run_files()
	bzm_archive.save_run(make_run("a", "A", 2))
	bzm_archive.save_run(make_run("b", "B", 3))
	local f = io.open(dir .. "zone_memory_index.bzm", "w")
	f:write("garbage")
	f:close()
	bzm_archive.set_lister(function()
		return { "zone_memory_run_a.bzm", "zone_memory_run_b.bzm", "unrelated.txt" }
	end)
	local idx = bzm_archive.load_index()
	H.eq(#idx.runs, 2, "rebuilt from files")
end

function T.foreign_table_is_rejected()
	local f = io.open(dir .. "zone_memory_run_x.bzm", "w")
	f:write("return { hello = 'world' }")
	f:close()
	H.eq(bzm_archive.load_run("x"), nil, "no v/id -> rejected")
end

function T.delete_removes_file_and_entry()
	bzm_archive.save_run(make_run("d1", "Del", 2))
	bzm_archive.save_run(make_run("d2", "Keep", 2))
	bzm_archive.delete_run("d1")
	-- the game cannot delete files from Lua: the file is emptied, and reads as missing
	H.eq(bzm_archive.read_file(dir .. "zone_memory_run_d1.bzm"), nil, "file emptied")
	local idx = bzm_archive.load_index()
	H.eq(#idx.runs, 1)
	H.eq(idx.runs[1].id, "d2")
end

function T.epitaph_is_stored()
	bzm_archive.save_run(make_run("e1", "Epi", 2, "dead"))
	H.ok(bzm_archive.set_epitaph("e1", "He went for vodka."))
	H.eq(bzm_archive.load_run("e1").epitaph, "He went for vodka.")
	H.eq(bzm_archive.load_index().runs[1].epitaph, "He went for vodka.")
end

function T.export_contains_journal_and_name()
	local run = make_run("x1", 'Sasha "Krot"', 7, "dead")
	run.obituary = "Sasha died."
	bzm_archive.save_run(run)
	local path = bzm_archive.export_text("x1", H.tr)
	H.ok(path and exists(path), "export written")
	local f = io.open(path, "r")
	local s = f:read("*a")
	f:close()
	H.contains(s, 'Sasha "Krot"')
	H.contains(s, "Rain over Cordon. I killed a bandit.")
	H.contains(s, "Sasha died.")
end

function T.ids_are_sanitized_for_file_names()
	H.eq(bzm_archive.run_file("../evil id"), dir .. "zone_memory_run____evil_id.bzm")
end

function T.missing_index_is_rebuilt_from_run_files()
	bzm_archive.save_run(make_run("m1", "M1", 2))
	bzm_archive.save_run(make_run("m2", "M2", 3))
	os.remove(dir .. "zone_memory_index.bzm")
	bzm_archive.set_lister(function()
		return { "zone_memory_run_m1.bzm", "zone_memory_run_m2.bzm" }
	end)
	H.eq(#bzm_archive.load_index(true).runs, 2)
end

function T.three_hundred_day_run_stays_small_and_list_reads_only_the_index()
	local m = bzm_model
	local run = make_run("long", "Long", 1)
	for d = 1, 300 do
		for k = 1, 30 do
			m.kill(run, { cat = k % 2 == 0 and "faction" or "mutant", key = k % 2 == 0 and "bandit" or "blind_dog", weapon = "wpn_ak74", weapon_name = "AK-74", dist = 30, level = "l01_escape" })
			m.task(run, "stalker", true, "Sidorovich")
		end
		table.insert(run.journal, { day = d, h = 23, m = 0, kind = "day", text = string.rep("Rain over Cordon. ", 30) })
		m.roll_day(run, d + 1)
	end
	H.eq(#run.timeline, m.TIMELINE_MAX, "timeline capped")
	bzm_archive.save_run(run)
	local f = io.open(bzm_archive.run_file("long"), "rb")
	local size = f:seek("end")
	f:close()
	H.ok(size < 900 * 1024, "run file under 900 KB, got " .. size)
	-- the list only needs the index
	local reads = 0
	local real = bzm_archive.read_file
	bzm_archive.read_file = function(p) if p:find("zone_memory_run_", 1, true) then reads = reads + 1 end return real(p) end
	local idx = bzm_archive.load_index(true)
	bzm_archive.read_file = real
	H.eq(#idx.runs, 1)
	H.eq(reads, 0, "no run file read for the list")
end

function T.every_write_keeps_the_previous_version_as_bak()
	local run = make_run("r9", "Krot", 5)
	bzm_archive.save_run(run)
	H.eq(exists(dir .. "zone_memory_run_r9.bzm.bak"), false, "nothing to back up yet")
	run.day = 6
	bzm_archive.save_run(run)
	H.ok(exists(dir .. "zone_memory_run_r9.bzm.bak"), "previous version kept")
	H.ok(exists(dir .. "zone_memory_index.bzm.bak"), "index backup")
end

function T.a_damaged_run_file_falls_back_to_its_backup()
	local run = make_run("r8", "Krot", 5)
	bzm_archive.save_run(run)
	run.day = 7
	bzm_archive.save_run(run)
	local f = io.open(dir .. "zone_memory_run_r8.bzm", "wb")
	f:write("garbage{{{")
	f:close()
	local back = bzm_archive.load_run("r8")
	H.ok(back, "loaded from .bak")
	H.eq(back.day, 5, "the previous version")
end

function T.a_damaged_index_falls_back_to_its_backup()
	bzm_archive.save_run(make_run("r1", "Krot", 5))
	bzm_archive.save_run(make_run("r2", "Petro", 3))
	local f = io.open(dir .. "zone_memory_index.bzm", "wb")
	f:write("garbage{{{")
	f:close()
	-- the game cannot list files here: the backup (one save behind) beats an empty list
	bzm_archive.set_lister(function() return {} end)
	local idx = bzm_archive.load_index(true)
	H.eq(#idx.runs, 1)
	H.eq(idx.runs[1].id, "r1")
	-- when the run files can be listed they win: nothing is lost
	bzm_archive.set_lister(function() return { "zone_memory_run_r1.bzm", "zone_memory_run_r2.bzm" } end)
	f = io.open(dir .. "zone_memory_index.bzm", "wb")
	f:write("garbage{{{")
	f:close()
	idx = bzm_archive.load_index(true)
	H.eq(#idx.runs, 2)
end

function T.delete_removes_the_backup_too()
	local run = make_run("r7", "Krot", 5)
	bzm_archive.save_run(run)
	bzm_archive.save_run(run)
	bzm_archive.delete_run("r7")
	H.eq(bzm_archive.read_file(dir .. "zone_memory_run_r7.bzm.bak"), nil, "backup emptied")
end

-- In the game os.rename and os.remove do not exist (tests/lib/engine_lua.lua): writing must
-- still keep the previous version, leave no .tmp behind, and a "removed" file must stay gone.
function T.writing_leaves_no_tmp_file()
	local run = make_run("w1", "Krot", 5)
	bzm_archive.save_run(run)
	bzm_archive.save_run(run)
	H.eq(exists(dir .. "zone_memory_run_w1.bzm.tmp"), false, "run .tmp")
	H.eq(exists(dir .. "zone_memory_index.bzm.tmp"), false, "index .tmp")
end

function T.the_level_change_token_is_taken_once()
	bzm_archive.put_token("tok42")
	H.eq(bzm_archive.take_token(), "tok42")
	H.eq(bzm_archive.take_token(), nil, "gone after it was taken")
end

function T.a_deleted_run_stays_deleted_when_the_index_is_rebuilt()
	bzm_archive.save_run(make_run("d1", "Krot", 5))
	bzm_archive.save_run(make_run("d1", "Krot", 6))
	bzm_archive.save_run(make_run("d2", "Petro", 3))
	bzm_archive.delete_run("d1")
	H.eq(bzm_archive.load_run("d1"), nil, "the run cannot be loaded")
	bzm_archive.set_lister(function() return { "zone_memory_run_d1.bzm", "zone_memory_run_d2.bzm" } end)
	local f = io.open(dir .. "zone_memory_index.bzm", "wb")
	f:write("garbage{{{")
	f:close()
	local idx = bzm_archive.load_index(true)
	H.eq(#idx.runs, 1, "only the run that was kept")
	H.eq(idx.runs[1].id, "d2")
end

function T.card_export_is_short_markdown()
	local run = make_run("c1", "Krot", 9)
	bzm_archive.save_run(run)
	local path = bzm_archive.export_card("c1")
	H.ok(path and path:find("_card.txt", 1, true), "card path")
	local f = io.open(path, "rb")
	local s = f:read("*a")
	f:close()
	H.contains(s, "**Krot**")
	H.ok(#s < 2000, "short")
	H.eq(exists(path .. ".bak"), false, "no backup for exports")
	H.eq(bzm_archive.export_card("nope"), nil)
end

function T.old_index_entries_are_upgraded_from_the_run_files()
	-- an index written by 0.1 has no story, Invictus or death position
	local run = make_run("o1", "Old", 30, "dead")
	run.death = { level = "l01_escape", pos = { x = 1, y = 2, z = 3 }, day = 30 }
	bzm_archive.save_run(run)
	local f = io.open(dir .. "zone_memory_index.bzm", "wb")
	f:write(bzm_util.serialize({ v = 1, runs = { { id = "o1", name = "Old", status = "dead", days = 30 } } }))
	f:close()
	bzm_archive.set_lister(function() return { "zone_memory_run_o1.bzm" } end)
	local idx = bzm_archive.load_index(true)
	H.eq(idx.runs[1].pos.x, 1, "death position for graves")
	H.eq(idx.runs[1].story_done, nil, "no story record: not 0")
end

function T.deleting_a_run_does_not_leave_it_in_the_index_backup()
	bzm_archive.save_run(make_run("d1", "A", 2))
	bzm_archive.save_run(make_run("d2", "B", 3))
	bzm_archive.delete_run("d1")
	H.eq(bzm_archive.read_file(dir .. "zone_memory_index.bzm.bak"), nil, "index backup emptied")
end

return T
