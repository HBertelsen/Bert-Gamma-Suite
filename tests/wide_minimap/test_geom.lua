-- Wide Minimap: bwm_geom.layout turns options and the screen size into the values the engine
-- reads. The checks go back to pixels with the engine's own maths (xray-monolith UIZoneMap.cpp):
-- level_frame centre px = (x * 0.75 * W, y * H), size px = (width * H, height * H) with
-- ratio_mode 1 and rounded 0; background = square of side height * H centred on the map; its
-- children sit at (x, y) * that side from its top left; child sizes are UI units (1024 x 768).
local H = require("harness")
local T = {}

local SIZES = { clock = { w = 39, h = 16 }, counter = { w = 18, h = 17 } }

local function opts(over)
	local o = {}
	for k, v in pairs(bwm_geom.DEFAULTS) do o[k] = v end
	for k, v in pairs(over or {}) do o[k] = v end
	return o
end

-- the map rectangle and its children in pixels
local function px(L, W, Hs)
	local cx, cy = L.frame.x * 0.75 * W, L.frame.y * Hs
	local w, h = L.frame.w * Hs, L.frame.h * Hs
	local side = L.bg * Hs
	local bx, by = cx - side / 2, cy - side / 2
	local function child(c) return bx + c.x * side, by + c.y * side end
	local r = { left = cx - w / 2, right = cx + w / 2, top = cy - h / 2, bottom = cy + h / 2, w = w, h = h, cx = cx, cy = cy }
	r.compass = { child(L.compass) }
	r.compass.w, r.compass.h = L.compass.w * W / 1024, L.compass.h * Hs / 768
	r.clock = { child(L.clock) }
	r.counter = { child(L.counter) }
	return r
end

local function near(a, b, msg, tol)
	if math.abs(a - b) > (tol or 0.5) then error((msg or "") .. ": expected " .. b .. " got " .. a, 2) end
end

local function on_screen(r, W, Hs, m)
	H.ok(r.left >= m - 0.5 and r.right <= W - m + 0.5 and r.top >= m - 0.5 and r.bottom <= Hs - m + 0.5,
		string.format("rect %.1f,%.1f-%.1f,%.1f off a %dx%d screen", r.left, r.top, r.right, r.bottom, W, Hs))
end

function T.default_1080p_is_a_bigger_rectangle_bottom_right()
	local r = px(bwm_geom.layout(opts(), 1920, 1080, SIZES), 1920, 1080)
	near(r.w, bwm_geom.DEFAULTS.width / 100 * 1920, "width")
	near(r.h, bwm_geom.DEFAULTS.height / 100 * 1080, "height")
	near(r.right, 1920 - 21.6, "right edge")
	near(r.bottom, 1080 - 21.6, "bottom edge")
	H.ok(r.w > r.h, "a rectangle, wider than tall")
end

-- The engine zooms the map with its width (UIZoneMap.cpp: zoom = width / 100), so the
-- distance shown east-west is fixed and the distance ahead grows with height / width.
-- G.A.M.M.A.'s round map is square: the default must show at least ~as much ahead at 16:9.
function T.default_shows_as_much_ahead_as_gammas_round_map()
	local r = px(bwm_geom.layout(opts(), 1920, 1080, SIZES), 1920, 1080)
	H.ok(r.h / r.w >= 0.74, string.format("height/width %.3f at 16:9", r.h / r.w))
	H.ok(r.w > r.h, "still a rectangle, wider than tall")
end

function T.fits_4_3_and_21_9()
	for _, s in ipairs({ { 1024, 768 }, { 3440, 1440 }, { 1280, 720 } }) do
		local r = px(bwm_geom.layout(opts(), s[1], s[2], SIZES), s[1], s[2])
		on_screen(r, s[1], s[2], 0.02 * s[2])
		near(r.bottom, s[2] - 0.02 * s[2], "bottom edge " .. s[1])
		near(r.w, 0.22 * s[1], "width " .. s[1])
	end
end

function T.positions_left_center_right()
	local l = px(bwm_geom.layout(opts({ position = "left" }), 1920, 1080, SIZES), 1920, 1080)
	near(l.left, 21.6, "left edge")
	local c = px(bwm_geom.layout(opts({ position = "center" }), 1920, 1080, SIZES), 1920, 1080)
	near(c.cx, 960, "centre")
	near(c.bottom, 1080 - 21.6, "centre bottom")
end

function T.max_size_center_fits()
	local o = opts({ width = 45, height = 45, position = "center" })
	local r = px(bwm_geom.layout(o, 1280, 720, SIZES), 1280, 720)
	on_screen(r, 1280, 720, 0.02 * 720)
end

function T.out_of_range_options_are_clamped()
	local r = px(bwm_geom.layout(opts({ width = 90, height = 2 }), 1920, 1080, SIZES), 1920, 1080)
	near(r.w, 0.45 * 1920, "width clamped to 45 %")
	near(r.h, 0.10 * 1080, "height clamped to 10 %")
end

function T.opacity_to_alpha()
	H.eq(bwm_geom.layout(opts({ opacity = 80 }), 1920, 1080, SIZES).a, 204)
	H.eq(bwm_geom.layout(opts({ opacity = 20 }), 1920, 1080, SIZES).a, 51)
	H.eq(bwm_geom.layout(opts({ opacity = 100 }), 1920, 1080, SIZES).a, 255)
end

function T.rotate_follows_north_up()
	H.eq(bwm_geom.layout(opts({ north_up = false }), 1920, 1080, SIZES).rotate, 1)
	H.eq(bwm_geom.layout(opts({ north_up = true }), 1920, 1080, SIZES).rotate, 0)
end

function T.children_inside_the_map()
	for _, s in ipairs({ { 1920, 1080 }, { 1024, 768 }, { 3440, 1440 } }) do
		local W, Hs = s[1], s[2]
		local r = px(bwm_geom.layout(opts(), W, Hs, SIZES), W, Hs)
		local function inside(p, name)
			H.ok(p[1] > r.left and p[1] < r.right and p[2] > r.top and p[2] < r.bottom, name .. " inside at " .. W)
		end
		inside(r.compass, "compass"); inside(r.clock, "clock"); inside(r.counter, "counter")
		H.ok(r.compass[1] < r.cx and r.compass[2] < r.cy, "compass top left")
		H.ok(r.clock[1] > r.cx and r.clock[2] < r.cy, "clock top right")
		H.ok(r.counter[1] < r.cx and r.counter[2] > r.cy, "counter bottom left")
		near(r.compass.w, 0.037 * Hs, "compass size", 0.6)
		near(r.compass.h, 0.037 * Hs, "compass square", 0.6)
	end
end

function T.compass_off_has_no_size()
	local L = bwm_geom.layout(opts({ compass = false }), 1920, 1080, SIZES)
	H.eq(L.compass.w, 0)
	H.eq(L.compass.h, 0)
end

return T
