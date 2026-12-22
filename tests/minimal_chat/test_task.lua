-- Minimal Chat: a task whose objectives are all done, at the bottom of the chat (bmc_task, ui_bmc_rep)
local H = require("harness")
local E = require("bmc_engine")
local G = require("gamma_hud")
local T = {}

local GREY, GREEN = "255,190,190,185", "255,128,176,108"
local TOOLS = { title = "Find the lost tools", goal = 1, giver = "Wolf" }

local function hud() return ui_bmc_rep.HUD end
local function right(w) return w.pos.x + w.w end
local function bottom(w) return w.pos.y + w.h end
local function near(a, b, msg) H.ok(math.abs(a - b) < 0.01, (msg or "") .. " " .. a .. " / " .. b) end

-- what the player sees, from the top: "Find the lost tools v Return to Wolf"
local function rows()
	local out = {}
	for _, r in ipairs(hud() and hud().rows or {}) do
		if E.visible(r.name) then out[#out + 1] = r end
	end
	table.sort(out, function(a, b) return a.name.pos.y < b.name.pos.y end)
	return out
end
local function said()
	local out = {}
	for i, r in ipairs(rows()) do
		out[i] = r.name.text .. (E.visible(r.tick) and " v" or "") .. (E.visible(r.delta) and " " .. r.delta.text or "")
			.. (E.visible(r.goal) and " " .. r.goal.text or "")
	end
	return table.concat(out, ", ")
end
local function news() return table.concat(G.news, ", ") end

local function boot(o)
	o = o or {}
	o.tasks = o.tasks or { tools = TOOLS }
	G.boot(o)
	G.play(300)
end
local function done(id)
	G.stage(id or "tools", G.goals[id or "tools"])
	G.play(1600)
end

function T.nothing_before_it_is_done()
	boot()
	G.play(5000)
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0)
	H.eq(#G.sounds, 0)
	H.eq(#H.log, 0)
end

function T.all_objectives_done()
	boot()
	done()
	H.eq(said(), "Find the lost tools v Return to Wolf")
	local r = rows()[1]
	H.eq(r.name.pos.x, 15, "at the chat's edge")
	near(r.fill.w, 270, "a full bar")
	near(right(r.goal), 15 + 270)
	H.eq(r.fill.color, GREEN)
	H.eq(E.visible(r.temp), false)
	H.ok(r.tick.pos.x > right(r.name) and right(r.tick) < r.goal.pos.x)
	H.ok(r.tick.pos.y >= r.name.pos.y - 1 and bottom(r.tick) <= r.back.pos.y, "on the line of the title")
	near(r.tick.w * 1920 / 1024, r.tick.h * 1080 / 768, "square on the screen")
	H.eq(r.tick.color, GREEN)
	H.eq(#H.log, 0)
end

function T.the_chat_makes_room()
	boot()
	local msg = E.receive("Wolf", "Hi")
	done()
	local r = rows()[1]
	H.ok(G.on_screen_y(msg.bottom) < r.name.pos.y)
	H.ok(bottom(r.back) < ui_bmc_health.HUD.health.back.pos.y)
	G.play(4500)
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0)
end

function T.goes_softly()
	boot()
	done()
	local n, last = 0, E.messages.pos.y
	for _ = 1, 300 do
		G.play(16)
		local y = E.messages.pos.y
		H.ok(y >= last, "only down")
		if y > last then n = n + 1 end
		last = y
	end
	H.eq(last, 0)
	H.ok(n > 5, "in small steps: " .. n)
end

function T.the_bar_fills_and_then_it_is_ticked()
	boot()
	G.stage("tools", 1)
	local width, tick, was_green = 0, 0, false
	local steps = { 0, 0 }
	for _ = 1, 110 do
		G.play(16)
		local r = hud().rows[1]
		if r then
			local w = E.visible(r.fill) and r.fill.w or 0
			H.ok(w >= width, "only fuller")
			if w > width then steps[1] = steps[1] + 1 end
			width = w
			local green = E.visible(r.fill) and r.fill.color:find("128,176,108") ~= nil
			H.eq(green, w == 270, "green when it is full")
			if green and not was_green then
				H.ok(E.visible(r.temp) and right(r.temp) - r.temp.pos.x > 269, "with a glint")
			end
			was_green = green
			if E.visible(r.tick) then
				H.ok(green and r.tick.w >= tick)
				if r.tick.w > tick then steps[2] = steps[2] + 1 end
				tick = r.tick.w
				near(r.tick.rect.x2 / 64, r.tick.w / hud().tick_w, "drawn from the left, not squeezed")
				H.eq(r.tick.rect.y2, 64)
			end
		end
	end
	H.ok(steps[1] > 15 and steps[2] > 5, "in small steps: " .. steps[1] .. ", " .. steps[2])
	near(tick, hud().tick_w)
end

function T.with_a_sound()
	boot()
	done()
	H.eq(#G.sounds, 1)
	H.eq(G.sounds[1], "bmc\\task_done")
	G.play(6000)
	H.eq(#G.sounds, 1)
	boot({ mcm = { task_sound = false } })
	done()
	H.eq(said(), "Find the lost tools v Return to Wolf")
	H.eq(#G.sounds, 0)
end

function T.two_at_once_are_one_sound()
	boot({ tasks = { a = { title = "One", goal = 1 }, b = { title = "Two", goal = 1 } } })
	G.stage("a", 1)
	done("b")
	H.eq(#rows(), 2)
	H.eq(#G.sounds, 1)
end

-- a fetched item that is dropped and picked up again
function T.once_for_each_task()
	boot()
	done()
	G.play(5000)
	G.stage("tools", 0)
	G.play(500)
	done()
	H.eq(said(), "")
	H.eq(#G.sounds, 1)
	G.complete("tools")
	G.give("tools", TOOLS)
	G.play(300)
	done()
	H.eq(said(), "Find the lost tools v Return to Wolf", "given anew")
end

function T.not_after_a_part_of_it()
	boot({ tasks = { scan = { title = "Scan the anomalies", goal = 3, giver = "Sakharov" } } })
	for stage = 1, 2 do
		G.stage("scan", stage)
		G.play(1600)
		H.eq(said(), "")
	end
	done("scan")
	H.eq(said(), "Scan the anomalies v Return to Sakharov")
end

function T.done_when_the_save_was_made_is_old()
	boot({ tasks = { tools = { title = "Tools", goal = 1, stage = 1, giver = "Wolf" } } })
	G.play(2000)
	H.eq(said(), "")
	G.complete("tools")
	G.play(2000)
	H.eq(said(), "")
	H.eq(news(), "complete tools")
end

function T.accepted_with_everything_in_the_bag()
	boot({ tasks = {} })
	G.dialog = true
	G.play(200)
	G.give("tools", TOOLS)
	G.stage("tools", 1)
	G.play(500)
	G.dialog = false
	G.play(2000)
	H.eq(said(), "", "nothing was done")
end

function T.handed_in()
	boot()
	done()
	G.play(5000)
	G.dialog = true
	G.play(200)
	G.complete("tools")
	G.dialog = false
	G.play(2000)
	H.eq(said(), "")
	H.eq(news(), "complete tools", "the game tells it")
end

function T.reached_and_handed_in_in_the_same_talk()
	boot()
	G.dialog = true
	G.play(200)
	G.stage("tools", 1)
	G.play(200)
	G.complete("tools")
	G.dialog = false
	G.play(2000)
	H.eq(said(), "")
	H.eq(news(), "complete tools")
end

function T.given_and_completed_in_the_same_talk()
	boot({ tasks = {} })
	G.dialog = true
	G.play(200)
	G.give("meet", { title = "Meet Wolf" })
	G.complete("meet")
	G.dialog = false
	G.play(2000)
	H.eq(said(), "")
	H.eq(news(), "complete meet")
	H.eq(#H.log, 0)
end

-- a quest script may tell it before the game does; and a task may be taken back a stage first
function T.told_once()
	boot({ tasks = { tools = TOOLS, doctor = { title = "Find the doctor" } } })
	news_manager.send_task(db.actor, "complete", { get_id = function() return "doctor" end })
	G.complete("doctor")
	done()
	H.eq(#rows(), 2)
	G.play(5000)
	G.stage("tools", 0)
	G.complete("tools")
	G.play(1600)
	H.eq(said(), "")
end

-- a task without a stage to hand it in: the game completes it when it is done
function T.a_task_that_completes_itself()
	boot({ tasks = { doctor = { title = "Find the doctor", giver = "Wolf" } } })
	G.stage("doctor", 1)
	G.play(2000)
	H.eq(said(), "")
	G.complete("doctor")
	G.play(1600)
	H.eq(said(), "Find the doctor v", "nobody to return to")
	H.eq(#G.sounds, 1)
	H.eq(news(), "", "the row is the message")
end

function T.one_that_completes_itself_in_a_talk()
	boot({ tasks = { doctor = { title = "Find the doctor" } } })
	G.dialog = true
	G.play(200)
	G.complete("doctor")
	G.play(2000)
	H.eq(said(), "")
	H.eq(#G.sounds, 0)
	H.eq(news(), "complete doctor", "the talk window shows the game's")
	G.dialog = false
	G.play(1600)
	H.eq(said(), "Find the doctor v")
	H.eq(#G.sounds, 1)
end

function T.failed_is_not_done()
	boot()
	G.fail("tools")
	G.play(2000)
	H.eq(said(), "")
	H.eq(news(), "fail tools")
end

-- the game tells the same half a second later, with a beep on top of the sound
function T.in_place_of_the_games_message()
	boot({ tasks = { tools = TOOLS, other = { title = "Other", goal = 1 } } })
	G.updated("tools")
	H.eq(news(), "updated tools", "before it is done it is news")
	done()
	G.updated("tools")
	G.fail("other")
	H.eq(news(), "updated tools, fail other")
	G.play(5000)
	G.updated("tools")
	H.eq(news(), "updated tools, fail other, updated tools", "a later change too")
end

function T.waits_until_the_dialog_is_closed()
	boot()
	G.dialog = true
	G.play(200)
	done()
	G.updated("tools")
	G.play(5000)
	H.eq(said(), "")
	H.eq(#G.sounds, 0)
	H.eq(news(), "updated tools", "the game's own message stays")
	G.dialog = false
	G.play(1600)
	H.eq(said(), "Find the lost tools v Return to Wolf")
	H.eq(#G.sounds, 1)
end

function T.nobody_to_return_to()
	for _, giver_id in ipairs({ 0, 40, 65535, "nil" }) do
		boot({ tasks = { tools = { title = "Tools", goal = 1, giver_id = giver_id } } })
		G.people[40] = setmetatable({}, { __index = function(_, k) error("box", 0) end }) -- a box
		done()
		H.eq(said(), "Tools v")
		H.eq(#H.log, 0)
	end
end

function T.the_title_is_plain_text()
	boot({ tasks = { tools = { title = "%c[255,10,20,30]Bring %c[default]back\\nthe tools:", goal = 1 } } })
	done()
	H.eq(said(), "Bring back the tools v")
end

function T.a_long_title_and_a_long_name()
	local title = "Find the documents in the lab" -- 29 * 7 = 203 of 270
	boot({ tasks = { tools = { title = title, goal = 1, giver = "Wolf" } } })
	done()
	H.eq(said(), title .. " v Wolf", "the name alone, when the rest has no room")
	boot({ tasks = { tools = { title = title, goal = 1, giver = "Colonel Petrenko" } } })
	done()
	H.eq(said(), title .. " v")
	boot({ tasks = { tools = { title = title .. " under the old factory", goal = 1, giver = "Wolf" } } })
	done()
	local r = rows()[1]
	H.ok(r.name.text:find("^Find the documents in the lab.*%.%.$"), r.name.text)
	H.ok(r.tick.pos.x > right(r.name) and right(r.tick) <= 15 + 270.01, "the tick has room")
	H.eq(E.visible(r.goal), false)
	G.options({ width = 450 })
	G.play(200)
	H.eq(said(), title .. " under the old factory v Wolf", "wider: there is room again")
end

function T.together_with_reputation()
	boot({ rep = 600 })
	G.stage("tools", 1)
	G.rep = 625
	G.play(1600)
	H.eq(said(), "Find the lost tools v Return to Wolf, Reputation +25 Great")
	local r = rows()
	H.ok(bottom(r[1].back) < r[2].name.pos.y)
	H.eq(r[2].fill.color, GREY)
	G.play(5000)
	H.eq(said(), "")
	-- the same rows, the other way around
	for n = 1, 4 do G.give("t" .. n, { title = "T" .. n, goal = 1 }) end
	G.play(300)
	G.rep = 635
	G.play(1600)
	H.eq(said(), "Reputation +10 Great")
	H.eq(rows()[1].temp.color, GREEN)
	G.play(5000)
	for n = 1, 4 do G.stage("t" .. n, 1) end
	G.play(1600)
	H.eq(#rows(), 4)
	for _, row in ipairs(rows()) do H.ok(row.name.text:find("^T%d$") and not E.visible(row.delta) and E.visible(row.tick)) end
end

function T.more_than_four_come_after_the_others()
	local tasks = {}
	for n = 1, 5 do tasks["t" .. n] = { title = "T" .. n, goal = 1 } end
	boot({ tasks = tasks })
	for n = 1, 5 do G.stage("t" .. n, 1) end
	G.play(1600)
	H.eq(#rows(), 4)
	for n = 1, 5 do G.updated("t" .. n) end
	H.eq(news(), "", "the one that waits is told too")
	H.eq(#G.sounds, 1)
	G.play(5000)
	H.eq(#rows(), 1)
	H.eq(#G.sounds, 2, "one for each time something comes")
	G.play(5000)
	H.eq(said(), "")
end

function T.can_be_switched_off()
	boot({ rep = 600, mcm = { task = false } })
	G.stage("tools", 1)
	G.rep = 610
	G.play(1600)
	G.updated("tools")
	H.eq(said(), "Reputation +10 Great")
	H.eq(news(), "updated tools", "and the game's message is back")
	G.options({ task = true })
	G.play(1600)
	H.eq(said(), "Reputation +10 Great", "what came while it was off is old")
	G.give("more", { title = "More", goal = 1 })
	G.play(300)
	done("more")
	H.ok(said():find("More v"))
	G.options({ task = false })
	G.play(200)
	H.ok(not said():find("More v"))
	G.give("doctor", { title = "Find the doctor" })
	G.give("last", { title = "Last", goal = 1 })
	G.options({ task = true })
	G.play(300)
	G.options({ task = false })
	G.stage("last", 1)
	G.play(300)
	G.news = {}
	G.complete("doctor")
	H.eq(news(), "complete doctor")
	G.options({ task = true })
	G.play(1600)
	H.eq(said(), "", "done while it was off")
end

function T.without_reputation_to_read()
	boot({ no_relations = true })
	done()
	H.eq(said(), "Find the lost tools v Return to Wolf")
	H.eq(#H.log, 0)
end

function T.without_the_reputation_bars()
	boot({ rep = 600, mcm = { rep = false } })
	G.rep = 700
	done()
	H.eq(said(), "Find the lost tools v Return to Wolf")
	G.options({ rep = true })
	G.play(1000)
	H.eq(said(), "Find the lost tools v Return to Wolf", "it stays when another option changes")
end

function T.follows_the_chat()
	for _, size in ipairs({ "small", "medium", "large" }) do
		boot({ w = 2560, h = 1440, mcm = { x = 40, y = -100, width = 450, size = size } })
		local msg = E.receive("Wolf", "Hi")
		done()
		local r = rows()[1]
		H.eq(r.name.pos.x, 55)
		near(r.fill.w, 450)
		H.eq(r.name.font, msg.caption.font, size)
		H.ok(bottom(r.tick) <= r.back.pos.y, size)
		near(right(r.goal), 55 + 450)
	end
end

function T.options_and_resolution_change_while_it_is_there()
	boot()
	done()
	G.options({ width = 450, size = "large" })
	G.play(200)
	local r = rows()[1]
	near(r.fill.w, 450)
	near(right(r.goal), 15 + 450)
	H.eq(r.name.w, #TOOLS.title * E.FONTS.letterica25.w, "measured in its new font")
	G.resolution(1280, 1024)
	G.play(200)
	near(r.tick.w * 1280 / 1024, r.tick.h * 1024 / 768, "still square")
end

function T.hidden_with_the_games_hud()
	boot()
	G.hud_draw = false
	G.play(200)
	done()
	G.updated("tools")
	H.eq(said(), "")
	H.eq(#G.sounds, 0)
	H.eq(news(), "updated tools")
	G.hud_draw = true
	G.play(1600)
	H.eq(said(), "Find the lost tools v Return to Wolf")
end

function T.an_error_in_the_tasks_leaves_the_rest()
	boot({ rep = 600 })
	G.tm.task_info = nil
	G.rep = 625
	G.play(1600)
	H.eq(said(), "Reputation +25 Great")
	H.eq(#H.log, 1, "logged once")
	H.ok(H.log_contains("!BMC"))
	news_manager.send_task(db.actor, "complete", { get_id = function() return "tools" end })
	H.eq(news(), "complete tools", "the game's messages come through")
end

function T.without_the_task_manager()
	G.boot({ rep = 600, no_tasks = true })
	G.rep = 625
	G.play(1600)
	H.eq(said(), "Reputation +25 Great")
	H.eq(#H.log, 0)
end

function T.nothing_on_an_exe_without_the_message_window()
	boot({ no_messages = true })
	done()
	G.updated("tools")
	H.eq(said(), "")
	H.eq(news(), "updated tools")
	H.eq(#H.log, 0)
end

function T.a_new_level_starts_anew()
	boot()
	done()
	G.leave_level()
	G.updated("tools")
	H.eq(news(), "updated tools", "nobody there to show it")
	G.enter_level()
	G.play(1600)
	H.eq(said(), "")
	H.eq(#H.log, 0)
end

-- the engine wants 44.1 kHz and its own comment first: version 3, distances of at least 0.1
function T.the_sound_file_is_one_the_engine_takes()
	local f = assert(io.open(H.ROOT .. "/sounds/bmc/task_done.ogg", "rb"))
	local s = f:read("*a")
	f:close()
	local ffi = require("ffi")
	local function u32(at) return tonumber(ffi.cast("const uint32_t*", ffi.cast("const char*", s) + at - 1)[0]) end
	local function float(at) return tonumber(ffi.cast("const float*", ffi.cast("const char*", s) + at - 1)[0]) end
	local id = s:find("\1vorbis", 1, true)
	H.eq(s:byte(id + 11), 1, "one channel")
	H.eq(u32(id + 12), 44100)
	local c = s:find("\3vorbis", 1, true) + 7
	c = c + 4 + u32(c) -- the encoder's name
	H.eq(u32(c), 1, "one comment")
	H.eq(u32(c + 4), 24)
	H.eq(u32(c + 8), 3)
	H.ok(float(c + 12) >= 0.1 and float(c + 16) >= 0.1 and float(c + 28) >= 0.1)
	H.eq(float(c + 20), 1, "volume")
	H.eq(u32(c + 24), 0, "nobody hears it but the player")
	H.ok(#s < 60000, "small: " .. #s)
end

-- white, and 32 bits: another mod may draw it with a shader that uses the colour of the texture
function T.the_tick_is_white_with_32_bits()
	local f = assert(io.open(H.ROOT .. "/textures/ui/bmc_tick.dds", "rb"))
	local s = f:read("*a")
	f:close()
	H.eq(#s, 128 + 64 * 64 * 4)
	H.eq(s:byte(89), 32)
	local seen, columns = {}, {}
	for i = 0, 64 * 64 - 1 do
		local b, g, r, a = s:byte(129 + i * 4, 132 + i * 4)
		H.ok(b == 255 and g == 255 and r == 255)
		seen[a] = true
		if a > 128 then columns[i % 64] = true end
	end
	H.ok(seen[0] and seen[255])
	H.ok(columns[6] and columns[32] and columns[57], "from side to side")
end

return T
