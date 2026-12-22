-- Real output for the Minimal Chat mod page: runs the addon in its test engine
-- (tests/minimal_chat/bmc_engine.lua) through four messages and records what it made of them and
-- where it put them. Usage: luajit tools/modpages/bmc_sample.lua > tools/modpages/bmc_sample.json
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../../tests/minimal_chat/?.lua;" .. this_dir .. "/../../tests/lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("minimal_chat")
H.install_base()
local E = require("bmc_engine")
-- about the size of the page's stand-in font at 1080p
E.FONTS = { letterica16 = { w = 4.4, h = 13.5 }, letterica18 = { w = 5.1, h = 15.6 }, letterica25 = { w = 7, h = 21 } }

E.boot()
E.receive("Message", "%c[default]An emission is coming. Find cover.", "14:29")
E.receive("Wolf, Rookie Village", "%c[default]Bandits by the old mill. Stay off the road if you are heading north, they have a sniper on the roof.", "14:31")
E.receive("Item received:", "Medkit x2", "14:31")
E.receive("New task", "Bring back the lost tools.", "14:32")
assert(#E.items == 4 and #H.log == 0, table.concat(H.log, "\n"))

local function q(s) return '"' .. tostring(s):gsub('[%c"\\]', "") .. '"' end
local function rgb(w) return q((w.color:gsub("^%d+,", ""))) end
local out = {}
for _, it in ipairs(E.items) do
	out[#out + 1] = string.format('{"sender":%s,"clock":%s,"text":%s,"top":%.1f,"lines":%d,"colors":[%s,%s,%s]}',
		q(it.caption.text), q(it.time.text), q(it.msg.text), it.top + it.caption.pos.y, #it.msg:Lines(),
		rgb(it.caption), rgb(it.time), rgb(it.msg))
end
print(string.format('{"x":%d,"width":%d,"line":%.1f,"gap":%d,"messages":[\n%s\n]}',
	E.list.pos.x, E.items[1].item.w, E.FONTS.letterica18.h, bmc_chat.GAP, table.concat(out, ",\n")))
