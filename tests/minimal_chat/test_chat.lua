-- Minimal Chat: every message as grey text in the lower left corner (bmc_chat)
local H = require("harness")
local E = require("bmc_engine")
local T = {}

local LONG = string.rep("Bandits by the old mill. ", 8)
local L16, L18 = E.FONTS.letterica16, E.FONTS.letterica18

function T.picture_is_hidden()
	E.boot()
	local m = E.receive("Wolf", "Hi")
	H.eq(m.icon.shown, false)
	H.eq(m.caption.shown, true)
	H.eq(m.msg.shown, true)
	H.eq(m.time.shown, true)
end

function T.sender_on_its_own_line_and_the_text_under()
	E.boot()
	local m = E.receive("Item received:", "Medkit x2")
	H.eq(m.caption.text, "Item received")
	H.eq(m.msg.text, "Medkit x2")
	H.eq(m.caption.pos.x, 0, "at the left edge, where the picture was")
	H.eq(m.msg.pos.x, 0)
	H.eq(m.msg.pos.y, m.caption.pos.y + L18.h)
end

function T.font_and_grey_of_the_run_timer()
	H.add_mod("invictus_practice")
	E.boot()
	local m = E.receive("Wolf", "Hi")
	-- what the timer uses on its defaults, read from its source: the script itself needs a HUD
	local f = assert(io.open(H.REPO .. "/mods/invictus_practice/gamedata/scripts/ui_bip_timer.script"))
	local src = f:read("*a")
	f:close()
	local font = src:match('medium = { font = "([%w_]+)"')
	local r, g, b = src:match("grey = { %d+, (%d+), (%d+), (%d+) }")
	H.eq(bip_mcm.DEFAULTS.timer_size, "medium")
	H.eq(bip_mcm.DEFAULTS.timer_color, "grey")
	H.eq(m.msg.font, _G[font]())
	H.eq(m.msg.color, r .. "," .. g .. "," .. b)
	H.eq(m.caption.font, m.msg.font)
	H.eq(m.caption.color, "238,238,232", "the sender is a little lighter")
end

function T.clock_right_after_the_sender()
	E.boot()
	local m = E.receive("Wolf", "Hi", "14:32")
	H.eq(m.time.text, "14:32")
	H.eq(m.time.font, "letterica16", "one size smaller")
	H.eq(m.time.color, "160,160,155", "and darker")
	H.eq(m.time.pos.x, 4 * L18.w + bmc_chat.GAP)
	H.ok(math.abs((m.time.pos.y + 0.8 * L16.h) - (m.caption.pos.y + 0.8 * L18.h)) < 0.01, "on the same foot line")
end

function T.clock_off()
	E.boot({ mcm = { time = false } })
	local m = E.receive("Wolf", "Hi")
	H.eq(m.time.shown, false)
	H.eq(m.caption.shown, true)
end

function T.long_sender_is_shortened_before_the_clock()
	E.boot()
	local m = E.receive(string.rep("Wolf ", 20), "Hi")
	H.eq(m.caption.text:sub(-2), "..")
	H.ok(m.caption.text:find("^Wolf Wolf"), m.caption.text)
	H.ok(m.time.pos.x + m.time.w <= 270, "the clock is inside the width")
	H.eq(m.time.pos.x, m.caption.w + bmc_chat.GAP)
	E.mcm.time = false
	m = E.receive(string.rep("Wolf ", 20), "Hi")
	H.ok(m.caption.w <= 270 and m.caption.w > 240, "without a clock the sender has the whole width")
end

function T.no_sender()
	E.boot()
	local m = E.receive("", "Hi")
	H.eq(m.caption.shown, false)
	H.eq(m.time.pos.x, 0, "the clock stands first")
	H.eq(m.msg.pos.y, bmc_chat.TOP + L18.h)
	E.mcm.time = false
	m = E.receive("", "Hi")
	H.eq(m.msg.pos.y, bmc_chat.TOP, "no empty line")
	H.eq(m.item.h, bmc_chat.TOP + L18.h)
end

function T.no_text()
	E.boot()
	local m = E.receive("Stash found", "")
	H.eq(m.msg.shown, false)
	H.eq(m.item.h, bmc_chat.TOP + L18.h, "one line high")
end

function T.text_wraps_at_the_width()
	E.boot()
	local m = E.receive("Wolf", LONG)
	H.eq(m.msg.w, 270)
	H.eq(m.item.w, 270)
	local lines = #m.msg:Lines()
	H.ok(lines > 3)
	H.eq(m.item.h, bmc_chat.TOP + L18.h * (1 + lines), "as high as its lines")
	E.mcm.width = 400
	m = E.receive("Wolf", LONG)
	H.eq(m.msg.w, 400)
	H.ok(#m.msg:Lines() < lines)
end

function T.text_sizes()
	E.boot({ mcm = { size = "large" } })
	local m = E.receive("Wolf", "Hi")
	H.eq(m.msg.font, "letterica25")
	H.eq(m.time.font, "letterica18")
	E.mcm.size = "small"
	m = E.receive("Wolf", "Hi")
	H.eq(m.msg.font, "letterica16")
	H.eq(m.time.font, "letterica16", "the game has no smaller one")
end

function T.colours_go_or_stay()
	E.boot()
	local s = "Got %c[255,56,209,115]Medkit%c[default] x2"
	H.eq(E.receive("Wolf", s).msg.text, "Got Medkit x2")
	E.mcm.colors = true
	H.eq(E.receive("Wolf", s).msg.text, s)
end

function T.newest_at_the_bottom_above_the_ammo()
	E.boot()
	local a = E.receive("Wolf", "One")
	local b = E.receive("Wolf", "Two")
	H.eq(E.list.pos.x, 15)
	H.eq(b.bottom, 718, "the ammo starts at 725")
	H.ok(a.bottom < b.top, "older ones above")
end

function T.moved_by_the_options_but_kept_on_screen()
	E.boot({ mcm = { x = 30, y = -100 } })
	E.receive("Wolf", "Hi")
	H.eq(E.list.pos.x, 45)
	H.eq(E.list.pos.y + E.list.h, 618)
	E.mcm = { x = 2000, y = 2000 }
	E.receive("Wolf", "Hi")
	H.eq(E.list.pos.x, 1024 - 270)
	H.eq(E.list.pos.y + E.list.h, 768)
	E.mcm = { x = -2000, y = -2000 }
	local m = E.receive("Wolf", "Hi")
	H.eq(E.list.pos.x, 0)
	H.eq(E.list.pos.y, 0)
	H.ok(E.on_screen(m))
end

function T.long_message_grows_the_list()
	E.boot()
	local m = E.receive("Wolf", string.rep(LONG, 4))
	H.ok(m.item.h > 270, "higher than the game's list: " .. m.item.h)
	H.ok(E.on_screen(m), "the game would have removed it")
	H.eq(m.bottom, 718)
	H.ok(E.list.pos.y >= 0)
end

function T.list_does_not_shrink_under_a_visible_message()
	E.boot()
	local long = E.receive("Wolf", string.rep(LONG, 4))
	local h = E.list.h
	E.mcm.width = 200
	E.receive("Wolf", "Hi")
	H.eq(E.list.h, h)
	H.ok(E.list.w >= 270)
	H.eq(E.list.pos.y + E.list.h, 718)
	H.ok(long.item.w <= E.list.w)
end

function T.switched_off_puts_the_list_back()
	E.boot()
	E.receive("Wolf", string.rep(LONG, 4))
	E.mcm.enabled = false
	local m = E.receive("Wolf:", "Hi")
	H.eq(m.caption.text, "Wolf:", "the game's own look")
	H.eq(m.icon.shown, true)
	H.eq(m.msg.font, "letterica16")
	H.eq(E.list.pos.x, 15)
	H.eq(E.list.pos.y, 365)
	H.eq(E.list.w, 800)
	H.eq(E.list.h, 270)
	E.mcm.enabled = true
	H.eq(E.receive("Wolf", "Hi").bottom, 718, "and on again")
end

function T.switched_off_from_the_start_touches_nothing()
	E.boot({ mcm = { enabled = false } })
	E.receive("Wolf", "Hi")
	H.eq(E.list.pos.y, 365)
end

function T.new_level_starts_over()
	E.boot()
	E.receive("Wolf", string.rep(LONG, 4))
	E.new_level()
	E.receive("Wolf", "Hi")
	H.eq(E.list.h, 270, "the new list is as high as usual")
	E.mcm.enabled = false
	E.receive("Wolf", "Hi")
	H.eq(E.list.pos.y, 365)
	H.eq(E.list.h, 270)
end

function T.error_is_logged_and_the_next_message_works()
	E.boot()
	local m = E.receive("Wolf", "Hi", "14:31", { SetFont = true })
	H.ok(H.log_contains("!BMC"), "logged")
	H.ok(E.on_screen(m), "the message is still there")
	H.eq(E.receive("Wolf", "Hi").bottom, 718)
end

function T.the_same_error_is_logged_once()
	E.boot()
	for _ = 1, 3 do E.receive("Wolf", "Hi", "14:31", { SetFont = true }) end
	H.eq(#H.log, 1)
end

function T.exe_without_the_callback()
	E.boot({ no_callback = true })
	H.eq(E.callbacks.on_news_received, nil, "an unknown callback is an error in the game's log")
	local m = E.receive("Wolf:", "Hi")
	H.eq(m.caption.text, "Wolf:")
	H.eq(#H.log, 0)
end

return T
