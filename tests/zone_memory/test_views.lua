local H = require("harness")
local T = {}

local function id_tr(id) return id end

local function rich_run()
	local m = bzm_model
	local run = m.new_run({ id = "v1", name = "Krot", faction = "stalker", level = "l01_escape", day = 1, money = 2500, rank_name = "novice", mode = { ironman = true } })
	for i = 1, 5 do m.kill(run, { cat = "faction", key = "bandit", weapon = "wpn_ak74", weapon_name = "AK-74", dist = 40 + i, level = "l01_escape", headshot = i == 1 }) end
	m.kill(run, { cat = "mutant", key = "blind_dog", weapon = "wpn_pm", weapon_name = "PM", dist = 4, level = "l01_escape" })
	for i = 1, 20 do m.shot(run, "wpn_ak74", "AK-74") end
	for i = 1, 8 do m.bullet_hit(run, "wpn_ak74", i == 1) end
	m.damage_taken(run, { cat = "faction", key = "bandit", amount = 0.5, htype = "fire_wound", part = "torso" })
	m.damage_taken(run, { cat = "mutant", key = "blind_dog", amount = 0.2, htype = "wound", part = "leftleg" })
	m.damage_taken(run, { cat = "hazard", key = "electric", amount = 0.3, htype = "shock", part = "torso" })
	m.damage_dealt(run, { cat = "faction", key = "bandit", amount = 3 })
	m.task(run, "ecolog", true, "Sakharov")
	m.task(run, "ecolog", false, "Sakharov")
	m.trade(run, { faction = "stalker", trader = "Sidorovich", amount = 1500, buy = true })
	m.goodwill(run, "dolg", 100); m.goodwill(run, "dolg", 700)
	m.artefact(run, "af_medusa", "Jellyfish", 1500)
	m.item_used(run, "medkit", "med")
	m.enter_level(run, "l02_garbage")
	m.level_time(run, "l01_escape", 3600)
	m.walked(run, 12345)
	m.emission(run)
	m.health_sample(run, 0.05, { cat = "faction", key = "bandit" })
	run.vanilla = { stats = { killed_monsters = 1, emissions = 1 }, achievements = { "geologist" } }
	table.insert(run.journal, { day = 1, h = 23, m = 50, kind = "day", text = "First entry text." })
	table.insert(run.journal, { day = 2, h = 9, m = 0, kind = "note", text = "My own note." })
	run.now.gear = { { slot = 3, sec = "wpn_ak74", name = "AK-74", cond = 0.61 }, { slot = "belt", sec = "af_medusa", name = "Jellyfish", cond = 1 } }
	return run
end

local function section(sections, id)
	for _, s in ipairs(sections) do if s.id == id then return s end end
end

local function flat(t)
	local out = {}
	local function walk(v)
		if type(v) == "string" then table.insert(out, v)
		elseif type(v) == "table" then for _, x in pairs(v) do walk(x) end end
	end
	walk(t)
	return table.concat(out, "\n")
end

function T.stats_sections_cover_the_nerd_stats()
	local st = bzm_views.stats(rich_run(), id_tr)
	for _, id in ipairs({ "highlights", "factions", "mutants", "weapons", "body", "places", "economy", "records", "vanilla" }) do
		H.ok(section(st.sections, id), "section " .. id)
	end
	local fac = section(st.sections, "factions")
	H.ok(#fac.columns >= 6, "faction columns")
	local bandit_row
	for _, r in ipairs(fac.rows) do if r.key == "bandit" then bandit_row = r end end
	H.ok(bandit_row, "bandit row")
	H.eq(bandit_row.cells[2], "5", "kills column")
	local w = section(st.sections, "weapons")
	local ak
	for _, r in ipairs(w.rows) do if r.key == "wpn_ak74" then ak = r end end
	H.eq(ak.cells[1], "AK-74")
	H.eq(ak.cells[4], "40%", "hit percentage 8/20")
	local hl = flat(section(st.sections, "highlights"))
	H.contains(hl, "ui_bzm_hl_blood")
	H.contains(hl, "ui_bzm_hl_enemy")
	H.contains(hl, "ui_bzm_hl_employer")
end

function T.story_journal_timeline_gear()
	local run = rich_run()
	run.status = "dead"
	run.death = { cat = "mutant", key = "bloodsucker", level = "l01_escape", place = "near the tunnel", hour = 2, minute = 14, weather = "rain", money = 900, weapon = "AK-74", gear = run.now.gear, parts = { head = 0.5, torso = 0.1 }, companions = { "Petro" } }
	run.obituary = "Obituary text."
	run.epitaph = "Epitaph text."
	local story = flat(bzm_views.story(run, id_tr))
	H.contains(story, "Obituary text.")
	H.contains(story, "Epitaph text.")
	H.contains(story, "Petro")
	local j = bzm_views.journal(run, id_tr)
	H.eq(#j, 2)
	H.contains(j[1].text, "First entry text.")
	H.contains(j[2].header, "ui_bzm_note")
	H.eq(j[1].header, "ui_bzm_day_only", "day entries carry no clock time")
	local tl = flat(bzm_views.timeline(run, id_tr))
	H.contains(tl, "ui_bzm_tl_new_level")
	H.contains(tl, "ui_bzm_tl_near_death")
	local gear = flat(bzm_views.gear(run, id_tr))
	H.contains(gear, "AK-74")
	H.contains(gear, "61%")
end

function T.addon_journal_kinds_and_timeline_are_labelled()
	local run = bzm_model.new_run({ id = "v2", name = "Krot", faction = "stalker", level = "l01_escape", day = 1 })
	table.insert(run.journal, { day = 1, h = 6, m = 30, kind = "dream", text = "A dream." })
	table.insert(run.journal, { day = 1, h = 9, m = 0, kind = "found_note", text = "A note." })
	local j = bzm_views.journal(run, id_tr)
	H.contains(j[1].header, "ui_bzm_j_dream")
	H.contains(j[2].header, "ui_bzm_j_found_note")
	bzm_model.timeline(run, { k = "acquaintance_died", name = "Vasya Gnoy", level = "l02_garbage" })
	local tl = bzm_views.timeline(run, function(id)
		if id == "ui_bzm_tl_acquaintance_died" then return "$name died in $level." end
		return id
	end)
	H.contains(tl[#tl].text, "Vasya Gnoy died in")
end

function T.empty_run_views_do_not_fail()
	local run = bzm_model.new_run({ id = "e", name = "Empty" })
	H.ok(bzm_views.story(run, id_tr))
	H.ok(bzm_views.journal(run, id_tr))
	H.ok(bzm_views.timeline(run, id_tr))
	H.ok(bzm_views.stats(run, id_tr))
	H.ok(bzm_views.gear(run, id_tr))
	H.ok(bzm_views.export_sections(run, id_tr))
end

function T.graveyard_aggregates_runs()
	local idx = { runs = {
		{ id = "a", name = "A", status = "dead", days = 10, kills = 5, cause_cat = "mutant", killer_key = "bloodsucker", level = "l01_escape", playtime_s = 3600, max_money = 100 },
		{ id = "b", name = "B", status = "dead", days = 30, kills = 50, cause_cat = "mutant", killer_key = "bloodsucker", level = "l02_garbage", playtime_s = 7200, max_money = 90000 },
		{ id = "c", name = "C", status = "active", days = 3, kills = 1, playtime_s = 600 },
	} }
	local g = bzm_views.graveyard(idx, id_tr)
	local tot = section(g.sections, "totals")
	H.ok(tot, "totals")
	H.contains(flat(tot), "20", "average days of the fallen")
	local causes = section(g.sections, "causes")
	H.eq(causes.rows[1].cells[2], "2", "bloodsucker twice")
	local fame = flat(section(g.sections, "fame"))
	H.contains(fame, "B", "B holds records")
end

function T.list_row_formats_status()
	local row = bzm_views.list_row({ id = "a", name = "Krot", status = "dead", days = 23, faction = "stalker", headline = "Killed by a bloodsucker, Cordon", ironman = true }, id_tr)
	H.eq(row.title, "Krot")
	H.contains(row.sub, "Killed by a bloodsucker, Cordon")
	H.eq(row.status, "dead")
end

function T.export_sections_have_journal_and_stats()
	local secs = bzm_views.export_sections(rich_run(), id_tr)
	local text = flat(secs)
	H.contains(text, "First entry text.")
	H.contains(text, "AK-74")
end

function T.every_ui_label_used_by_views_exists()
	local f = io.open(H.ROOT .. "/scripts/bzm_views.script")
	local src = f:read("*a")
	f:close()
	local missing = {}
	for id in src:gmatch('L%("([%w_]+)"%)') do
		if not H.strings["ui_bzm_" .. id] then missing[#missing + 1] = "ui_bzm_" .. id end
	end
	for id in src:gmatch('"(ui_bzm_[%w_]+)"') do
		if not id:find("_$") and not H.strings[id] then missing[#missing + 1] = id end
	end
	H.eq(#missing, 0, "missing UI strings: " .. table.concat(missing, ", "))
end

function T.timeline_kinds_all_have_strings()
	local missing = {}
	for _, k in ipairs(bzm_views.TIMELINE_KINDS) do
		if not H.strings["ui_bzm_tl_" .. k] then missing[#missing + 1] = k end
	end
	H.eq(#missing, 0, "missing timeline strings: " .. table.concat(missing, ", "))
end

-------------------------------------------------------------------------------
-- The Zone Remembers
-------------------------------------------------------------------------------

local function texts(items)
	local out = {}
	for _, it in ipairs(items) do
		out[#out + 1] = tostring(it.text or "") .. " " .. tostring(it.key or "") .. " " .. tostring(it.value or "")
	end
	return table.concat(out, "\n")
end

function T.old_runs_without_the_new_records_still_render()
	local run = rich_run()
	run.status = "dead"
	run.death = { cat = "mutant", key = "bloodsucker", level = "l01_escape", day = 3 }
	local p = texts(bzm_views.progress(run, id_tr, { live = false }))
	H.contains(p, "ui_bzm_not_recorded")
	H.contains(texts(bzm_views.last_minute(run, id_tr)), "ui_bzm_not_recorded")
	H.contains(flat(bzm_views.story(run, id_tr)), "ui_bzm_lm_title")
	local g = bzm_views.graveyard({ runs = { { id = "x", name = "Old", status = "dead", days = 3 } } }, id_tr)
	local mem
	for _, sec in ipairs(g.sections) do if sec.id == "memorial" then mem = sec end end
	H.ok(mem, "memorial in the graveyard")
	H.eq(mem.rows[1].cells[1], "Old")
	H.eq(mem.rows[1].cells[3], "-", "no story record")
	H.ok(bzm_views.card_text(run, id_tr):find("Krot", 1, true))
end

local function remembered_run()
	local run = rich_run()
	bzm_invictus.update(run, { ironman = true, game_type = 3, eco_type = 3 }, { day = 1, h = 8, m = 0 })
	bzm_invictus.update(run, { ironman = true, game_type = 3, eco_type = 3, died_twice = true }, { day = 41, h = 3, m = 5 })
	bzm_story.update(run, function(i) return i == "degtyarev_transmission" or i == "living_legend_doctor" end, 4)
	for d = 1, 10 do bzm_progress.add_snapshot(run, d, { money = d * 1000, kills = d * 3, rank = d * 50 }) end
	bzm_progress.chapter(run, "start", { level = "l01_escape" }, { { slot = 3, sec = "wpn_ak74", name = "AK-74", cond = 0.9 } }, 1)
	bzm_progress.chapter(run, "rank_up", { rank = "experienced" }, nil, 5)
	run.blackbox = { events = { { k = "hit", cat = "mutant", key = "bloodsucker", amount = 0.3, hp = 0.2, ago = 4.2 },
		{ k = "use", item = "Bandage", ago = 2 }, { k = "hp", v = 0.05, ago = 0.5 } },
		unused = { { name = "Medkit", n = 2 } } }
	return run
end

function T.progress_shows_invictus_story_growth_and_the_road()
	local run = remembered_run()
	local items = bzm_views.progress(run, id_tr, { live = true })
	local t = texts(items)
	H.contains(t, "ui_bzm_iv_broken")
	H.contains(t, "ui_bzm_iv_k_died_twice")
	H.contains(t, "ui_bzm_story_ll")
	H.contains(t, "1 / 20")
	H.contains(t, "1 / 10")
	H.contains(t, "lttz_ll_visit_agro_ug_name", "current step named")
	local bars = 0
	for _, it in ipairs(items) do
		if it.style == "bars" then
			bars = bars + 1
			H.ok(#it.values > 0 and it.first and it.last)
		end
	end
	H.eq(bars, #bzm_views.GROWTH)
	H.contains(t, "ui_bzm_ch_start")
	H.contains(t, "AK-74")
	local live_off = texts(bzm_views.progress(run, id_tr, { live = false }))
	H.not_contains(live_off, "ui_bzm_iv_k_died_twice", "checklist only for the live run")
end

function T.ghost_compares_the_same_day()
	local run = remembered_run()
	run.day = 5
	local old = remembered_run()
	for d = 1, 10 do bzm_progress.add_snapshot(old, d, { money = d * 9, kills = d }) end
	local items = bzm_views.ghost(run, { name = "Ivan", days = 61, headline = "Torn apart" }, old, id_tr)
	local t = texts(items)
	H.contains(t, "ui_bzm_ghost_reached")
	H.contains(t, "ui_bzm_ghost_same_day")
	H.contains(t, "15  /  5", "kills: you 15, Ivan 5 on day 5")
	H.contains(texts(bzm_views.ghost(run, nil, nil, id_tr)), "ui_bzm_ghost_none")
	H.contains(texts(bzm_views.ghost(run, { name = "Ivan", days = 3 }, rich_run(), id_tr)), "ui_bzm_ghost_no_data")
end

function T.last_minute_lists_events_and_the_backpack()
	local run = remembered_run()
	local t = texts(bzm_views.last_minute(run, id_tr))
	H.contains(t, "ui_bzm_lm_hit")
	H.contains(t, "ui_bzm_lm_use")
	H.contains(t, "Medkit x2")
	run.blackbox = { events = {}, unused = {} }
	t = texts(bzm_views.last_minute(run, id_tr))
	H.contains(t, "ui_bzm_lm_quiet")
	H.contains(t, "ui_bzm_lm_backpack_empty")
end

function T.list_row_and_card_show_invictus()
	local row = bzm_views.list_row({ id = "a", name = "Ivan", days = 61, invictus_attempt = true, invictus = "fallen" }, id_tr)
	H.contains(row.sub, "ui_bzm_iv_badge_fallen")
	local plain = bzm_views.list_row({ id = "b", name = "Petro", days = 3 }, id_tr)
	H.not_contains(plain.sub, "iv_badge")
	local card = bzm_views.card_text(remembered_run(), id_tr)
	H.contains(card, "**Krot**")
	H.contains(card, "ui_bzm_iv_title")
	H.contains(card, "ui_bzm_story_oa 1/10")
end

function T.new_timeline_kinds_have_strings()
	H.load_strings()
	for _, k in ipairs({ "story_step", "story_catch_up", "invictus_broken", "invictus_achieved", "grave" }) do
		H.ok(H.strings["ui_bzm_tl_" .. k], k)
	end
end

function T.progress_starts_with_the_run_time_and_splits()
	local run = remembered_run()
	run.playtime_s = 3600 * 5 + 7
	run.day = 10
	run.timer = { sessions = 4, longest = 7200, saves = 31, session_pt0 = 0 }
	run.progress.chapters[1].pt = 0
	run.progress.chapters[2].pt = 3 * 3600 + 12 * 60 + 40
	local items = bzm_views.progress(run, id_tr, { live = false })
	H.eq(items[1].text, "ui_bzm_rt_title", "first section")
	local t = texts(items)
	H.contains(t, "5:00:07")
	H.contains(t, "ui_bzm_rt_sessions 4")
	H.contains(t, "ui_bzm_rt_longest 2:00:00")
	H.contains(t, "ui_bzm_rt_saves 31")
	H.contains(t, "ui_bzm_rt_per_day 0:30:00")
	H.contains(t, "3:12:40")
	H.contains(t, "ui_bzm_ch_rank")
	local card = bzm_views.card_text(run, id_tr)
	H.contains(card, "ui_bzm_k_runtime 5:00:07")
end

function T.run_time_of_an_old_run_without_splits()
	local run = rich_run()
	run.playtime_s = 600
	local t = texts(bzm_views.progress(run, id_tr, { live = false }))
	H.contains(t, "0:10:00")
	H.contains(t, "ui_bzm_rt_no_splits")
	H.not_contains(t, "ui_bzm_rt_sessions")
	run.mid_run_install = true
	H.contains(texts(bzm_views.progress(run, id_tr, { live = false })), "ui_bzm_rt_mid_run")
end

return T
