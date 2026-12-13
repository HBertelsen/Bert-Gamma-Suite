-- Lightweight Loot Popups: the PDA chat mode in a fake engine.
local H = require("harness")
local E = require("llp_engine")
local T = {}

local DEB = 300 -- a little more than the flush debounce (250 ms)

function T.setup()
	E.install()
end

local function only_news()
	H.eq(#E.news, 1, "one PDA message")
	return E.news[1]
end

function T.pickup_becomes_one_message_like_the_games_item_message()
	E.start({ mode = "pda" })
	E.pickup("bandage")
	E.pickup("bandage")
	E.pickup("medkit")
	H.eq(#E.news, 0, "nothing before the debounce")
	E.advance(DEB)
	local n = only_news()
	H.eq(n.caption, "Item received:")
	H.eq(n.text, "Bandage x2, Medkit")
	H.eq(n.icon, "ui_inGame2_Predmet_poluchen")
	H.eq(n.delay, 0)
	H.eq(n.showtime, 5000)
	H.eq(E.rendered, 0, "the HUD popup is not used")
	H.eq(#E.sounds, 0, "silent by default, like the game's item message")
end

function T.loot_window_sends_one_message_after_it_closes()
	E.start({ mode = "pda" })
	E.open_loot_window()
	E.take("bandage")
	E.advance(1000)
	E.take("vodka")
	E.take("bandage")
	E.advance(5000)
	H.eq(#E.news, 0, "held while the window is open")
	E.close_loot_window()
	E.advance(DEB)
	H.eq(only_news().text, "Bandage x2, Vodka")
	E.advance(2000)
	H.eq(#E.news, 1, "sent once")
end

function T.any_menu_holds_the_message()
	E.start({ mode = "pda" })
	E.pickup("medkit")
	pda.dialog_closed = false -- a dialog opened right after the pickup
	E.advance(2000)
	H.eq(#E.news, 0)
	pda.dialog_closed = true
	E.advance(DEB)
	H.eq(only_news().text, "Medkit")
end

function T.waiting_never_creates_events_inside_the_event_queue()
	E.start({ mode = "pda" })
	E.open_loot_window()
	E.take("bandage")
	E.advance(3000)
	E.close_loot_window()
	E.advance(DEB)
	H.eq(#E.news, 1)
	H.eq(E.created_while_processing, 0)
end

function T.disassembly_group_has_its_own_line()
	E.start({ mode = "pda" })
	E.open_loot_window()
	-- the game's disassembly: parts list, then the news line, then the parts
	item_parts.create_disassemble_list({ "prt_i_resistors", "prt_i_transistors", "prt_i_transistors" })
	actor_menu.set_item_news(nil, "weapon", "st_dis_text_7", "Walkie-talkie")
	E.take("prt_i_resistors")
	E.take("prt_i_transistors")
	E.take("prt_i_transistors")
	E.take("bandage")
	E.close_loot_window()
	E.advance(DEB)
	H.eq(only_news().text, "Walkie-talkie - disassembled: Resistors, Transistors x2\\nBandage")
end

function T.sound_and_time_options()
	E.start({ mode = "pda", pda_sound = true, pda_duration = 8.5 })
	E.pickup("vodka")
	E.advance(DEB)
	H.eq(only_news().showtime, 8500)
	H.eq(#E.sounds, 1)
	H.eq(E.sounds[1], "pda_tips")
end

function T.quest_items_keep_the_games_own_message_in_pda_mode()
	E.start({ mode = "pda" })
	news_manager.relocate_item(db.actor, "in", "medkit", 2)
	news_manager.relocate_money(db.actor, "in", 500)
	H.eq(#E.quest_news, 2, "the game's own messages ran")
	E.advance(DEB)
	H.eq(#E.news, 0, "nothing extra from us")
end

function T.popup_mode_is_unchanged()
	E.start({})
	E.pickup("bandage")
	E.advance(DEB)
	H.eq(#E.news, 0, "no PDA message")
	H.eq(E.rendered, 1, "the HUD popup is shown")
	news_manager.relocate_item(db.actor, "in", "medkit", 1)
	H.eq(#E.quest_news, 0, "quest items still go to the popup")
end

function T.disabled_sends_nothing()
	E.start({ mode = "pda", enabled = false })
	E.pickup("bandage")
	E.advance(DEB)
	H.eq(#E.news, 0)
end

function T.preview_waits_for_the_menu_to_close()
	E.start({})
	E.ui_open = true -- MCM is open
	E.mcm["llp_loot_popups/mode"] = "pda"
	E.callbacks.on_option_change()
	E.advance(2000)
	H.eq(#E.news, 0, "held while MCM is open")
	E.ui_open = false
	E.advance(DEB)
	H.eq(only_news().text, "Loot popup preview\\nBandage x3, Medkit")
end

function T.switching_back_to_popup_shows_a_waiting_message()
	E.start({ mode = "pda" })
	E.open_loot_window()
	E.take("vodka")
	E.advance(1000)
	E.mcm["llp_loot_popups/mode"] = "popup"
	llp_loot_popups.load_options()
	E.close_loot_window()
	E.advance(DEB)
	H.eq(#E.news, 0)
	H.eq(E.rendered, 1, "shown in the popup instead")
end

function T.level_change_drops_a_waiting_message()
	E.start({ mode = "pda" })
	E.open_loot_window()
	E.take("vodka")
	E.advance(1000)
	E.callbacks.actor_on_net_destroy()
	E.callbacks.actor_on_first_update()
	E.close_loot_window()
	E.advance(llp_core.LOAD_GUARD_MS + DEB)
	H.eq(#E.news, 0)
end

return T
