-- Generates real sample text for the mod pages by running all four addons together
-- through a scripted run in the test mock engine. Output: JSON on stdout.
-- Usage: luajit tools/modpages/sample_text.lua > tools/modpages/sample_text.json
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../../tests/lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("zone_memory", "last_words", "acquaintances", "dreams")
local M = require("mock_engine")
local U = require("ui_mock")

-- a few vanilla strings the addons lean on
local VANILLA = {
	l01_escape = "Cordon", l02_garbage = "Garbage", l03_agroprom = "Agroprom",
	l04_darkvalley = "Dark Valley", st_stash_of = "Stash of", st_item_read = "Read",
	st_rank_novice = "Novice", st_rank_trainee = "Trainee", st_rank_experienced = "Experienced",
	st_rank_professional = "Professional", st_rank_veteran = "Veteran", st_rank_expert = "Expert",
	st_rank_master = "Master", st_rank_legend = "Legend", st_tip = "Tip",
}

-- the game's own task titles for the Lost to the Zone storylines (G.A.M.M.A. text files)
local function load_game_titles()
	local dirs = {
		"/home/user/grokitach/stalker_gamma",
		"/home/user/tosox/stalker-anomaly-gamedata/gamedata/configs/text/eng",
	}
	for _, d in ipairs(dirs) do
		local p = io.popen("grep -rl --include=*.xml 'id=\"lttz_' '" .. d .. "' 2>/dev/null | grep -i '/eng/'")
		if p then
			for file in p:lines() do
				local f = io.open(file, "rb")
				if f then
					local src = f:read("*a")
					f:close()
					for id, text in src:gmatch('<string%s+id="(lttz_[%w_]+)"%s*>%s*<text>(.-)</text>') do
						if not VANILLA[id] and not text:find("[\128-\255]") then VANILLA[id] = text end
					end
				end
			end
			p:close()
		end
	end
end
load_game_titles()

local function tr(id)
	return H.strings[id] or VANILLA[id] or id
end

local function json(v, ind)
	ind = ind or ""
	local t = type(v)
	if t == "table" then
		local n = #v
		local parts = {}
		local nind = ind .. "  "
		if n > 0 or next(v) == nil then
			for i = 1, n do parts[#parts + 1] = nind .. json(v[i], nind) end
			return "[\n" .. table.concat(parts, ",\n") .. "\n" .. ind .. "]"
		end
		local keys = {}
		for k in pairs(v) do keys[#keys + 1] = tostring(k) end
		table.sort(keys)
		for _, k in ipairs(keys) do
			parts[#parts + 1] = nind .. string.format("%q", k) .. ": " .. json(v[k] == nil and v[tonumber(k)] or v[k], nind)
		end
		return "{\n" .. table.concat(parts, ",\n") .. "\n" .. ind .. "}"
	elseif t == "string" then
		return '"' .. v:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub("\n", "\\n") .. '"'
	elseif t == "number" or t == "boolean" then
		return tostring(v)
	end
	return "null"
end

local function boot(seed)
	H.unload_all()
	M.install({ ironman = { uuid = "u1", death_count = 0, death_limit = 1 } })
	M.install_world({})
	U.install_ui()
	H.install_base()
	_G.game.translate_string = tr
	bzm_archive.set_base_path(H.fresh_dir("pages"))
	_G.game_difficulties = { get_game_factor = function() return 3 end, get_eco_factor = function() return 3 end }
	-- a former character, so the ghost and the memorial have someone to remember
	local old = bzm_model.new_run({ id = "former1", name = "Ivan Krotov", faction = "dolg", level = "l01_escape", day = 1, created_real = 10, money = 900, rank_name = "veteran" })
	old.status = "dead"
	old.day = 61
	old.death = { level = "l03_agroprom", pos = { x = 999, y = 0, z = 999 }, day = 61, cat = "mutant", key = "chimera" }
	old.story = { ll = { 2, 4, 9, 15, 20, 31, 40 }, ms = { 12, 22, 30 } }
	old.invictus = { attempt = true, status = "fallen" }
	for d = 1, 61 do
		bzm_progress.add_snapshot(old, d, { rank = d * 40, money = d * 900, worth = d * 1500, kills = d * 4, story = math.floor(d / 6), meters = d * 3000 })
	end
	bzm_archive.save_run(old, tr)
	local values = { ["last_words/chance"] = 100, ["last_words/stash_chance"] = 100, ["dreams/chance"] = 100,
		["dreams/fallen_chance"] = 0, ["acquaintances/greet_chance"] = 100 }
	_G.ui_mcm = { get = function(k) return values[k] end }
	math.randomseed(seed or 7)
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

local function to_day(d)
	M.set_clock(2012, 5, 11 + d, 0, 10)
	M.advance(0, 3000, 3)
end

local function kill(victim, killer)
	victim._dead = true
	if victim._kind == "monster" then
		M.fire("monster_on_death_callback", victim, killer)
	else
		M.fire("npc_on_death_callback", victim, killer)
	end
end

local function hurt(by, amount)
	M.fire("actor_on_before_hit", { type = 5, power = amount, draftsman = by }, 3, { ret_value = true })
	M.fire("actor_on_hit_callback", M.actor, amount, M.vec(), by, 3)
end

local out = { zm = {}, lw = {}, bac = {}, bdr = {} }

-------------------------------------------------------------------------------
-- a short ironman life: three days, a friend lost, a bad night, a death
-------------------------------------------------------------------------------
local run = boot(11)
local actor = M.actor
for i = 1, 30 do
	actor._pos = M.vec(actor._pos.x + 10, 0, 0)
	M.advance(10, 1000)
end
local sid = M.stalker("Sidorovich", "trader", M.vec(2, 0, 0))
M.fire("npc_on_use", sid, actor)
M.fire("actor_on_item_buy", M.spawn("bread", { sec = "bread" }), 300, sid)
M.fire("actor_on_item_sell", M.spawn("af_fireball", { sec = "af_fireball" }), 4000, sid)
local petro = M.stalker("Petro Shmel", "stalker", M.vec(40, 0, 0))
M.fire("npc_on_use", petro, actor)
local bandit = M.stalker("Vovan Kozyr", "bandit", M.vec(60, 0, 0))
M.fire("actor_on_weapon_fired", actor, actor._active, 29, 0, 0, 0)
M.fire("npc_on_hit_callback", bandit, 0.9, M.vec(), actor, 15)
kill(bandit, actor)
local dog = M.monster("dog_weak")
hurt(dog, 0.3)
kill(dog, actor)
M.fire("actor_on_item_take", M.spawn("af_medusa", { sec = "af_medusa" }))
M.fire("actor_on_item_use", M.spawn("bread", { sec = "bread" }), "bread")

to_day(2)
M.info.living_legend_doctor = true
M.info.lttz_ll_visit_agro_ug_task_done = true
M.actor._money = 7400
M.advance(1, 6000, 2)
_G.dynamic_news_helper.GetPointDescription = function() return "in Cordon, by the railway embankment," end
M.rain = 0.9
local bs = M.monster("bloodsucker_strong")
hurt(bs, 0.6)
actor.health = 0.12
M.advance(1, 2500)
actor.health = 0.8
kill(bs, actor)
for i = 1, 3 do kill(M.monster("dog_weak"), actor) end
-- Petro is found dead later that day
kill(petro, M.monster("bloodsucker_strong"))
M.surge = true
M.advance(60, 2500)
M.surge = false

-- read Petro's note
for _, it in ipairs(M.created) do
	if it._sec == "blw_note" then
		local n = blw_lastwords.get_note(it._id)
		if n then
			out.lw.friend_note = { head = n.head, body = n.body, sign = n.sign, name = n.name }
			blw_lastwords.read_note(it)
		end
	end
end

-- sleep and dream
bdr_weaver.NIGHTMARE_CHANCE = 100
M.info.sleep_active = true
M.fire("actor_on_sleep", 7)
M.advance(7 * 3600, 500)
M.info.sleep_active = nil
M.advance(3, 3000, 3)
local d = bdr_dreams.get_data().last
out.bdr.nightmare = d

to_day(3)
M.info.living_legend_barkeep = true
M.info.mortal_sin_red_forest = true
M.actor._rank = 900
M.actor._money = 11800
M.advance(2, 12000, 2)
-- meet Sidorovich again a day later
sid._pos = M.vec(3, 0, 0)
actor._pos = M.vec(0, 0, 0)
M.advance(5, 3000, 2)
for _, n in ipairs(M.news) do
	if n[1] == "Sidorovich" then out.bac.sid_greeting = n[2] end
end
M.level_name = "l02_garbage"
bzm_model.enter_level(bzm_tracker.get_run(), "l02_garbage", 3)
_G.dynamic_news_helper.GetPointDescription = function() return "in Garbage, near the train depot," end
to_day(4)
M.info.living_legend_breakthrough = true
M.advance(2, 12000, 2)
-- the live Progress tab, just before the end
local live = bzm_tracker.get_run()
local function plain(items)
	local out = {}
	for _, it in ipairs(items) do
		out[#out + 1] = { style = it.style, text = it.text, key = it.key, value = it.value, values = it.values, first = it.first, last = it.last }
	end
	return out
end
out.zm.progress_live = plain(bzm_views.progress(live, tr, { live = true }))
local g = bzm_remember.get_ghost()
out.zm.ghost = plain(bzm_views.ghost(live, g, g and bzm_archive.load_run(g.id), tr))
-- the last two minutes: a pack of dogs, a bandage, a bloodsucker
M.advance(1, 200000, 4)
local dogs = { M.monster("dog_weak"), M.monster("dog_weak") }
M.fire("actor_on_hit_callback", M.actor, 0.12, M.vec(), dogs[1], 3)
M.advance(1, 4000)
M.fire("monster_on_death_callback", dogs[1], M.actor)
M.fire("actor_on_hit_callback", M.actor, 0.09, M.vec(), dogs[2], 3)
M.fire("actor_on_item_use", M.spawn("bandage", { sec = "bandage" }), "bandage")
M.advance(1, 9000)
M.actor._inv = { M.spawn("medkit", { sec = "medkit" }), M.spawn("medkit", { sec = "medkit" }), M.spawn("bread", { sec = "bread" }) }

-- death
local bs2 = M.monster("bloodsucker_strong")
hurt(bs2, 0.9)
actor.health = 0
M.fire("actor_on_before_death", bs2:id(), { ret_value = true })
M.fire("actor_on_death")
local saved = bzm_archive.load_run(run.id)
out.zm.last_minute = plain(bzm_views.last_minute(saved, tr))
out.zm.memorial = {}
for _, r in ipairs(bzm_views.memorial(bzm_archive.load_index(true), tr)[1].rows) do out.zm.memorial[#out.zm.memorial + 1] = r.cells end
out.zm.journal = {}
for _, e in ipairs(bzm_views.journal(saved, tr)) do
	out.zm.journal[#out.zm.journal + 1] = { header = e.header, text = e.text, kind = e.kind }
end
out.zm.obituary = saved.obituary
out.zm.headline = bzm_obituary.headline(saved, tr)
out.zm.name = saved.who.name
out.zm.days = saved.day
out.zm.timeline = {}
for _, l in ipairs(bzm_views.timeline(saved, tr)) do out.zm.timeline[#out.zm.timeline + 1] = l.text end
local row
for _, sum in ipairs(bzm_archive.load_index(true).runs) do
	if sum.id == run.id then row = bzm_views.list_row(sum, tr) end
end
out.zm.list_row = { title = row.title, sub = row.sub }

-- contacts as they stood
local reg = bac_tracker.get_registry()
out.bac.contacts = {}
for _, r in ipairs(bac_registry.contacts_view(reg, tr)) do
	out.bac.contacts[#out.bac.contacts + 1] = { name = r.name, faction = r.faction, rank = r.rank,
		rel = r.rel_text, dead = r.dead, details = r.details, death_text = r.death_text }
end

-------------------------------------------------------------------------------
-- more samples straight from the composers
-------------------------------------------------------------------------------
local greet = {}
local base_reg = bac_registry.new_registry()
local function person(id, name, fac, extra)
	local e = bac_registry.meet(base_reg, { id = id, name = name, faction = fac, level = "l01_escape" }, "talk", 1)
	for k, v in pairs(extra or {}) do e[k] = v end
	return e
end
local function g(e, ctx, seed)
	ctx.day = ctx.day or 20
	ctx.level = ctx.level or "l02_garbage"
	ctx.you = "Sasha"
	local base = bac_registry.greeting_base(e, ctx, bdr_util.rng(seed))
	return { name = e.name, faction = tr("bac_n_facname_" .. e.faction), text = bac_registry.pick_greeting(e, ctx, tr, seed), base = base }
end
greet[#greet + 1] = g(person(1, "Grisha Bolotny", "stalker", { helped = 1, last_day = 15 }), {}, 3)
greet[#greet + 1] = g(person(2, "Major Kuznetsov", "army", { last_day = 4 }), {}, 8)
greet[#greet + 1] = g(person(3, "Lyokha Shram", "bandit", { last_day = 18 }), { hostile = true }, 5)
greet[#greet + 1] = g(person(4, "Tolik Ryzhy", "freedom", { companion = true, last_day = 17 }), { night = true }, 2)
out.bac.greetings = greet
local dead = person(5, "Vasya Gnoy", "dolg", { times = 4 })
out.bac.death_notice = bac_registry.death_text(dead, { cause = { cat = "mutant", key = "chimera" }, level = "l03_agroprom" }, tr, 9)

local function note(seed, info)
	local f = blw_story.facts(info, tr)
	return blw_story.compose(f, tr, seed)
end
local n = note(21, { name = "Oleg Kostyl", faction = "dolg", rank = "veteran", mates = { "Sanya Bes" },
	lost = { "Ivan Shpak" }, from = "the Car Park", target = "the Army Warehouses",
	place = "near the old tunnel", level = "l02_garbage", cause = { cat = "mutant", key = "bloodsucker" },
	hour = 2, minute = 14, stash = true })
out.lw.stranger_note = { head = n.head, body = n.body, sign = n.sign, name = "Oleg Kostyl" }

local function dream(seed, s)
	local base = { kills_mutant = {}, kills_human = {}, places = {}, mutant_total = 0, human_total = 0 }
	for k, v in pairs(s) do base[k] = v end
	return bdr_weaver.compose(base, tr, seed)
end
bdr_weaver.NIGHTMARE_CHANCE = 85
out.bdr.peace = dream(4, { quiet = true, places = { "l01_escape" }, rain = true })
out.bdr.strange = dream(7, { fallen = { name = "Ivan Krotov", level = "l01_escape" }, artefact = "Jellyfish", places = { "l04_darkvalley" } })
out.bdr.memory = dream(12, { kills_mutant = { { key = "snork", n = 3 } }, places = { "l03_agroprom" }, money = 12400 })

-------------------------------------------------------------------------------
-- the run timer: one Invictus life over three evenings, played in 5-second frames
-------------------------------------------------------------------------------
do
	local trun = boot(21)
	local base = bzm_archive.base_path()
	local day, rank, level = 1, 0, "l01_escape"
	local function play(minutes)
		for _ = 1, minutes * 12 do M.advance(1, 5000, 1) end
	end
	local function next_day()
		day = day + 1
		M.set_clock(2012, 5, 11 + day, 7, 30)
		M.advance(0, 3000, 3)
	end
	local function save(transition)
		M.level_changing = transition and true or false
		local m = {}
		M.fire("save_state", m)
		if transition then M.fire("on_level_changing") end
		return { bzm_run = bzm_util.deep_copy(m.bzm_run) }
	end
	-- load a save: the scripts start again, as in the game
	local function load(m)
		H.unload_all()
		M.install({ ironman = { uuid = "u1", death_count = 0, death_limit = 1 }, level = level })
		M.install_world({})
		U.install_ui()
		H.install_base()
		_G.game.translate_string = tr
		_G.game_difficulties = { get_game_factor = function() return 3 end, get_eco_factor = function() return 3 end }
		_G.ui_mcm = { get = function() return nil end }
		bzm_archive.set_base_path(base)
		M.set_clock(2012, 5, 11 + day, 19, 0)
		M.actor._rank = rank
		for k, v in pairs(STORY_SO_FAR) do M.info[k] = v end
		bzm_tracker.on_game_start()
		bzm_remember.on_game_start()
		M.fire("load_state", m)
		M.fire("actor_on_first_update")
		return bzm_tracker.get_run()
	end
	STORY_SO_FAR = {}
	local function story(info)
		STORY_SO_FAR[info] = true
		M.info[info] = true
	end
	-- evening one
	play(50)
	next_day()
	story("living_legend_doctor")
	play(40)
	rank = 600
	M.actor._rank = rank
	play(25)
	local s1 = save()
	-- evening two: load, cross to Garbage (same session), a long stretch
	trun = load(s1)
	play(35)
	level = "l02_garbage"
	trun = load(save(true))
	play(55)
	next_day()
	story("living_legend_barkeep")
	play(45)
	local s2 = save()
	-- evening three
	trun = load(s2)
	play(70)
	next_day()
	story("living_legend_breakthrough")
	play(30)
	save()
	local items = bzm_views.progress(trun, tr, { live = false })
	out.zm.run_time = {}
	for i, it in ipairs(items) do
		if i > 1 and it.style == "h2" then break end
		out.zm.run_time[#out.zm.run_time + 1] = { style = it.style, text = it.text, key = it.key, value = it.value }
	end
	out.zm.hud_clock = bzm_timer.clock(trun.playtime_s, true)
	out.zm.hud_lines = bzm_timer.hud_lines(trun, function(id) return id == "day" or id == "session" or id == "story" end, tr)
end

local bad = {}
for _, l in ipairs(H.log) do
	if l:find("!B") then bad[#bad + 1] = l end
end
out.errors = bad
print(json(out))
