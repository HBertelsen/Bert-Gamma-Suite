-- Invictus Practice: the two rows in the inventory's player panel.
local H = require("harness")
local E = require("bip_engine")
local U = require("ui_mock")
local T = {}

local XML, wnd, node_size, gamma_gui, vanilla_gui = E.XML, E.wnd, E.node_size, E.gamma_gui, E.vanilla_gui

-- the windows of the rows (the clock on the HUD makes its own)
local function row_windows()
	local n = 0
	for _, w in ipairs(E.made) do
		if w.path == "label" or w.path == "value" then n = n + 1 end
	end
	return n
end

local function show(name)
	E.fire("GUI_on_show", name or "UIInventory", "ui_inventory")
end

-- 3 deaths and 14 quickloads
local function play()
	E.new_game()
	local m = E.save()
	for _ = 1, 14 do E.load(m) end
	E.die()
	E.die()
	E.die()
end

function T.setup()
	E.install()
	U.reset_requests()
	rawset(_G, "ui_inventory", { GUI = gamma_gui() })
end

function T.test_rows_show_counts()
	play()
	show()
	local rows = ui_bip_inventory.rows_for(ui_inventory.GUI)
	H.ok(rows, "rows made")
	local lw = node_size("label")
	H.eq(rows[1].label:GetText(), "Deaths")
	H.eq(rows[2].label:GetText(), "Quickloads")
	H.eq(rows[1].value:GetText(), "3")
	H.eq(rows[2].value:GetText(), "14")
	H.eq(rows[1].label.parent, ui_inventory.GUI.player_dialog, "in the player panel")
	H.eq(rows[1].label.x, 17) H.eq(rows[1].label.y, 71)
	H.eq(rows[2].label.x, 17) H.eq(rows[2].label.y, 85)
	H.eq(rows[1].value.x, 17 + lw) H.eq(rows[1].value.y, 71)
	H.eq(rows[2].value.x, 17 + lw) H.eq(rows[2].value.y, 85)
	H.ok(rows[2].value.x + rows[2].value.w <= 137, "left of G.A.M.M.A.'s money")
end

function T.test_vanilla_layout()
	ui_inventory.GUI = vanilla_gui()
	E.new_game()
	show()
	local rows = ui_bip_inventory.rows_for(ui_inventory.GUI)
	H.eq(rows[1].label.x, 21) H.eq(rows[1].label.y, 62)
	H.eq(rows[2].label.y, 76)
	H.eq(rows[1].value:GetText(), "0")
end

function T.test_hidden_rank_ignored()
	ui_inventory.GUI.player_rank.shown = false
	E.new_game()
	show()
	local rows = ui_bip_inventory.rows_for(ui_inventory.GUI)
	H.eq(rows[1].label.y, 62, "under the faction")
	ui_inventory.GUI.player_rank.shown = true
	show()
	H.eq(rows[1].label.y, 71, "placed again when the rank shows")
end

function T.test_rows_made_once()
	E.new_game()
	for _ = 1, 5 do show() end
	H.eq(row_windows(), 4, "two rows of label and value")
	E.die()
	show()
	H.eq(row_windows(), 4)
	H.eq(ui_bip_inventory.rows_for(ui_inventory.GUI)[1].value:GetText(), "1", "numbers updated")
end

function T.test_new_window_gets_rows()
	E.new_game()
	show()
	local old = ui_inventory.GUI
	ui_inventory.GUI = gamma_gui()
	show()
	H.ok(ui_bip_inventory.rows_for(ui_inventory.GUI), "rows for the new window")
	H.ok(ui_bip_inventory.rows_for(ui_inventory.GUI) ~= ui_bip_inventory.rows_for(old))
	H.eq(row_windows(), 8)
end

function T.test_other_windows_ignored()
	E.new_game()
	show("UIPda")
	H.eq(ui_bip_inventory.rows_for(ui_inventory.GUI), nil)
	H.eq(row_windows(), 0)
end

function T.test_missing_fields()
	E.new_game()
	local guis = { false, {}, { player_dialog = wnd(0, 0, 1, 1) }, { player_name = wnd(0, 0, 1, 1) } }
	for _, g in ipairs(guis) do
		ui_inventory.GUI = g or nil
		show()
	end
	rawset(_G, "ui_inventory", nil)
	show()
	H.eq(row_windows(), 0, "no rows")
	H.ok(not H.log_contains("!BIP "), "nothing went wrong")
end

function T.test_before_first_update()
	-- the inventory opens before the run is known: zeros
	show()
	H.eq(ui_bip_inventory.rows_for(ui_inventory.GUI)[2].value:GetText(), "0")
end

function T.test_xml_nodes_exist()
	E.new_game()
	show()
	H.ok(#U.requested > 0)
	H.eq(U.requested[1].file, "ui_bip_invictus_practice.xml")
	local missing = U.missing_nodes("ui_bip_invictus_practice.xml", XML)
	H.eq(#missing, 0, "missing nodes: " .. table.concat(missing, ", "))
	H.ok(node_size("label") > 0 and node_size("value") > 0, "sizes set")
end

return T
