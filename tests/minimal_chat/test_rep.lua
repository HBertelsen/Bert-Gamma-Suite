-- Minimal Chat: the bars for reputation and goodwill at the bottom of the chat (bmc_rep, ui_bmc_rep)
local H = require("harness")
local E = require("bmc_engine")
local G = require("gamma_hud")
local T = {}

local GREY, GAIN, LOSS = "255,190,190,185", "255,128,176,108", "255,214,84,66"

local function hud() return ui_bmc_rep.HUD end
local function right(w) return w.pos.x + w.w end
local function bottom(w) return w.pos.y + w.h end
local function near(a, b, msg) H.ok(math.abs(a - b) < 0.01, (msg or "") .. " " .. a .. " / " .. b) end

-- what the player sees, from the top: "Reputation +25 Great"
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
		out[i] = r.name.text .. " " .. r.delta.text .. (E.visible(r.goal) and " " .. r.goal.text or "")
	end
	return table.concat(out, ", ")
end
local function gain(n)
	G.rep = G.rep + n
	G.play(1500)
end

function T.nothing_until_something_changes()
	G.boot({ rep = 600, goodwill = { dolg = 870 } })
	G.play(5000)
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0)
	H.eq(#H.log, 0)
end

function T.reputation_won()
	G.boot({ rep = 600 })
	gain(25)
	H.eq(said(), "Reputation +25 Great")
	local r = rows()[1]
	H.eq(r.name.pos.x, 15, "at the chat's edge")
	near(r.back.w, 270, "as wide as the chat")
	near(right(r.goal), 15 + 270)
	near(r.fill.w, 270 * 100 / 500, "600 is a fifth of the way from 500 to 1000")
	near(r.temp.w, 270 * 25 / 500, "and then what was won")
	near(r.temp.pos.x, right(r.fill))
	H.eq(r.fill.color, GREY)
	H.eq(r.temp.color, GAIN)
	H.eq(r.delta.color, GAIN)
	H.ok(r.delta.pos.x > right(r.name) and r.goal.pos.x > right(r.delta))
	H.ok(r.back.pos.y >= bottom(r.name), "the bar under the words")
end

function T.reputation_lost()
	G.boot({ rep = 800 })
	gain(-75)
	H.eq(said(), "Reputation -75 Great")
	local r = rows()[1]
	near(r.fill.w, 270 * 225 / 500, "what is left")
	near(r.temp.w, 270 * 75 / 500, "and what was lost")
	near(r.temp.pos.x, right(r.fill))
	H.eq(r.temp.color, LOSS)
	H.eq(r.delta.color, LOSS)
end

function T.between_the_chat_and_the_health_line()
	G.boot({ rep = 600 })
	G.body.health.torso = 7
	local msg = E.receive("Wolf", "Hi")
	H.eq(G.on_screen_y(msg.bottom), 718)
	gain(25)
	local r = rows()[1]
	H.ok(G.on_screen_y(msg.bottom) < r.name.pos.y, "the chat makes room")
	H.ok(G.on_screen_y(msg.bottom) > r.name.pos.y - 12, "but not more than it needs")
	H.ok(bottom(r.back) < ui_bmc_health.HUD.health.back.pos.y)
	local later = E.receive("Wolf", "Hello again")
	H.eq(G.on_screen_y(later.bottom), G.on_screen_y(msg.bottom) + later.item.h + E.INTERVAL, "a new message too")
	H.ok(E.on_screen(msg))
end

function T.goes_away_and_the_chat_comes_down()
	G.boot({ rep = 600 })
	gain(25)
	G.play(3000)
	H.eq(said(), "Reputation +25 Great")
	G.play(2000)
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0)
	gain(10)
	H.eq(said(), "Reputation +10 Great", "counted from where it was")
end

function T.the_chat_slides()
	G.boot({ rep = 600 })
	G.rep = 625
	local seen, last = {}, 0
	for _ = 1, 40 do
		G.play(16)
		local y = E.messages.pos.y
		H.ok(y <= last, "only up")
		seen[y], last = true, y
	end
	local n = 0
	for _ in pairs(seen) do n = n + 1 end
	H.ok(n > 5, "in small steps: " .. n)
end

function T.the_change_grows_out_of_the_bar()
	G.boot({ rep = 600 })
	G.rep = 700
	G.play(400)
	local r = hud().rows[1]
	H.ok(r.temp.w > 0 and r.temp.w < 270 * 100 / 500, "on its way: " .. r.temp.w)
	near(r.fill.w, 270 * 100 / 500)
	G.play(1000)
	near(r.temp.w, 270 * 100 / 500)
end

function T.the_bar_goes_on_from_where_it_is()
	G.boot({ rep = 600 })
	gain(100)
	G.rep = 720
	G.play(150)
	H.ok(rows()[1].temp.w >= 270 * 100 / 500, "not back to the start: " .. rows()[1].temp.w)
end

function T.comes_and_goes_softly()
	G.boot({ rep = 600 })
	G.rep = 625
	local seen, last = {}, 0
	for _ = 1, 40 do
		G.play(16)
		local r = hud().rows[1]
		if r then
			local alpha = tonumber(r.name.color:match("^%d+"))
			H.ok(alpha >= last, "only clearer")
			seen[#seen + 1], last = alpha, alpha
		end
	end
	H.eq(seen[1], 0)
	H.eq(last, 255)
	H.eq(rows()[1].back.color, "114,0,0,0", "you see through the empty part")
end

function T.a_long_frame_does_not_use_up_its_time()
	G.boot({ rep = 600 })
	gain(25)
	G.now = G.now + 10000
	G.play(100)
	H.eq(said(), "Reputation +25 Great")
end

function T.changes_in_a_row_are_added_up()
	G.boot({ rep = 600 })
	gain(10)
	G.play(2000)
	gain(10)
	H.eq(said(), "Reputation +20 Great")
	G.play(3000)
	H.eq(said(), "Reputation +20 Great", "its time starts again")
	near(rows()[1].temp.w, 270 * 20 / 500)
	gain(-50)
	H.eq(said(), "Reputation -30 Great")
	H.eq(rows()[1].temp.color, LOSS)
end

function T.won_and_lost_again_is_nothing()
	G.boot({ rep = 600 })
	gain(10)
	gain(-10)
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0)
end

function T.up_to_the_next_step()
	G.boot({ rep = 990 })
	gain(25)
	H.eq(said(), "Reputation +25 Brilliant", "999 is Good, 1000 is Great")
	local r = rows()[1]
	H.eq(E.visible(r.fill), false, "all of it is new")
	near(r.temp.w, 270 * 15 / 500)
end

function T.down_a_step()
	G.boot({ rep = 510 })
	gain(-30)
	H.eq(said(), "Reputation -30 Good")
	local r = rows()[1]
	near(right(r.temp), 15 + 270)
	near(r.fill.w, 270 * (480 + 498) / 998)
end

function T.the_ends_of_the_scale()
	G.boot({ rep = 3990 })
	gain(10)
	H.eq(said(), "Reputation +10 Excellent")
	near(right(rows()[1].temp), 15 + 270, "full")
	G.boot({ rep = -3950 })
	gain(-50)
	H.eq(said(), "Reputation -50 Dreary")
	H.eq(E.visible(rows()[1].fill), false, "empty")
end

function T.the_factions_have_their_own()
	G.boot({ rep = 600, goodwill = { dolg = 870, freedom = 300 } })
	G.goodwill.dolg, G.goodwill.freedom = 920, 260
	gain(25)
	H.eq(said(), "Reputation +25 Great, Duty +50 Moderate, Freedom -40 Minor")
	local r = rows()
	near(r[2].temp.w, 270 * 50 / 500)
	for i = 1, 2 do H.ok(bottom(r[i].back) < r[i + 1].name.pos.y, "one under the other") end
	H.ok(bottom(r[3].back) <= 718)
	G.play(5000)
	H.eq(said(), "")
end

function T.goodwill_steps_are_the_pdas()
	for value, goal in pairs({ [10] = "Minor", [500] = "Moderate", [1000] = "Major", [1499] = "Major",
		[1500] = "Maximal", [2000] = "Maximal", [3000] = "Maximal", [-10] = "Neutral" }) do
		G.boot({ goodwill = { stalker = value - 5 } })
		G.goodwill.stalker = value
		G.play(1000)
		H.eq(said(), "Loner +5 " .. goal)
	end
end

function T.no_more_than_four_and_the_rest_after_them()
	G.boot()
	for _, f in ipairs(game_relations.factions_table) do G.goodwill[f] = 20 end
	G.play(1500)
	H.eq(said(), "Loner +20 Minor, Bandit +20 Minor, Clear Sky +20 Minor, Duty +20 Minor")
	G.play(5000)
	H.eq(said(), "Freedom +20 Minor, Mercenary +20 Minor, Military +20 Minor, Ecologist +20 Minor")
	G.play(6000)
	H.eq(said(), "")
end

-- most of it is won in a talk, where the talk window may lie over the corner
function T.waits_until_the_dialog_is_closed()
	G.boot({ rep = 600 })
	G.dialog = true
	gain(25)
	gain(25)
	G.play(20000)
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0)
	G.dialog = false
	G.play(1500)
	H.eq(said(), "Reputation +50 Great")
end

function T.waits_for_the_dialog_on_an_older_exe_too()
	G.boot({ rep = 600, old_exe = true })
	G.dialog = true
	gain(25)
	H.eq(said(), "")
	G.dialog = false
	G.play(1500)
	H.eq(said(), "Reputation +25 Great")
	H.eq(#H.log, 0)
end

function T.a_dialog_in_the_middle_of_it()
	G.boot({ rep = 600 })
	gain(25)
	G.dialog = true
	G.play(20000)
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0, "the chat is where it was")
	G.dialog = false
	G.play(300)
	H.eq(said(), "Reputation +25 Great", "the time it had left")
	H.ok(E.messages.pos.y < 0)
	G.play(5000)
	H.eq(said(), "")
end

function T.hidden_with_the_games_hud_and_when_dead()
	G.boot({ rep = 600 })
	gain(25)
	G.hud_draw = false
	G.play(200)
	H.eq(said(), "")
	G.hud_draw = true
	G.play(200)
	H.eq(said(), "Reputation +25 Great")
	G.alive = false
	G.play(200)
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0)
end

function T.can_be_switched_off()
	G.boot({ rep = 600 })
	gain(25)
	G.options({ rep = false })
	G.play(200)
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0)
	gain(100)
	H.eq(said(), "")
	G.options({ rep = true })
	G.play(1500)
	H.eq(said(), "", "what came while it was off is old")
	gain(10)
	H.eq(said(), "Reputation +10 Great")
end

function T.follows_the_chat()
	for _, size in ipairs({ "small", "medium", "large" }) do
		G.boot({ rep = 600, mcm = { x = 40, y = -100, width = 320, size = size } })
		local msg = E.receive("Wolf", "Hi")
		gain(25)
		local r = rows()[1]
		H.eq(r.name.pos.x, 55)
		near(r.back.w, 320)
		H.ok(bottom(r.back) <= 618)
		H.eq(r.name.font, msg.caption.font, size)
		H.ok(bottom(r.name) <= r.back.pos.y and G.on_screen_y(msg.bottom) < r.name.pos.y, size)
	end
end

function T.the_options_change_while_it_is_there()
	G.boot({ rep = 600 })
	gain(25)
	G.options({ x = 40, width = 320, size = "large" })
	G.play(200)
	local r = rows()[1]
	H.eq(r.name.pos.x, 55)
	near(r.back.w, 320)
	near(right(r.goal), 55 + 320)
	H.eq(r.name.w, #"Reputation" * E.FONTS.letterica25.w, "measured in its new font")
end

function T.the_next_step_goes_when_there_is_no_room()
	G.boot({ rep = 1600, mcm = { width = 200, size = "large" } })
	gain(25)
	H.eq(said(), "Reputation +25")
end

function T.without_gammas_panel()
	G.boot({ rep = 600, no_gamma = true })
	gain(25)
	H.eq(said(), "Reputation +25 Great")
	H.eq(#H.log, 0)
end

-- without the message window the chat cannot make room
function T.nothing_on_an_exe_without_the_message_window()
	G.boot({ rep = 600, no_messages = true })
	gain(25)
	H.eq(said(), "")
	G.options({ width = 300 })
	H.eq(#H.log, 0)
end

function T.a_new_level_starts_anew()
	G.boot({ rep = 600 })
	gain(25)
	local old = hud()
	G.leave_level()
	H.eq(hud(), nil)
	H.eq(G.rendered[old], nil)
	H.eq(E.messages.pos.y, 0)
	G.rep = 900
	G.enter_level()
	G.play(1500)
	H.eq(said(), "")
	gain(10)
	H.eq(said(), "Reputation +10 Great")
end

function T.an_error_leaves_the_chat_as_it_was()
	G.boot({ rep = 600 })
	gain(25)
	relation_registry.community_goodwill = function() error("broken") end
	G.play(1000)
	H.eq(#H.log, 1, "logged once")
	H.ok(H.log_contains("!BMC"))
	H.eq(said(), "")
	H.eq(E.messages.pos.y, 0)
end

function T.another_resolution()
	G.boot({ rep = 600 })
	gain(25)
	local r = rows()[1]
	E.FONTS.letterica18.w = 8
	G.resolution(1680, 1050)
	G.play(200)
	E.FONTS.letterica18.w = 7
	H.eq(r.name.w, #"Reputation" * 8, "the text is measured again")
end

function T.options_changed_in_the_main_menu()
	G.boot()
	G.leave_level()
	_G.get_hud = function() return nil end
	G.options({ rep = false })
	G.options({ rep = true })
	H.eq(#H.log, 0)
end

return T
