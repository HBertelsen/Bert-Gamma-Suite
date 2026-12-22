-- Real output for the Invictus Practice mod page: runs the addon in its test engine
-- (tests/invictus_practice/bip_engine.lua) through some hours with 14 quickloads and 3 deaths,
-- then records the clock on the HUD, the page in the PDA and the rows in G.A.M.M.A.'s inventory.
-- Usage: luajit tools/modpages/bip_sample.lua > tools/modpages/bip_sample.json
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../../tests/invictus_practice/?.lua;" .. this_dir .. "/../../tests/lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("invictus_practice")
H.install_base()
local E = require("bip_engine")

E.install()
local gui = E.gamma_gui()
rawset(_G, "ui_inventory", { GUI = gui })
E.new_game()
E.play(21012000, 4000)
local m = E.save()
for i = 1, 17 do
	E.play(i == 17 and 745000 or 720000, 5000)
	if i > 14 then E.die() end
	E.load(m)
end
E.play(200)
E.fire("GUI_on_show", "UIInventory", "ui_inventory")

local function q(s) return '"' .. tostring(s):gsub('[%c"\\]', "") .. '"' end
local function box(w) return string.format('{"x":%d,"y":%d,"w":%d,"h":%d}', w.x, w.y, w.w, w.h) end

local function rows_of(list)
	local rows = {}
	for _, r in ipairs(list) do
		rows[#rows + 1] = string.format('{"label":%s,"value":%s,"lbox":%s,"vbox":%s}',
			q(r.label:GetText()), q(r.value:GetText()), box(r.label), box(r.value))
	end
	return table.concat(rows, ",")
end
local panel = {}
for _, k in ipairs({ "player_dialog", "player_name", "player_community", "player_rank", "player_money" }) do
	panel[#panel + 1] = q(k) .. ":" .. box(gui[k])
end
local function cells_of(list)
	local cells = {}
	for _, r in ipairs(list) do
		cells[#cells + 1] = string.format('{"box":%s,"label":%s,"value":%s,"lbox":%s,"vbox":%s}',
			box(r.cell), q(r.label:GetText()), q(r.value:GetText()), box(r.label), box(r.value))
	end
	return table.concat(cells, ",")
end
local function lines_of(path)
	local lines = {}
	for _, l in ipairs(E.lines(path)) do lines[#lines + 1] = box(l) end
	return table.concat(lines, ",")
end
local clock = ui_bip_timer.HUD.clock
local page = E.open_tab()
print(string.format('{"rows":[%s],"panel":{%s},"clock":{"text":%s,"box":%s},"page":{"title":%s,"tbox":%s,"frames":[%s,%s],"lines":[%s],"cells":[%s]}}',
	rows_of(ui_bip_inventory.rows_for(gui)), table.concat(panel, ","), q(clock:GetText()), box(clock),
	q(H.tr("st_bip_page_title")), box(E.node("page:title")),
	box(E.node("page:head")), box(E.node("page:body")), lines_of("page:grid"), cells_of(page.rows)))
