-- Minimal Chat: the health line under the chat in place of G.A.M.M.A.'s panel (bmc_health,
-- ui_bmc_health)
local H = require("harness")
local E = require("bmc_engine")
local G = require("gamma_hud")
local T = {}

local GREY, AMBER, RED = "255,190,190,185", "255,222,170,84", "255,214,84,66"

local function hud() return ui_bmc_health.HUD end
local function cell(key) return hud().cells[key] end
local function line_shown() return E.visible(cell("head").label) end
local function hurt(part, to)
	G.body.health[part or "torso"] = to or 7
	G.play(200)
end
local function near(a, b, msg) H.ok(math.abs(a - b) < 0.01, (msg or "") .. " " .. a .. " / " .. b) end

function T.gammas_panel_is_never_seen()
	G.boot()
	G.play(1000)
	H.eq(next(G.seen), nil, "not even for a frame")
	H.eq(G.states.m_ui_psy_bar_show, false)
	H.eq(G.states.m_back.shown, false)
	H.eq(G.rad.shown, false)
	G.press_h()
	G.play(1000)
	H.eq(next(G.seen), nil, "made anew by its key")
end

function T.every_part_in_one_line_under_the_chat()
	G.boot()
	hurt()
	local msg = E.receive("Wolf", "Hi")
	local names, x, y = {}, 0, cell("head").label.pos.y
	for _, key in ipairs(ui_bmc_health.CELLS) do
		local c = cell(key)
		names[#names + 1] = c.label.text
		H.ok(E.visible(c.label), key)
		H.eq(c.label.pos.y, y, "one line")
		H.ok(c.label.pos.x >= x, key .. " does not touch the one before")
		x = c.label.pos.x + c.label.w
		H.ok(c.back.pos.y >= y + c.label.h, "the bar is under its name")
		H.eq(c.back.pos.x, c.label.pos.x)
	end
	H.eq(table.concat(names, " "), "Health Head Torso L arm R arm L leg R leg")
	H.ok(y > msg.bottom, "under the chat")
	H.ok(cell("head").back.pos.y + cell("head").back.h < 768)
	H.eq(cell("head").label.font, "letterica16")
end

function T.bars_are_as_long_as_the_part_is_whole()
	G.boot()
	hurt("torso", 7)
	near(cell("torso").fill.w, cell("torso").back.w * 7 / 11)
	near(cell("head").fill.w, cell("head").back.w)
	H.eq(E.visible(cell("torso").temp), false)
	hurt("leftleg", 0)
	H.eq(E.visible(cell("leftleg").fill), false, "nothing left")
	db.actor.health = 0.4
	G.play(200)
	near(cell("health").fill.w, cell("health").back.w * 0.4)
end

function T.colour_tells_how_bad_it_is()
	G.boot()
	hurt("torso", 7)
	hurt("leftleg", 1)
	H.eq(cell("head").label.color, GREY)
	H.eq(cell("torso").label.color, AMBER)
	H.eq(cell("torso").fill.color, AMBER)
	H.eq(cell("leftleg").label.color, RED)
	hurt("leftleg", 5)
	H.eq(cell("leftleg").label.color, GREY, "healed")
end

function T.health_that_wears_off_is_the_green_part()
	G.boot()
	G.body.timedhp.torso = 3
	hurt("torso", 9)
	local c = cell("torso")
	near(c.fill.w, c.back.w * 6 / 11)
	near(c.temp.w, c.back.w * 3 / 11)
	near(c.temp.pos.x, c.fill.pos.x + c.fill.w)
	H.ok(E.visible(c.temp))
end

function T.hovering_a_medicine_shows_what_it_heals()
	G.boot()
	hurt("torso", 3)
	G.body.preview.health.torso, G.body.preview.bonus.torso = 8, 5
	G.play(200)
	local c = cell("torso")
	near(c.fill.w, c.back.w * 3 / 11)
	near(c.temp.w, c.back.w * 5 / 11)
	G.body.preview.health.torso, G.body.preview.bonus.torso = 11, 0
	G.play(200)
	H.eq(line_shown(), true, "it would heal all, but has not yet")
	G.body.preview.health.torso, G.body.preview.bonus.torso = nil, nil
	G.play(200)
	near(c.fill.w, c.back.w * 3 / 11)
end

function T.hidden_when_fully_healed()
	G.boot()
	G.play(4000)
	H.eq(line_shown(), false)
	hurt("leftarm", 4)
	H.eq(line_shown(), true, "back when hurt")
	hurt("leftarm", 5)
	H.eq(line_shown(), false)
end

function T.health_that_wears_off_is_not_healed()
	G.boot()
	G.body.timedhp.torso = 2
	hurt("torso", 11)
	H.eq(line_shown(), true)
end

function T.general_health_radiation_and_psi_keep_the_line()
	G.boot()
	G.play(4000)
	for key, bad in pairs({ health = 0.8, radiation = 0.05 }) do
		local good = db.actor[key]
		db.actor[key] = bad
		G.play(200)
		H.eq(line_shown(), true, key)
		db.actor[key] = good
		G.play(200)
		H.eq(line_shown(), false, key)
	end
	db.actor.health, G.psy = 0.998, 0.6
	G.play(200)
	H.eq(line_shown(), true, "psi")
	G.psy = 1
	G.play(200)
	H.eq(line_shown(), false, "99.8 % is healed")
end

function T.hiding_can_be_switched_off()
	G.boot({ mcm = { health_hide = false } })
	G.play(4000)
	H.eq(line_shown(), true)
end

function T.radiation_and_psi_only_when_there_is_any()
	G.boot()
	G.play(4000)
	hurt()
	H.eq(E.visible(hud().rad), false)
	H.eq(E.visible(hud().psi), false)
	db.actor.radiation, G.psy = 0.12, 0.2
	G.play(200)
	H.eq(hud().rad.text, "Rad 12%")
	H.eq(hud().rad.color, AMBER, "a third of G.A.M.M.A.'s scale")
	H.eq(hud().psi.text, "Psi 20%")
	H.eq(hud().psi.color, RED)
	local last = cell("rightleg").label
	H.ok(hud().rad.pos.x > last.pos.x + last.w)
	H.ok(hud().psi.pos.x > hud().rad.pos.x + hud().rad.w)
	db.actor.radiation = 0
	G.play(200)
	H.eq(E.visible(hud().rad), false)
	H.eq(hud().psi.pos.x, hud().rad.pos.x, "psi takes its place")
end

function T.no_psi_before_the_game_has_set_it()
	G.boot()
	G.psy, G.psy_health = 0, 0
	G.play(500)
	H.eq(line_shown(), false, "whatever is in there right after a load")
end

function T.stamina_line_only_when_not_full()
	G.boot()
	G.play(4000)
	H.eq(E.visible(hud().stamina), false)
	db.actor.power = 0.5
	G.play(200)
	H.eq(E.visible(hud().stamina), true, "also when healed")
	H.eq(line_shown(), false)
	local last = cell("rightleg").back
	near(hud().stamina.pos.x, 15)
	near(hud().stamina.w, (last.pos.x + last.w - 15) / 2, "half of the line")
	H.ok(hud().stamina.pos.y + hud().stamina.h <= 768)
	db.actor.power = 0.99
	G.play(200)
	H.eq(E.visible(hud().stamina), false)
end

function T.fire_mode_and_ammo_first_in_the_line()
	G.boot()
	hurt()
	local mode, ammo, first = G.states.m_fire_mode, G.states.m_ui_weapon_cur_ammo, cell("health").label
	H.eq(mode.pos.y, first.pos.y)
	H.eq(ammo.pos.y, first.pos.y)
	near(mode.pos.x + 12 - #"A" * 4 / 2, 16, "at the chat's edge; both are centred in 24 units")
	H.ok(mode.pos.x + 12 + 2 < ammo.pos.x + 12 - #"200" * 4 / 2)
	H.ok(ammo.pos.x + 12 + #"200" * 4 / 2 < first.pos.x, "the game shows only what is in the magazine")
end

function T.switched_off_gives_gammas_panel_back()
	G.boot()
	hurt()
	G.options({ health = false })
	G.play(200)
	for n, s in pairs(G.statics) do H.eq(s.shown, true, n) end
	H.eq(G.states.m_ui_psy_bar_show, true)
	H.eq(G.states.m_back.shown, true)
	H.eq(G.rad.shown, true)
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.x, 64)
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.y, 725)
	H.eq(G.states.m_fire_mode.pos.x, 14)
	H.eq(line_shown(), false)
	H.eq(E.visible(hud().stamina), false)
	G.options({ health = true })
	G.play(200)
	H.eq(line_shown(), true, "and on again")
	H.eq(G.statics.body_health_system.shown, false)
end

function T.follows_the_chat_and_stays_on_screen()
	G.boot({ mcm = { x = 40, y = -100 } })
	hurt()
	local x, y = cell("health").label.pos.x, cell("health").label.pos.y
	local bottom = E.receive("Wolf", "Hi").bottom
	H.eq(bottom, 618)
	H.ok(y > bottom and y < bottom + 12)
	G.options({ x = 0, y = 0 })
	G.play(200)
	H.eq(cell("health").label.pos.x, x - 40)
	H.eq(cell("health").label.pos.y, y + 100)
	G.options({ x = 750, y = 50 })
	db.actor.radiation, G.psy, db.actor.power = 1, 0.55, 0.5
	G.play(4000)
	H.eq(hud().psi.text, "Psi 55%")
	H.ok(hud().psi.pos.x + hud().psi.w <= 1024, "right edge")
	H.ok(hud().stamina.pos.y + hud().stamina.h <= 768, "bottom")
	H.ok(E.receive("Wolf", "Hi").bottom < cell("health").label.pos.y, "the chat is still above it")
end

function T.other_screen_shapes()
	for suffix, s in pairs({ _43 = { 1024, 768 }, _1610 = { 1680, 1050 }, [""] = { 3440, 1440 } }) do
		G.boot({ suffix = suffix, w = s[1], h = s[2] })
		G.play(300)
		H.ok(G.statics["body_health_system" .. suffix])
		H.eq(next(G.seen), nil, suffix)
	end
end

function T.another_resolution_in_the_middle_of_a_level()
	G.boot()
	hurt()
	local x = G.states.m_ui_weapon_cur_ammo.pos.x
	H.ok(x ~= 64)
	G.resolution(1680, 1050)
	G.play(200)
	G.press_h()
	G.play(200)
	H.eq(G.statics.body_health_system.shown, false)
	H.eq(G.states.m_ui_psy_bar_show, false)
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.x, x, "the new window too")
	G.options({ health = false })
	H.eq(G.statics.body_health_system.shown, true)
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.x, 64)
end

function T.ammo_hidden_by_another_addon_stays_hidden()
	G.boot()
	local ammo = G.states.m_ui_weapon_cur_ammo
	G.ammo_check(true)
	hurt()
	H.eq(ammo.pos.x, -64, "hidden before we came")
	G.ammo_check(false)
	G.play(200)
	local x = ammo.pos.x
	H.ok(x > 0 and x ~= 64, "shown again: in the line")
	G.ammo_check(true)
	G.play(200)
	H.ok(ammo.pos.x < 0, "hidden while in the line")
	G.ammo_check(false)
	G.play(200)
	H.eq(ammo.pos.x, x)
	G.ammo_check(true)
	G.options({ health = false })
	H.eq(ammo.pos.x, -64)
	G.ammo_check(false)
	H.eq(ammo.pos.x, 64, "its own place is not lost")
end

function T.nothing_without_gammas_panel()
	G.boot({ no_gamma = true })
	G.play(1000)
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.x, 64)
	H.eq(G.states.m_ui_psy_bar_show, true)
	H.ok(not hud() or not line_shown())
	H.eq(#H.log, 0)
end

function T.the_panel_as_text_is_left_alone()
	G.boot({ text_mode = true })
	hurt()
	H.ok(not hud() or not line_shown())
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.x, 64)
	H.eq(G.statics.body_health_system.shown, true)
end

-- G.A.M.M.A. reads this option when a save is loaded, and draws by it until the next load
function T.panel_type_changed_in_the_middle_of_a_level()
	G.boot({ text_mode = true })
	G.text_mode = false
	G.options({})
	hurt()
	H.ok(not hud() or not line_shown(), "text until the next load")
	G.boot()
	G.text_mode = true
	G.options({})
	hurt()
	H.eq(line_shown(), true)
	H.eq(G.statics.body_health_system.shown, false)
end

function T.options_changed_in_the_main_menu()
	G.boot()
	G.leave_level()
	_G.get_hud = function() return nil end
	G.options({ health = false })
	G.options({ health = true })
	H.eq(#H.log, 0)
end

function T.hidden_with_the_games_hud()
	G.boot()
	hurt()
	db.actor.power = 0.5
	G.hud_draw = false
	G.play(200)
	H.eq(line_shown(), false)
	H.eq(E.visible(hud().stamina), false)
end

function T.an_error_gives_gammas_panel_back()
	G.boot()
	G.body.maxhp = nil
	G.play(1000)
	H.eq(#H.log, 1, "logged once")
	H.ok(H.log_contains("!BMC"))
	H.eq(G.statics.body_health_system.shown, true)
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.x, 64)
	H.eq(line_shown(), false)
end

function T.a_new_level_gets_a_new_line()
	G.boot()
	hurt()
	local old, x = hud(), G.states.m_ui_weapon_cur_ammo.pos.x
	G.leave_level()
	H.eq(hud(), nil)
	H.eq(G.rendered[old], nil)
	G.enter_level()
	G.play(200)
	H.ok(hud() and hud() ~= old)
	H.eq(line_shown(), true)
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.x, x, "the level's new windows")
	G.options({ health = false })
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.x, 64)
end

return T
