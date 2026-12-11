local H = require("harness")
local T = {}

local dir

function T.setup()
	dir = H.TMP .. "/archive_" .. tostring(math.random(1, 1e9)) .. "/"
	os.execute("mkdir -p '" .. dir .. "'")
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
	H.ok(not exists(dir .. "zone_memory_run_d1.bzm"), "file gone")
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

return T
