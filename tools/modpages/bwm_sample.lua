-- Real geometry for the Wide Minimap mod page: bwm_geom.layout with the default options on a
-- 1280 x 720 screen, turned into pixels with the engine's maths (see bwm_geom.script).
-- Usage: luajit tools/modpages/bwm_sample.lua > tools/modpages/bwm_sample.json
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../../tests/lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("wide_minimap")
H.install_base()
local W, Hs = 1280, 720
local L = bwm_geom.layout(bwm_geom.DEFAULTS, W, Hs, { clock = { w = 39, h = 16 }, counter = { w = 18, h = 17 } })
local cx, cy = L.frame.x * 0.75 * W, L.frame.y * Hs
local w, h = L.frame.w * Hs, L.frame.h * Hs
local side = L.bg * Hs
local bx, by = cx - side / 2, cy - side / 2
local function r(v) return math.floor(v * 10 + 0.5) / 10 end
print(string.format('{"screen":[%d,%d],"map":{"x":%s,"y":%s,"w":%s,"h":%s},"alpha":%d,"compass":{"x":%s,"y":%s,"s":%s},"clock":{"x":%s,"y":%s}}',
	W, Hs, r(cx - w / 2), r(cy - h / 2), r(w), r(h), L.a,
	r(bx + L.compass.x * side), r(by + L.compass.y * side), r(L.compass.w * W / 1024),
	r(bx + L.clock.x * side), r(by + L.clock.y * side)))
