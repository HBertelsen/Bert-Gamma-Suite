-- Real output for the Invictus Practice mod page: runs the addon in its test engine
-- (tests/invictus_practice/bip_engine.lua) through 14 quickloads and 3 deaths, opens the
-- inventory with G.A.M.M.A.'s player panel and records the rows the addon put there.
-- Usage: luajit tools/modpages/bip_sample.lua > tools/modpages/bip_sample.json
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../../tests/invictus_practice/?.lua;" .. this_dir .. "/../../tests/lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("invictus_practice")
H.install_base()
local E = require("bip_engine")

E.install()
E.install_ui()
local gui = E.gamma_gui()
rawset(_G, "ui_inventory", { GUI = gui })
E.new_game()
local m = E.save()
for _ = 1, 14 do E.load(m) end
for _ = 1, 3 do E.die() end
E.fire("GUI_on_show", "UIInventory", "ui_inventory")

local function q(s) return '"' .. tostring(s):gsub('[%c"\\]', "") .. '"' end
local function box(w) return string.format('{"x":%d,"y":%d,"w":%d,"h":%d}', w.x, w.y, w.w, w.h) end

local rows = {}
for _, r in ipairs(bip_invictus_practice.rows_for(gui)) do
	rows[#rows + 1] = string.format('{"label":%s,"value":%s,"lbox":%s,"vbox":%s}',
		q(r.label:GetText()), q(r.value:GetText()), box(r.label), box(r.value))
end
local panel = {}
for _, k in ipairs({ "player_dialog", "player_name", "player_community", "player_rank", "player_money" }) do
	panel[#panel + 1] = q(k) .. ":" .. box(gui[k])
end
print(string.format('{"rows":[%s],"panel":{%s}}', table.concat(rows, ","), table.concat(panel, ",")))
