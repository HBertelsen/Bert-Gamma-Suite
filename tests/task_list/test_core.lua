-- Task List: which lines, in which order, cut to width, and where
local H = require("harness")
local T = {}

function T.setup()
	_G.ui_mcm = nil
end

function T.active_first_then_priority_then_title()
	local l = btl_core.pick({
		{ title = "b", priority = 1 }, { title = "A", priority = 1 },
		{ title = "c", priority = 5 }, { title = "z", priority = 0, active = true },
	}, { lines = 8 })
	H.eq(#l, 4); H.eq(l[1].text, "z"); H.ok(l[1].active)
	H.eq(l[2].text, "c"); H.eq(l[3].text, "A"); H.eq(l[4].text, "b")
end

function T.lines_are_capped_and_clamped()
	local t = {}
	for i = 1, 12 do t[i] = { title = "t" .. i, priority = 0 } end
	H.eq(#btl_core.pick(t, { lines = 3 }), 3)
	H.eq(#btl_core.pick(t, { lines = 99 }), 8)
	H.eq(#btl_core.pick(t, { lines = 0 }), 1)
end

function T.only_active_with_no_active_task_shows_nothing()
	H.eq(#btl_core.pick({ { title = "a", priority = 0 } }, { lines = 4, only_active = true }), 0)
end

function T.titles_are_cleaned()
	H.eq(btl_core.clean("%c[d_red]Kill  the\\nleader%c[default] "), "Kill the leader")
	H.eq(btl_core.clean("Find\nthe stash"), "Find the stash")
	H.eq(#btl_core.pick({ { title = "  ", priority = 0 } }, { lines = 4 }), 0)
end

function T.long_titles_are_cut_with_three_dots()
	local m = function(s) return #s * 10 end
	H.eq(btl_core.fit("short", 100, m), "short")
	H.eq(btl_core.fit("Bring three mutant parts", 100, m), "Bring t...")
	H.eq(btl_core.fit("Bring", 20, m), "...")
end

function T.sits_on_the_wide_minimap()
	local bo = bwm_mcm.opts()
	local r = btl_core.map_rect(1920, 1080, bwm_geom, bo)
	H.ok(math.abs(r.x - (1920 - 0.02 * 1080 - 0.22 * 1920)) < 0.5, "left edge " .. r.x)
	H.ok(math.abs(r.y - (1080 - 0.02 * 1080 - 0.29 * 1080)) < 0.5, "top " .. r.y)
	bo.position = "left"
	H.ok(math.abs(btl_core.map_rect(1920, 1080, bwm_geom, bo).x - 0.02 * 1080) < 0.5, "follows left")
end

function T.minimap_off_or_missing_uses_the_fallback()
	local bo = bwm_mcm.opts(); bo.enabled = false; bo.position = "left"
	local a = btl_core.map_rect(1920, 1080, bwm_geom, bo)
	local b = btl_core.map_rect(1920, 1080, nil, nil)
	H.eq(a.x, b.x); H.eq(a.y, b.y)
	H.ok(math.abs(b.x + b.w - (1920 - 0.02 * 1080)) < 0.5, "right edge")
end

function T.lines_stack_up_from_just_above_the_map()
	local p = btl_core.place({ x = 960, y = 540, w = 480, h = 300 }, 1920, 1080, 2, 20)
	H.eq(p.x, 512); H.eq(p.w, 256)
	local bottom = (540 - 0.006 * 1080) * 768 / 1080
	H.ok(math.abs(p.y[2] - (bottom - 20)) < 1e-6 and math.abs(p.y[1] - (bottom - 40)) < 1e-6)
end

function T.other_lines_are_dimmer()
	H.eq(btl_core.alpha({ opacity = 80 }, true), 204)
	H.eq(btl_core.alpha({ opacity = 80 }, false), math.floor(204 * 0.55 + 0.5))
end

return T
