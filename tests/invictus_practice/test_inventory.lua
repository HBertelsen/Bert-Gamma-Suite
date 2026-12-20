-- Invictus Practice: the two rows in the inventory's player panel.
local H = require("harness")
local E = require("bip_engine")
local U = require("ui_mock")
local T = {}

local XML = H.REPO .. "/mods/invictus_practice/gamedata/configs/ui/ui_bip_invictus_practice.xml"

local function B() return bip_invictus_practice end

-- a window that remembers its place, size, visibility and text
local function wnd(x, y, w, h, shown)
	local o = { x = x, y = y, w = w, h = h, shown = shown ~= false }
	function o:GetWndPos() return { x = self.x, y = self.y } end
	function o:SetWndPos(v) self.x, self.y = v.x, v.y end
	function o:GetWidth() return self.w end
	function o:GetHeight() return self.h end
	function o:IsShown() return self.shown end
	function o:Show(v) self.shown = v end
	function o:SetText(s) self.text = s end
	function o:GetText() return self.text end
	return o
end

-- node sizes from the addon's own XML, as the game would read them
local function node_size(path)
	local f = assert(io.open(XML, "rb"))
	local s = f:read("*a")
	f:close()
	local w, h = s:match("<" .. path .. '%s[^>]-width="(%d+)"[^>]-height="(%d+)"')
	return tonumber(w) or 0, tonumber(h) or 0
end

local made
local function install_xml()
	made = {}
	_G.CScriptXmlInit = function()
		local x = {}
		function x:ParseFile(f) self.file = f end
		function x:InitTextWnd(path, parent)
			local w, h = node_size(path)
			local o = wnd(0, 0, w, h)
			o.parent = parent
			table.insert(made, o)
			table.insert(U.requested, { file = self.file, path = path, kind = "InitTextWnd" })
			return o
		end
		return x
	end
	_G.vector2 = function()
		return { set = function(v, x, y) v.x, v.y = x, y return v end }
	end
end

local function gamma_gui()
	return {
		player_dialog = wnd(648, 0, 377, 768),
		player_name = wnd(17, 28, 217, 16),
		player_community = wnd(17, 46, 217, 14),
		player_rank = wnd(17, 55, 217, 14),
		player_money = wnd(137, 80, 104, 22),
	}
end

local function vanilla_gui()
	return {
		player_dialog = wnd(683, 0, 341, 768),
		player_name = wnd(21, 28, 140, 16),
		player_community = wnd(21, 46, 140, 14),
		player_money = wnd(50, 80, 130, 22),
	}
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
	install_xml()
	U.reset_requests()
	rawset(_G, "ui_inventory", { GUI = gamma_gui() })
end

function T.test_rows_show_counts()
	play()
	show()
	local rows = B().rows_for(ui_inventory.GUI)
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
	local rows = B().rows_for(ui_inventory.GUI)
	H.eq(rows[1].label.x, 21) H.eq(rows[1].label.y, 62)
	H.eq(rows[2].label.y, 76)
	H.eq(rows[1].value:GetText(), "0")
end

function T.test_hidden_rank_ignored()
	ui_inventory.GUI.player_rank.shown = false
	E.new_game()
	show()
	local rows = B().rows_for(ui_inventory.GUI)
	H.eq(rows[1].label.y, 62, "under the faction")
	ui_inventory.GUI.player_rank.shown = true
	show()
	H.eq(rows[1].label.y, 71, "placed again when the rank shows")
end

function T.test_rows_made_once()
	E.new_game()
	for _ = 1, 5 do show() end
	H.eq(#made, 4, "two rows of label and value")
	E.die()
	show()
	H.eq(#made, 4)
	H.eq(B().rows_for(ui_inventory.GUI)[1].value:GetText(), "1", "numbers updated")
end

function T.test_new_window_gets_rows()
	E.new_game()
	show()
	local old = ui_inventory.GUI
	ui_inventory.GUI = gamma_gui()
	show()
	H.ok(B().rows_for(ui_inventory.GUI), "rows for the new window")
	H.ok(B().rows_for(ui_inventory.GUI) ~= B().rows_for(old))
	H.eq(#made, 8)
end

function T.test_other_windows_ignored()
	E.new_game()
	show("UIPda")
	H.eq(B().rows_for(ui_inventory.GUI), nil)
	H.eq(#made, 0)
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
	H.eq(#made, 0, "no rows")
	H.ok(not H.log_contains("!BIP "), "nothing went wrong")
end

function T.test_before_first_update()
	-- the inventory opens before the run is known: zeros
	show()
	H.eq(B().rows_for(ui_inventory.GUI)[2].value:GetText(), "0")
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
