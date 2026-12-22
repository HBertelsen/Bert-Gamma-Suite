-- Minimal Chat: the health line under the chat in place of G.A.M.M.A.'s panel (bmc_health,
-- ui_bmc_health)
local H = require("harness")
local E = require("bmc_engine")
local G = require("gamma_hud")
local T = {}

local GREY, AMBER, RED = "255,190,190,185", "255,222,170,84", "255,214,84,66"

local function hud() return ui_bmc_health.HUD end
local function cell(key) return hud().cells[key] end
local function line_shown() return E.visible(hud().health.back) end
local function parts_shown() return E.visible(cell("head").back) end
local function ammo_y() return G.states.m_ui_weapon_cur_ammo.pos.y end
local function right(w) return w.pos.x + w.w end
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

function T.health_and_stamina_left_and_the_parts_right()
	G.boot()
	hurt()
	local msg = E.receive("Wolf", "Hi")
	local health, stamina = hud().health.back, hud().stamina.back
	H.ok(health.pos.y > msg.bottom, "under the chat")
	H.eq(health.pos.x, 15, "at the chat's edge")
	H.eq(stamina.pos.x, 15)
	H.eq(stamina.w, health.w)
	H.ok(stamina.pos.y >= health.pos.y + health.h, "stamina under health")
	H.ok(stamina.h < health.h, "and thinner")
	local x = right(health)
	for _, key in ipairs(bmc_health.PARTS) do
		local b = cell(key).back
		H.eq(b.pos.y, health.pos.y, "on the same line")
		H.ok(b.pos.x > x, key .. " after the one before")
		H.ok(b.w < health.w / 2, "small")
		x = right(b)
	end
	near(x, 15 + 270, "ends where the chat does")
	H.eq(#H.log, 0)
end

function T.a_part_has_its_name_under_it_when_it_is_hurt()
	G.boot()
	hurt("torso", 7)
	H.eq(E.visible(cell("torso").label), true)
	H.eq(E.visible(cell("head").label), false, "nothing wrong with it")
	for part in pairs(G.body.health) do G.body.health[part] = 2 end
	G.play(200)
	local names, x = {}, 0
	for _, key in ipairs(bmc_health.PARTS) do
		local c = cell(key)
		H.eq(E.visible(c.label), true, key)
		H.eq(c.label.font, "letterica16")
		H.eq(c.label.pos.x, c.back.pos.x)
		H.ok(c.label.pos.y >= c.back.pos.y + c.back.h and c.label.pos.y + c.label.h <= 768)
		H.ok(c.label.pos.x > x, key .. " does not touch the name before")
		names[#names + 1], x = c.label.text, right(c.label)
	end
	H.eq(table.concat(names, " "), "Head Torso L arm R arm L leg R leg")
	hurt("torso", 11)
	H.eq(E.visible(cell("torso").label), false, "healed")
end

function T.as_wide_as_the_chat_but_never_too_small()
	for _, width in ipairs({ 200, 270, 450 }) do
		G.boot({ mcm = { width = width } })
		hurt()
		local health, last = hud().health.back, cell("rightleg").back
		H.ok(health.w >= 60, "room for the health bar: " .. health.w)
		if width >= 270 then near(right(last), 15 + width) end
	end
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
	near(hud().health.fill.w, hud().health.back.w * 0.4)
	H.eq(hud().health.fill.color, AMBER)
end

function T.colour_tells_how_bad_it_is()
	G.boot()
	hurt("torso", 7)
	hurt("leftleg", 1)
	H.eq(cell("head").fill.color, GREY)
	H.eq(cell("torso").label.color, AMBER)
	H.eq(cell("torso").fill.color, AMBER)
	H.eq(cell("leftleg").label.color, RED)
	hurt("leftleg", 5)
	H.eq(cell("leftleg").fill.color, GREY, "healed")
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
	hurt("torso", 11)
	H.eq(E.visible(c.label), true, "full, but not for long")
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

-- asked for by the player: a little health missing is no reason to list the whole body
function T.parts_only_when_one_of_them_is_hurt()
	G.boot()
	db.actor.health = 0.9
	G.play(200)
	H.eq(line_shown(), true)
	H.eq(E.visible(hud().stamina.back), true)
	for _, key in ipairs(bmc_health.PARTS) do
		local c = cell(key)
		for _, w in ipairs({ c.back, c.fill, c.temp, c.label }) do H.eq(E.visible(w), false, key) end
	end
	hurt("leftleg", 4)
	for _, key in ipairs(bmc_health.PARTS) do H.eq(E.visible(cell(key).back), true, key) end
	H.eq(E.visible(cell("leftleg").label), true)
	hurt("leftleg", 5)
	H.eq(parts_shown(), false, "healed")
	H.eq(line_shown(), true, "the health bar stays")
	G.body.timedhp.torso = 2
	G.play(200)
	H.eq(parts_shown(), true, "full, but not for long")
end

function T.parts_always_when_nothing_is_to_be_hidden()
	G.boot({ mcm = { health_hide = false } })
	G.play(4000)
	H.eq(parts_shown(), true)
	db.actor.health = 0.9
	G.play(200)
	H.eq(parts_shown(), true)
	H.ok(G.first_icon() > right(cell("rightleg").back))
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

function T.psi_only_when_there_is_any()
	G.boot()
	G.play(4000)
	hurt()
	H.eq(E.visible(hud().psi), false)
	G.psy = 0.2
	G.play(200)
	H.eq(hud().psi.text, "Psi 20%")
	H.eq(hud().psi.color, RED)
	H.ok(hud().psi.pos.x > right(cell("rightleg").back))
end

-- the player's screenshot: the radiation icon lay on the bars of the body
function T.status_icons_stand_after_the_line()
	G.boot()
	hurt()
	db.actor.radiation = 0.03
	G.play(1000)
	local x, y, h = G.first_icon()
	H.ok(x > right(cell("rightleg").back) and x < right(cell("rightleg").back) + 15, "next to it: " .. x)
	local top, bottom = hud().health.back.pos.y, hud().stamina.back.pos.y + hud().stamina.back.h
	near(y + h / 2, (top + bottom) / 2, "level with it")
	H.ok(y + h <= 768)
	H.eq(ui_sidhud_mcm.status_hud_y, actor_status.HUD.pos.y, "G.A.M.M.A. puts them there too")
	G.psy = 0.2
	G.play(3000)
	H.ok(G.first_icon() > right(hud().psi), "after psi")
	G.psy = 1
	G.play(200)
	near(G.first_icon(), x)
end

function T.radiation_is_told_by_its_icon_alone()
	G.boot()
	hurt()
	db.actor.radiation = 0.12
	G.play(200)
	for _, w in pairs({ hud().rad, hud().psi }) do H.eq(E.visible(w), false) end
end

-- next to the health bar while the parts are hidden, and there too when the whole line is
function T.status_icons_close_the_gap_of_the_hidden_parts()
	G.boot()
	G.play(4000)
	local x, y = G.first_icon()
	H.eq(line_shown(), false)
	local health = right(hud().health.back)
	H.ok(x > health and x < health + 15, "next to it: " .. x)
	db.actor.health, db.actor.radiation = 0.9, 0.03
	G.play(200)
	near(G.first_icon(), x, "no jump when the line comes")
	H.eq(select(2, G.first_icon()), y)
	G.psy = 0.2
	G.play(200)
	H.ok(hud().psi.pos.x > health and hud().psi.pos.x < health + 15, "psi too")
	H.ok(G.first_icon() > right(hud().psi))
	hurt()
	H.ok(hud().psi.pos.x > right(cell("rightleg").back), "room for the parts")
	H.eq(select(2, G.first_icon()), y)
end

function T.status_icons_follow_the_line()
	G.boot({ mcm = { x = 40, y = -100, width = 300 } })
	hurt()
	H.ok(G.first_icon() > right(cell("rightleg").back))
	local y = select(2, G.first_icon())
	G.options({ y = -50 })
	G.play(200)
	near(select(2, G.first_icon()), y + 50, "up and down too")
end

function T.status_icons_go_back_with_the_panel()
	G.boot()
	hurt()
	G.options({ health = false })
	G.play(1000)
	H.eq(G.first_icon(), 100)
	H.eq(select(2, G.first_icon()), 728)
	H.eq(ui_sidhud_mcm.status_hud_x, 0)
	H.eq(ui_sidhud_mcm.status_hud_y, 0)
end

function T.no_status_icons_yet_or_at_all()
	G.boot()
	actor_status.HUD = nil
	hurt()
	H.eq(line_shown(), true)
	G.status_icons()
	G.play(200)
	H.ok(G.first_icon() > right(cell("rightleg").back), "made later")
	rawset(_G, "actor_status", nil)
	G.play(200)
	G.options({ health = false })
	H.eq(#H.log, 0)
end

function T.no_psi_before_the_game_has_set_it()
	G.boot()
	G.psy, G.psy_health = 0, 0
	G.play(500)
	H.eq(line_shown(), false, "whatever is in there right after a load")
end

function T.stamina_alone_when_healed_and_only_when_used()
	G.boot()
	G.play(4000)
	H.eq(E.visible(hud().stamina.back), false)
	db.actor.power = 0.5
	G.play(200)
	H.eq(E.visible(hud().stamina.fill), true)
	H.eq(line_shown(), false)
	H.eq(E.visible(hud().health.back), false)
	near(hud().stamina.fill.w, hud().stamina.back.w / 2)
	db.actor.power = 0.99
	G.play(200)
	H.eq(E.visible(hud().stamina.back), false)
	hurt()
	H.eq(E.visible(hud().stamina.back), true, "full, but the rest is there")
end

function T.fire_mode_and_ammo_are_off_the_screen()
	G.boot()
	G.play(4000)
	H.ok(ammo_y() > 768, "also when healed")
	H.ok(G.states.m_fire_mode.pos.y > 768)
	H.eq(G.states.m_ui_weapon_cur_ammo.pos.x, 64)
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
	H.eq(ammo_y(), 725)
	H.eq(G.states.m_fire_mode.pos.y, 725)
	H.eq(line_shown(), false)
	H.eq(E.visible(hud().stamina.back), false)
	G.options({ health = true })
	G.play(200)
	H.eq(line_shown(), true, "and on again")
	H.eq(G.statics.body_health_system.shown, false)
end

function T.follows_the_chat_and_stays_on_screen()
	G.boot({ mcm = { x = 40, y = -100 } })
	hurt()
	local health = hud().health.back
	local x, y = health.pos.x, health.pos.y
	local bottom = E.receive("Wolf", "Hi").bottom
	H.eq(bottom, 618)
	H.ok(y > bottom and y < bottom + 15)
	G.options({ x = 0, y = 0 })
	G.play(200)
	H.eq(health.pos.x, x - 40)
	H.eq(health.pos.y, y + 100)
	G.options({ x = 750, y = 50 })
	db.actor.radiation, G.psy, db.actor.power = 1, 0.55, 0.5
	G.play(4000)
	H.eq(hud().psi.text, "Psi 55%")
	H.ok(hud().psi.pos.x + hud().psi.w <= 1024, "right edge")
	H.ok(cell("torso").label.pos.y + cell("torso").label.h <= 768, "bottom")
	H.ok(E.receive("Wolf", "Hi").bottom < health.pos.y, "the chat is still above it")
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
	G.resolution(1680, 1050)
	G.play(200)
	G.press_h()
	G.play(200)
	H.eq(G.statics.body_health_system.shown, false)
	H.eq(G.states.m_ui_psy_bar_show, false)
	H.ok(ammo_y() > 768, "the new window too")
	G.options({ health = false })
	H.eq(G.statics.body_health_system.shown, true)
	H.eq(ammo_y(), 725)
end

function T.ammo_hidden_by_another_addon_stays_hidden()
	G.boot()
	local ammo = G.states.m_ui_weapon_cur_ammo
	G.ammo_check(true)
	hurt()
	G.ammo_check(false)
	G.play(200)
	H.ok(ammo.pos.y > 768, "shown by it, but not by us")
	G.ammo_check(true)
	G.options({ health = false })
	H.eq(ammo.pos.x, -64, "its business")
	H.eq(ammo.pos.y, 725)
end

function T.nothing_without_gammas_panel()
	G.boot({ no_gamma = true })
	G.play(1000)
	H.eq(ammo_y(), 725)
	H.eq(G.states.m_ui_psy_bar_show, true)
	H.ok(not hud() or not line_shown())
	H.eq(#H.log, 0)
end

function T.the_panel_as_text_is_left_alone()
	G.boot({ text_mode = true })
	hurt()
	H.ok(not hud() or not line_shown())
	H.eq(ammo_y(), 725)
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
	H.eq(E.visible(hud().stamina.back), false)
end

function T.an_error_gives_gammas_panel_back()
	G.boot()
	G.body.maxhp = nil
	G.play(1000)
	H.eq(#H.log, 1, "logged once")
	H.ok(H.log_contains("!BMC"))
	H.eq(G.statics.body_health_system.shown, true)
	H.eq(ammo_y(), 725)
	H.eq(line_shown(), false)
end

function T.a_new_level_gets_a_new_line()
	G.boot()
	hurt()
	local old = hud()
	G.leave_level()
	H.eq(hud(), nil)
	H.eq(G.rendered[old], nil)
	G.enter_level()
	G.play(200)
	H.ok(hud() and hud() ~= old)
	H.eq(line_shown(), true)
	H.ok(ammo_y() > 768, "the level's new windows")
	G.options({ health = false })
	H.eq(ammo_y(), 725)
end

return T
