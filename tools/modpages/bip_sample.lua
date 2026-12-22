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
H.strings.l03_agroprom = "Agroprom"

-- on to `at` seconds of run time and save; then `lost` seconds more, a death, and back
local at = 0
local function go_on(to, lost, level, kind, who)
	E.play((to - at) * 1000, 1000)
	at = to
	local m = E.save()
	if lost then
		E.play(lost * 1000, 1000)
		E.level = level
		E.hit(kind, who)
		E.die()
		E.load(m)
	end
	return m
end
go_on(2100, 122, "l01_escape", "chemical_burn", E.anomaly())
go_on(7200, 644, "l03_agroprom", "wound", E.mutant("bloodsucker_strong"))
go_on(16800, 680, "l02_garbage", "fire_wound", E.npc("bandit"))
local m = go_on(21012)
for i = 1, 14 do
	E.play(i == 14 and 783000 or 772000, 1000)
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
local function log_of(list)
	local rows = {}
	for i, row in ipairs(list) do
		local texts = {}
		for _, w in ipairs(E.made) do
			if w.parent == row then
				texts[#texts + 1] = string.format('{"text":%s,"box":%s}', q(w:GetText()),
					box({ x = w.x, y = (i - 1) * row.h + w.y, w = w.w, h = w.h }))
			end
		end
		rows[#rows + 1] = "[" .. table.concat(texts, ",") .. "]"
	end
	return table.concat(rows, ",")
end
local clock = ui_bip_timer.HUD.clock
local page = E.open_tab()
print(string.format('{"rows":[%s],"panel":{%s},"clock":{"text":%s,"box":%s},"page":{"title":%s,"tbox":%s,"frames":[%s,%s],"lines":[%s],"cells":[%s],"log":{"title":%s,"tbox":%s,"box":%s,"rows":[%s]}}}',
	rows_of(ui_bip_inventory.rows_for(gui)), table.concat(panel, ","), q(clock:GetText()), box(clock),
	q(H.tr("st_bip_page_title")), box(E.node("page:title")),
	box(E.node("page:head")), box(E.node("page:body")), lines_of("page:grid"), cells_of(page.rows),
	q(page.log_title:GetText()), box(page.log_title), box(page.log), log_of(page.log.items)))
