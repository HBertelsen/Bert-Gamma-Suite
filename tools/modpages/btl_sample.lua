-- Real layout for the Task List mod page: btl_core with the default options on a
-- 1280 x 720 screen, above Wide Minimap at its defaults, turned into pixels.
-- Usage: luajit tools/modpages/btl_sample.lua > tools/modpages/btl_sample.json
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../../tests/lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("task_list", "wide_minimap")
H.install_base()
local W, Hs = 1280, 720
local o = btl_core.DEFAULTS
local size = btl_core.SIZES[o.size]
local lines = btl_core.pick({
	{ title = "Kill the bandit leader", priority = 0 },
	{ title = "Find the stash in the Garbage", active = true },
	{ title = "Bring 3 mutant parts to Sidorovich", priority = 0 },
}, o)
local rect = btl_core.map_rect(W, Hs, bwm_geom, bwm_geom.DEFAULTS)
local p = btl_core.place(rect, W, Hs, #lines, size.h)
local function r(v) return math.floor(v * 10 + 0.5) / 10 end
local sx, sy = W / 1024, Hs / 768
local out = {}
for i, l in ipairs(lines) do
	out[i] = string.format('{"text":"%s","active":%s,"y":%s,"alpha":%d}',
		l.text, tostring(l.active), r(p.y[i] * sy), btl_core.alpha(o, l.active))
end
print(string.format('{"screen":[%d,%d],"x":%s,"w":%s,"line_h":%s,"map_top":%s,"lines":[%s]}',
	W, Hs, r(p.x * sx), r(p.w * sx), r(size.h * sy), r(rect.y), table.concat(out, ",")))
