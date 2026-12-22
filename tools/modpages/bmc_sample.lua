-- Real output for the Minimal Chat mod page: runs the addon in its test engine
-- (tests/minimal_chat/bmc_engine.lua) through four messages and a
-- few wounds, a finished task and reputation, and records what it made of them and where it put them. Usage: luajit tools/modpages/bmc_sample.lua > tools/modpages/bmc_sample.json
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../../tests/minimal_chat/?.lua;" .. this_dir .. "/../../tests/lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("minimal_chat")
H.install_base()
local E = require("bmc_engine")
local G = require("gamma_hud")
-- about the size of the page's stand-in font at 1080p
E.FONTS = { letterica16 = { w = 4.4, h = 13.5 }, letterica18 = { w = 5.1, h = 15.6 }, letterica25 = { w = 7, h = 21 } }

G.boot({ rep = 610, tasks = { stash = { title = "Clear the bandit camp", goal = 1, giver = "Wolf" } } })
E.receive("Message", "%c[default]An emission is coming. Find cover.", "14:29")
E.receive("Wolf, Rookie Village", "%c[default]Bandits by the old mill. Stay off the road if you are heading north, they have a sniper on the roof.", "14:31")
E.receive("Item received:", "Medkit x2", "14:31")
E.receive("New task", "Bring back the lost tools.", "14:32")
for part, left in pairs({ torso = 7, leftarm = 4, leftleg = 1 }) do G.body.health[part] = left end
db.actor.health, db.actor.power, db.actor.radiation = 0.74, 0.62, 0.12
G.play(4000)
G.stage("stash", 1)
G.rep = 635
G.play(1600)
assert(#E.items == 4 and #H.log == 0, table.concat(H.log, "\n"))

local function q(s) return '"' .. tostring(s):gsub('[%c"\\]', "") .. '"' end
local function rgb(w) return q((w.color:gsub("^%d+,", ""))) end
local out = {}
for _, it in ipairs(E.items) do
	out[#out + 1] = string.format('{"sender":%s,"clock":%s,"text":%s,"top":%.1f,"lines":%d,"colors":[%s,%s,%s]}',
		q(it.caption.text), q(it.time.text), q(it.msg.text), G.on_screen_y(it.top + it.caption.pos.y), #it.msg:Lines(),
		rgb(it.caption), rgb(it.time), rgb(it.msg))
end
local hud, cells = ui_bmc_health.HUD, {}
local function win(w) return string.format('"x":%.1f,"y":%.1f,"w":%.1f,"h":%.1f', w.pos.x, w.pos.y, w.w, w.h) end
local function bar(b)
	return string.format('{%s,"fill":%.1f,"color":%s}', win(b.back), b.fill.w, rgb(b.fill))
end
for _, key in ipairs(bmc_health.PARTS) do
	local c = hud.cells[key]
	cells[#cells + 1] = string.format('{"bar":%s,"name":{"text":%s,"shown":%s,"color":%s,%s}}',
		bar(c), q(c.label.text), tostring(E.visible(c.label)), rgb(c.label), win(c.label))
end
local rows = {}
for i, r in ipairs(ui_bmc_rep.HUD.rows) do
	local function text(w) return string.format('{"text":%s,"color":%s,%s}', q(w.text), rgb(w), win(w)) end
	rows[i] = string.format('{"name":%s,"goal":%s,"bar":%s,', text(r.name), text(r.goal), bar(r))
		.. (E.visible(r.tick) and string.format('"tick":{%s,"color":%s}}', win(r.tick), rgb(r.tick))
			or string.format('"delta":%s,"change":{%s,"color":%s}}', text(r.delta), win(r.temp), rgb(r.temp)))
end
assert(#rows == 2)
local ix, iy, ih = G.first_icon()
local health = string.format('"health":%s,\n"stamina":%s,\n"parts":[\n%s\n],\n"rows":[\n%s\n],\n"icon":{"x":%.1f,"y":%.1f,"w":%.1f,"h":%.1f}',
	bar(hud.health), bar(hud.stamina), table.concat(cells, ",\n"), table.concat(rows, ",\n"),
	ix, iy, actor_status.HUD.slot[1].icon_s.w, ih)
print(string.format('{"x":%d,"width":%d,"line":%.1f,"gap":%d,"messages":[\n%s\n],\n%s}',
	E.list.pos.x, E.items[1].item.w, E.FONTS.letterica18.h, bmc_chat.GAP, table.concat(out, ",\n"), health))
