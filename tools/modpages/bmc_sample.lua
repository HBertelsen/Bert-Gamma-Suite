-- Real output for the Minimal Chat mod page: runs the addon in its test engine
-- (tests/minimal_chat/bmc_engine.lua) through four messages and a
-- few wounds, and records what it made of them and where it put them. Usage: luajit tools/modpages/bmc_sample.lua > tools/modpages/bmc_sample.json
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../../tests/minimal_chat/?.lua;" .. this_dir .. "/../../tests/lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("minimal_chat")
H.install_base()
local E = require("bmc_engine")
local G = require("gamma_hud")
-- about the size of the page's stand-in font at 1080p
E.FONTS = { letterica16 = { w = 4.4, h = 13.5 }, letterica18 = { w = 5.1, h = 15.6 }, letterica25 = { w = 7, h = 21 } }

G.boot()
E.receive("Message", "%c[default]An emission is coming. Find cover.", "14:29")
E.receive("Wolf, Rookie Village", "%c[default]Bandits by the old mill. Stay off the road if you are heading north, they have a sniper on the roof.", "14:31")
E.receive("Item received:", "Medkit x2", "14:31")
E.receive("New task", "Bring back the lost tools.", "14:32")
for part, left in pairs({ torso = 7, leftarm = 4, leftleg = 1 }) do G.body.health[part] = left end
db.actor.health, db.actor.power, db.actor.radiation = 0.82, 0.62, 0.12
G.play(4000)
assert(#E.items == 4 and #H.log == 0, table.concat(H.log, "\n"))

local function q(s) return '"' .. tostring(s):gsub('[%c"\\]', "") .. '"' end
local function rgb(w) return q((w.color:gsub("^%d+,", ""))) end
local out = {}
for _, it in ipairs(E.items) do
	out[#out + 1] = string.format('{"sender":%s,"clock":%s,"text":%s,"top":%.1f,"lines":%d,"colors":[%s,%s,%s]}',
		q(it.caption.text), q(it.time.text), q(it.msg.text), it.top + it.caption.pos.y, #it.msg:Lines(),
		rgb(it.caption), rgb(it.time), rgb(it.msg))
end
local hud, cells = ui_bmc_health.HUD, {}
local function win(w) return string.format('"x":%.1f,"y":%.1f,"w":%.1f,"h":%.1f', w.pos.x, w.pos.y, w.w, w.h) end
for _, key in ipairs(ui_bmc_health.CELLS) do
	local c = hud.cells[key]
	cells[#cells + 1] = string.format('{"text":%s,"color":%s,%s,"bar":{%s},"fill":%.1f}',
		q(c.label.text), rgb(c.label), win(c.label), win(c.back), c.fill.w)
end
local health = string.format('"cells":[\n%s\n],"rad":{"text":%s,"color":%s,%s},"stamina":{%s,"full":%.1f,"color":%s},"mode":{%s},"ammo":{%s}',
	table.concat(cells, ",\n"), q(hud.rad.text), rgb(hud.rad), win(hud.rad), win(hud.stamina), hud.stamina_back.w, rgb(hud.stamina),
	win(G.states.m_fire_mode), win(G.states.m_ui_weapon_cur_ammo))
print(string.format('{"x":%d,"width":%d,"line":%.1f,"gap":%d,"messages":[\n%s\n],\n%s}',
	E.list.pos.x, E.items[1].item.w, E.FONTS.letterica18.h, bmc_chat.GAP, table.concat(out, ",\n"), health))
