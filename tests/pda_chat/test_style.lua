-- Modern PDA Chat: the numbers (bpc_style)
local H = require("harness")
local T = {}

function T.defaults_on_4_3()
	local L = bpc_style.layout({})
	H.eq(L.sx, 1)
	H.eq(L.icon.h, 22)
	H.eq(L.icon.w, 37, "49:29 kept")
	H.eq(L.icon.x, 7, "padding plus the accent bar")
	H.eq(L.caption.x, 7 + 37 + 6)
	H.eq(L.msg.x, L.caption.x)
	H.eq(L.msg.w, 420)
	H.eq(L.msg.y, 5 + 13 + 1, "one line under the header")
	H.eq(L.panel_w, L.msg.x + 420 + 5)
	H.eq(L.list_w, L.panel_w)
	H.eq(L.font, "arial_14")
	H.ok(L.panel_w < 800 * 0.65, "clearly narrower than the game's 800")
end

function T.widescreen_keeps_shapes_and_pixel_widths()
	local L = bpc_style.layout({}, true)
	H.eq(L.sx, 0.75)
	H.eq(L.icon.w, 28)
	H.eq(L.icon.h, 22)
	H.eq(L.msg.w, 315)
	-- the same column in pixels: 420 units at 1440x1080 and 315 units at 1920x1080
	H.eq(420 * 1440 / 1024, 315 * 1920 / 1024)
	local L21 = bpc_style.layout({}, 0.5625)
	H.eq(L21.icon.w, 21)
	H.eq(bpc_style.layout({}, 2).sx, 1, "nonsense scale falls back to 1")
	H.eq(bpc_style.layout({}, "x").sx, 1)
end

function T.options()
	H.eq(bpc_style.layout({ width = "compact" }).msg.w, 340)
	H.eq(bpc_style.layout({ width = "wide" }).msg.w, 520)
	H.eq(bpc_style.layout({ width = "huge" }).msg.w, 420, "unknown width is normal")
	local small = bpc_style.layout({ icons = "small" })
	H.eq(small.icon.h, 16)
	local off = bpc_style.layout({ icons = "off" })
	H.eq(off.icon.shown, false)
	H.eq(off.icon.w, 0, "nothing left to draw")
	H.eq(off.icon.h, 0)
	H.eq(bpc_style.log_layout({}, { icons = "off" }).image.w, 0)
	H.eq(off.caption.x, off.icon.x, "text starts where the icon would")
	H.ok(off.panel_w < bpc_style.layout({}).panel_w)
	local old = bpc_style.layout({ font = false })
	H.eq(old.font, "letterica16")
	H.eq(old.msg.y, 5 + 15 + 1)
end

function T.colours_and_textures()
	H.eq(bpc_style.accent("teal")[2], 112)
	H.eq(bpc_style.accent("nope"), bpc_style.ACCENTS.amber)
	H.eq(bpc_style.panel_texture("off"), nil)
	H.eq(bpc_style.panel_texture("dark"), "ui\\bpc_panel_dark")
	H.eq(bpc_style.panel_texture("weird"), "ui\\bpc_panel_light")
	for _, c in pairs(bpc_style.ACCENTS) do H.eq(#c, 4) end
end

function T.pda_log_layout()
	local orig = { image = { x = 0, y = 2, w = 39, h = 29 }, date = { x = 44, y = 1, w = 80, h = 14 },
		caption = { x = 124, y = 1, w = 600, h = 14 }, text = { x = 44, y = 16, w = 676, h = 14 } }
	local L = bpc_style.log_layout(orig, {}, true)
	H.eq(L.image.w, 28)
	H.eq(L.image.h, 22)
	H.eq(L.date.x, 28 + 5)
	H.eq(L.text.x, 33)
	H.eq(L.text.w, 676 + 11, "the room the smaller picture leaves")
	H.eq(L.caption_dx, -11)
	H.eq(L.text.y, 1 + 13 + 1)
end

return T
