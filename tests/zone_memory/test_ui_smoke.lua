local H = require("harness")
local M = require("mock_engine")
local T = {}

local MONOLITH = "/home/user/themrdemonized/xray-monolith/gamedata/scripts"
local GAMMA_MM = "/home/user/grokitach/stalker_gamma/G.A.M.M.A/modpack_addons/G.A.M.M.A. UI/gamedata/configs/ui/ui_mm_main_16.xml"

local function read(p)
	local f = io.open(p, "rb")
	if not f then return nil end
	local s = f:read("*a")
	f:close()
	return s
end

---------------------------------------------------------------------------
-- XML node paths of ui_bzm.xml
---------------------------------------------------------------------------
local function xml_paths(src)
	local paths, stack = {}, {}
	src = src:gsub("<!%-%-.-%-%->", ""):gsub("<%?.-%?>", "")
	for slash, name, rest in src:gmatch("<(/?)([%w_]+)([^>]*)>") do
		if slash == "/" then
			table.remove(stack)
		else
			table.insert(stack, name)
			-- skip the root <w>
			local p = table.concat(stack, ":", 2)
			if p ~= "" then paths[p] = true end
			if rest:sub(-1) == "/" then table.remove(stack) end
		end
	end
	return paths
end

---------------------------------------------------------------------------
-- permissive UI mocks with luabind-like classes
---------------------------------------------------------------------------
local requested = {}

local function stub()
	local s = {}
	local data = { text = "", shown = true, w = 600, h = 20 }
	return setmetatable(s, { __index = function(t, k)
		if k == "SetText" or k == "SetTextST" then return function(_, v) data.text = tostring(v) end end
		if k == "GetText" then return function() return data.text end end
		if k == "Show" then return function(_, v) data.shown = v end end
		if k == "IsShown" then return function() return data.shown end end
		if k == "GetWidth" then return function() return data.w end end
		if k == "GetHeight" then return function() return data.h end end
		if k == "_data" then return data end
		return function(_, ...)
			data.calls = data.calls or {}
			table.insert(data.calls, k)
			if k == "SetTextColor" then data.color_set = true end
			return stub()
		end
	end })
end

local function make_xml()
	local x = {}
	return setmetatable(x, { __index = function(t, k)
		if k == "ParseFile" then return function(_, f) x.file = f end end
		if k:find("^Init") then
			return function(_, path, parent)
				table.insert(requested, { file = x.file, path = path, kind = k })
				if k == "InitListBox" then
					local lb = stub()
					local items = {}
					rawset(lb, "AddExistingItem", function(_, it)
						local c = rawget(it, "_calls") or {}
						rawset(it, "_calls", c)
						table.insert(c, "<added>")
						table.insert(items, it)
					end)
					rawset(lb, "RemoveAll", function()
						rawset(lb, "_removeall", (rawget(lb, "_removeall") or 0) + 1)
						for i = #items, 1, -1 do items[i] = nil end
					end)
					rawset(lb, "GetSelectedItem", function() return lb._sel end)
					rawset(lb, "GetSize", function() return #items end)
					rawset(lb, "_items", items)
					return lb
				end
				if k == "InitScrollView" then
					local sv = stub()
					local kids = {}
					rawset(sv, "AddWindow", function(_, w) table.insert(kids, w) end)
					rawset(sv, "Clear", function() for i = #kids, 1, -1 do kids[i] = nil end end)
					rawset(sv, "_kids", kids)
					return sv
				end
				return stub()
			end
		end
		return function() return stub() end
	end })
end

local function install_ui()
	_G.CScriptXmlInit = make_xml
	_G.CUIMessageBoxEx = function() return stub() end
	_G.Frect = function() return stub() end
	_G.vector2 = function() return stub() end
	_G.GetARGB = function() return 0 end
	_G.GetFontLetterica16Russian = function() return stub() end
	_G.GetFontLetterica18Russian = function() return stub() end
	_G.ui_events = { BUTTON_CLICKED = 17, LIST_ITEM_CLICKED = 35, MESSAGE_BOX_YES_CLICKED = 39, WINDOW_KEY_PRESSED = 1 }
	_G.DIK_keys = { DIK_ESCAPE = 1 }
	_G.CUITabControl = { AddTab = function() end }

	local function base_class(name)
		local cls = {}
		cls.__index = function(o, k)
			local v = rawget(cls, k)
			if v ~= nil then return v end
			-- engine methods: callbacks are recorded, everything else is a no-op stub
			if k == "AddCallback" then
				return function(self, id, ev, fn, obj) rawget(self, "_cb")[id .. "#" .. ev] = function() fn(obj) end end
			end
			if k == "Register" then return function() end end
			if k == "GetTextItem" then
				return function(self)
					local ti = rawget(self, "_ti") or stub()
					rawset(self, "_ti", ti)
					return ti
				end
			end
			if k == "IsShown" then return function(self) return rawget(self, "_shown") or false end end
			if k == "ShowDialog" then return function(self) rawset(self, "_shown", true) end end
			if k == "HideDialog" then return function(self) rawset(self, "_shown", false) end end
			if k == "OnKeyboard" then return function() return false end end
			-- luabind: unknown lowercase fields are nil; engine methods are CamelCase
			if type(k) == "string" and k:find("^%u") then
				return function(self, ...)
					local c = rawget(self, "_calls") or {}
					rawset(self, "_calls", c)
					table.insert(c, k)
					return stub()
				end
			end
			return nil
		end
		cls.__init = function(self) rawset(self, "_cb", {}) end
		-- base methods called as Base.Method(self)
		cls.Update = function() end
		return cls
	end
	_G.CUIScriptWnd = base_class("CUIScriptWnd")
	_G.CUIListBoxItem = base_class("CUIListBoxItem")

	_G.class = function(name)
		local env = getfenv(2)
		local cls = {}
		local base
		cls.__index = function(o, k)
			local v = rawget(cls, k)
			if v ~= nil then return v end
			local bi = base and base.__index
			if type(bi) == "function" then return bi(o, k) end
			if type(bi) == "table" then return bi[k] end
			return nil
		end
		setmetatable(cls, {
			__index = function(_, k) return base and base[k] end,
			__call = function(c, ...)
				local o = setmetatable({}, cls)
				local prev = rawget(_G, "super")
				rawset(_G, "super", function(...) if base and base.__init then base.__init(o, ...) end end)
				if rawget(cls, "__init") then cls.__init(o, ...) elseif base and base.__init then base.__init(o) end
				rawset(_G, "super", prev)
				return o
			end,
		})
		env[name] = cls
		-- luabind: class "X" (Base) sets the base; class "X" alone is a plain class
		return function(b) base = b end
	end
end

local function click(wnd, id, ev)
	local f = rawget(wnd, "_cb")[id .. "#" .. (ev or ui_events.BUTTON_CLICKED)]
	assert(f, "no callback " .. id)
	f()
end

local function setup_runs()
	M.install({ ironman = { uuid = "u", death_count = 0, death_limit = 1 } })
	install_ui()
	local dir = H.fresh_dir("ui")
	bzm_archive.set_base_path(dir)
	-- a finished run
	local run = bzm_model.new_run({ id = "dead1", name = "Krot", faction = "stalker", level = "l01_escape", day = 1, money = 500, rank_name = "novice", mode = { ironman = true } })
	for i = 1, 3 do bzm_model.kill(run, { cat = "faction", key = "bandit", weapon = "wpn_ak74", weapon_name = "AK-74", dist = 50 }) end
	for i = 1, 30 do table.insert(run.journal, { day = i, h = 23, m = 0, kind = "day", text = "Entry " .. i }) end
	run.status = "dead"
	run.day = 30
	run.death = { cat = "mutant", key = "bloodsucker", level = "l01_escape", hour = 2, minute = 14, money = 100, weapon = "AK-74", gear = { { slot = 3, sec = "wpn_ak74", name = "AK-74", cond = 0.5 } } }
	run.obituary = bzm_obituary.compose(run, H.tr)
	run.ended_real = 10
	bzm_archive.save_run(run)
	return run
end

---------------------------------------------------------------------------
-- tests
---------------------------------------------------------------------------

function T.past_runs_dialog_opens_and_every_tab_renders()
	setup_runs()
	-- live run from the tracker
	bzm_tracker.on_game_start()
	M.fire("load_state", {})
	M.fire("actor_on_first_update")
	local owner = stub()
	local dlg = ui_bzm_past_runs.open(owner)
	H.ok(dlg, "dialog created")
	local items = dlg.list._items
	H.eq(#items, 2, "dead run + live run listed")
	-- select the dead run
	local dead_item
	for _, it in ipairs(items) do if it.run_id == "dead1" then dead_item = it end end
	dlg.list._sel = dead_item
	click(dlg, "bzm_list", ui_events.LIST_ITEM_CLICKED)
	H.eq(dlg.selected, "dead1")
	for _, tab in ipairs({ "t_story", "t_journal", "t_timeline", "t_stats", "t_gear", "t_progress" }) do
		click(dlg, "bzm_btn_" .. tab)
		H.ok(#dlg.scroll._kids > 0, "content for " .. tab)
	end
	H.eq(dlg.tab, "progress")
	click(dlg, "bzm_btn_t_journal")
	H.eq(dlg.pages["dead1:journal"], 2, "opens on the last page")
	click(dlg, "bzm_btn_prev")
	H.eq(dlg.pages["dead1:journal"], 1)
	click(dlg, "bzm_btn_graveyard")
	H.eq(dlg.mode, "graveyard")
	H.ok(#dlg.scroll._kids > 0, "graveyard content")
	click(dlg, "bzm_btn_f_fallen")
	H.eq(#dlg.list._items, 1, "fallen filter")
	-- epitaph
	dlg.list._sel = dlg.list._items[1]
	click(dlg, "bzm_list", ui_events.LIST_ITEM_CLICKED)
	dlg.epitaph:SetText("Gone for vodka.")
	click(dlg, "bzm_btn_epitaph")
	H.eq(bzm_archive.load_run("dead1").epitaph, "Gone for vodka.")
	-- export
	click(dlg, "bzm_btn_export")
	H.contains(dlg.status:GetText(), "zone_memory_")
	-- delete with confirmation
	click(dlg, "bzm_btn_delete")
	click(dlg, "bzm_mb", ui_events.MESSAGE_BOX_YES_CLICKED)
	H.eq(bzm_archive.load_run("dead1"), nil, "deleted")
	click(dlg, "bzm_btn_close")
	H.eq(H.log_contains("!BZM"), false, "no guarded errors: " .. table.concat(H.log, " | "))
end

function T.journal_window_and_pda_tab()
	setup_runs()
	bzm_tracker.on_game_start()
	M.fire("load_state", {})
	M.fire("actor_on_first_update")
	ui_bzm_journal.on_game_start()
	local dlg = ui_bzm_journal.open_dialog()
	H.ok(dlg and dlg:IsShown(), "dialog shown")
	for _, tab in ipairs({ "t_today", "t_timeline", "t_stats", "t_progress", "t_journal" }) do
		click(dlg, "bzmj_btn_" .. tab)
	end
	click(dlg, "bzmj_btn_t_progress")
	H.eq(dlg.tab, "progress")
	H.ok(#dlg.scroll._kids > 0, "live progress content")
	dlg.note:SetText("Buried the stash under the water tower.")
	click(dlg, "bzmj_btn_note")
	H.eq(bzm_tracker.get_run().journal[1].text, "Buried the stash under the water tower.")
	-- ironman: no retire button action needed; pda tab builds too
	local pda = ui_bzm_journal.get_pda_ui()
	H.ok(pda, "pda tab ui")
	click(dlg, "bzmj_btn_close")
	H.eq(dlg:IsShown(), false)
	H.eq(H.log_contains("!BZM"), false, "no guarded errors: " .. table.concat(H.log, " | "))
end

function T.bar_rows_draw_one_static_per_bar()
	requested = {}
	install_ui()
	local xml = make_xml()
	xml:ParseFile("ui_bzm.xml")
	local scroll = xml:InitScrollView("main:scroll", nil)
	local r = ui_bzm_render.Renderer(xml, scroll, 600)
	r:items({ { style = "bars", key = "Money", values = { 0, 0.5, 1 }, first = "0 RU", last = "9k RU" } })
	local bars = 0
	for _, q in ipairs(requested) do if q.path == "tpl:bar" then bars = bars + 1 end end
	H.eq(bars, 3)
	H.eq(#scroll._kids, 1, "one row in the scroll")
end

function T.every_xml_node_requested_by_the_ui_exists()
	setup_runs()
	requested = {}
	bzm_tracker.on_game_start()
	M.fire("load_state", {})
	M.fire("actor_on_first_update")
	local dlg = ui_bzm_past_runs.open(stub())
	click(dlg, "bzm_btn_t_progress")
	local jd = ui_bzm_journal.open_dialog()
	click(jd, "bzmj_btn_t_progress")
	ui_bzm_journal.get_pda_ui()
	local paths = xml_paths(read(H.ROOT .. "/configs/ui/ui_bzm.xml"))
	local missing = {}
	for _, r in ipairs(requested) do
		if r.file == "ui_bzm.xml" and not paths[r.path] then
			missing[#missing + 1] = r.path
		end
	end
	H.ok(#requested > 30, "recorded requests")
	H.eq(#missing, 0, "missing XML nodes: " .. table.concat(missing, ", "))
end

function T.main_menu_hook_wires_button()
	setup_runs()
	bzm_mainmenu.on_game_start()
	local menu = setmetatable({ _cb = {} }, { __index = function(t, k)
		if k == "AddCallback" then return function(self, id, ev, fn, obj) self._cb[id .. "#" .. ev] = function() fn(obj) end end end
		return function() return stub() end
	end })
	M.fire("main_menu_on_init", menu)
	click(menu, "btn_bzm_past_runs")
	H.ok(ui_bzm_past_runs.get_dialog(), "past runs opened from the menu")
end

function T.dxml_inserts_button_into_gamma_main_menu()
	local src = read(GAMMA_MM)
	if not src then
		print("  (skipped: GAMMA ui_mm_main_16.xml not available)")
		return
	end
	M.install({})
	H.add_script_path(MONOLITH)
	local env_globals = {
		trim = function(s) return (s:gsub("^%s*(.-)%s*$", "%1")) end,
		is_empty = function(t) if not t then return true end for _ in pairs(t) do return false end return true end,
		clamp = function(v, a, b) if v < a then return a elseif v > b then return b end return v end,
		print_r = function() end,
		printf_me = function() end,
		one_space = function(x) return (string.gsub(x, "  *", " ")) end,
		k2t_table = function(t)
			local a = {}
			for k in pairs(t) do a[#a + 1] = k end
			for k in pairs(t) do t[k] = nil end
			for i, v in ipairs(a) do t[i] = v end
		end,
		printe = function() end,
		callstack = function() end,
		AddScriptCallback = function(name) M.callbacks[name] = M.callbacks[name] or {} end,
	}
	for k, v in pairs(env_globals) do _G[k] = v end
	_G.is_not_empty = function(t) return not _G.is_empty(t) end
	function string.gsplit(s, sep, plain)
		local start, done = 1, false
		local function pass(i, j, ...)
			if i then local seg = s:sub(start, i - 1); start = j + 1; return seg, ...
			else done = true; return s:sub(start) end
		end
		return function()
			if done then return end
			if sep == "" then done = true return s end
			return pass(s:find(sep, start, plain))
		end
	end
	_G.str_explode = function(str, sep, plain)
		if not (sep ~= "" and str:find(sep, 1, plain)) then return { str } end
		local t = {}
		for s in str:gsplit(sep, plain) do t[#t + 1] = _G.trim(s) end
		return t
	end
	_G.str_explode_lim = function(str, sep, n, plain)
		n = n or math.huge
		if not (sep ~= "" and str:find(sep, 1, plain) and n > 0) then return { str } end
		local t, rest, size = {}, {}, 0
		for s in str:gsplit(sep, plain) do
			size = size + 1
			if size > n then rest[#rest + 1] = s else t[size] = _G.trim(s) end
		end
		if #rest > 0 then t[#t + 1] = table.concat(rest, sep) end
		return t
	end
	_G.try = function(f, ...) local ok, r = pcall(f, ...); if not ok then print(r); return false end; return r end
	_G.FS = { FS_ListFiles = 1, FS_RootOnly = 2 }
	_G.bit_or = function(a, b) return a + b end
	_G.getFS = function()
		return { file_list_open_ex = function()
			local files = { { NameShort = function() return "modxml_bzm_mainmenu.script" end, Size = function() return 100 end } }
			return { Size = function() return #files end, GetAt = function(_, i) return files[i + 1] end }
		end }
	end
	rawset(_G, "ui_options_modded_exes", {}) -- force-loaded by dxml_core, not needed here
	H.load_script("slaxml")
	H.load_script("dxml_core") -- discovers modxml_bzm_mainmenu and calls its on_xml_read
	local out = _G.COnXmlRead([[ui\ui_mm_main_16.xml]], src)
	local function menu_block(name)
		return out:match("<" .. name .. "[ >].-</" .. name .. ">")
	end
	for _, menu in ipairs({ "menu_main", "menu_main_single", "menu_main_single_dead", "menu_main_last_save", "menu_main_mm" }) do
		local block = menu_block(menu)
		H.ok(block, "menu present: " .. menu)
		H.contains(block, "btn_bzm_past_runs", "button in " .. menu)
		local n = 0
		for _ in block:gmatch("<btn ") do n = n + 1 end
		H.not_contains(block, '""', "no doubled quotes in " .. menu)
		local bh = tonumber(block:match('btn_height="(%d+)"'))
		H.ok(bh and n * bh <= 280, menu .. " fits: " .. n .. " x " .. tostring(bh))
	end
	-- running the callback twice must not duplicate the button
	local again = _G.COnXmlRead([[ui\ui_mm_main_16.xml]], out)
	local count = 0
	for _ in (again:match("<menu_main[ >].-</menu_main>") or ""):gmatch("btn_bzm_past_runs") do count = count + 1 end
	H.eq(count, 1, "no duplicates")
end

local function index_of(list, v)
	for i, x in ipairs(list or {}) do if x == v then return i end end
end

function T.past_runs_button_works_on_a_fresh_launch()
	-- at a fresh launch on_game_start has not run yet; DXML's on_xml_read has
	setup_runs()
	modxml_bzm_mainmenu.on_xml_read()
	local menu = setmetatable({ _cb = {} }, { __index = function(t, k)
		if k == "AddCallback" then return function(self, id, ev, fn, obj) self._cb[id .. "#" .. ev] = function() fn(obj) end end end
		return function() return stub() end
	end })
	M.fire("main_menu_on_init", menu)
	click(menu, "btn_bzm_past_runs")
	H.ok(ui_bzm_past_runs.get_dialog(), "opened without on_game_start")
	-- registering again from on_game_start must not add a second handler
	bzm_mainmenu.on_game_start()
	local n = 0
	for _ in pairs(M.callbacks["main_menu_on_init"] or {}) do n = n + 1 end
	H.eq(n, 1, "one main_menu_on_init handler")
end

function T.list_rows_are_sized_coloured_and_show_details()
	setup_runs()
	local dlg = ui_bzm_past_runs.open(stub())
	local item = dlg.list._items[1]
	H.ok(item, "row")
	local calls = rawget(item, "_calls")
	local added = index_of(calls, "<added>")
	local sized = index_of(calls, "SetWndSize")
	H.ok(sized and added and sized < added, "row sized before it is added")
	local ti = rawget(item, "_ti")
	H.ok(index_of(ti._data.calls, "SetWndSize"), "text field sized")
	local colour_after = false
	for i = added + 1, #calls do if calls[i] == "SetTextColor" then colour_after = true end end
	H.ok(colour_after, "status colour set after adding")
	H.ok(item.sub, "second line")
	H.contains(item.sub:GetText(), "Day 30")
end

function T.clicking_a_row_does_not_rebuild_the_list()
	setup_runs()
	local dlg = ui_bzm_past_runs.open(stub())
	local before = rawget(dlg.list, "_removeall") or 0
	dlg.list._sel = dlg.list._items[1]
	click(dlg, "bzm_list", ui_events.LIST_ITEM_CLICKED)
	H.eq(rawget(dlg.list, "_removeall") or 0, before, "no RemoveAll inside the click")
end

function T.malformed_run_still_opens_the_menu()
	setup_runs()
	local f = io.open(bzm_archive.run_file("bad1"), "w")
	f:write('return { v = 1, id = "bad1", status = "dead", factions = "oops", who = 5, journal = 7 }')
	f:close()
	local idx = bzm_archive.load_index(true)
	table.insert(idx.runs, 1, { id = "bad1", name = "Broken", status = "dead", days = 3, ended_real = 99999 })
	local g = io.open(bzm_archive.index_file(), "w")
	g:write(bzm_util.serialize(idx))
	g:close()
	local dlg = ui_bzm_past_runs.open(stub())
	H.ok(dlg and dlg:IsShown(), "dialog shown")
	dlg.list._sel = dlg.list._items[1]
	click(dlg, "bzm_list", ui_events.LIST_ITEM_CLICKED)
	for _, tab in ipairs({ "t_story", "t_journal", "t_timeline", "t_stats", "t_gear" }) do
		click(dlg, "bzm_btn_" .. tab)
	end
	H.ok(dlg:IsShown(), "still open")
end

-------------------------------------------------------------------------------
-- run timer on the HUD
-------------------------------------------------------------------------------

function T.timer_layout_puts_the_block_in_each_corner()
	H.install_base()
	local L = ui_bzm_timer.layout
	local x, y, a = L("top_right", 320, 40, 0, 0)
	H.eq(x, 1024 - 14 - 320); H.eq(y, 14); H.eq(a, "r")
	x, y, a = L("bottom_left", 320, 40, 0, 0)
	H.eq(x, 14); H.eq(y, 768 - 14 - 40); H.eq(a, "l")
	x, y, a = L("bottom_right", 320, 40, -10, 5)
	H.eq(x, 1024 - 14 - 320 - 10); H.eq(y, 768 - 14 - 40 + 5, "nudged"); H.eq(a, "r")
	x, y, a = L("top_center", 320, 40, 0, 0)
	H.eq(x, 352); H.eq(a, "c")
	x, y = L("top_left", 320, 40, -999, -999)
	H.eq(x, 0); H.eq(y, 0, "kept on screen")
	x, y = L("bottom_right", 320, 40, 999, 999)
	H.eq(x, 1024 - 320); H.eq(y, 768 - 40, "kept on screen")
	x, y, a = L("nonsense", 320, 40)
	H.eq(a, "r", "unknown corner falls back to top right")
end

function T.timer_hud_shows_hides_toggles_and_follows_the_options()
	M.install({ ironman = { uuid = "u", death_count = 0, death_limit = 1 } })
	install_ui()
	bzm_archive.set_base_path(H.fresh_dir("timer"))
	local hud = {}
	_G.get_hud = function()
		return { AddDialogToRender = function(_, d) hud[d] = true end, RemoveDialogToRender = function(_, d) hud[d] = nil end }
	end
	local shown = true
	_G.main_hud_shown = function() return shown end
	local mcm = { timer_key = 20 }
	_G.ui_mcm = {
		get = function(k) return mcm[(k:gsub("^zone_memory/", ""))] end,
		set = function(k, v) mcm[(k:gsub("^zone_memory/", ""))] = v end,
	}
	bzm_tracker.on_game_start()
	ui_bzm_timer.on_game_start()
	M.fire("load_state", {})
	M.fire("actor_on_first_update")
	local w = ui_bzm_timer.HUD
	H.ok(w and hud[w], "created and drawn with the HUD")
	local run = bzm_tracker.get_run()
	run.playtime_s = 47 * 3600 + 12 * 60 + 9
	w:Update(true)
	H.eq(w.clock:GetText(), "47:12:09")
	H.eq(w.dialog:IsShown(), true)
	H.eq(w.align, "r", "top right by default")
	for _, l in ipairs(w.lines) do H.eq(l:IsShown(), false, "no lines by default") end
	-- hidden with the HUD (inventory, PDA, dialogs, scopes)
	shown = false
	M.fire("GUI_on_show", "UIInventory")
	H.eq(w.dialog:IsShown(), false)
	shown = true
	M.fire("GUI_on_hide", "UIInventory")
	H.eq(w.dialog:IsShown(), true)
	-- the hotkey flips the option, so it lasts
	M.fire("on_key_press", 20)
	H.eq(mcm.timer, false)
	H.eq(w.dialog:IsShown(), false)
	M.fire("on_key_press", 20)
	H.eq(mcm.timer, true)
	H.eq(w.dialog:IsShown(), true)
	-- the text changes only when the time does; at most five times a second
	run.playtime_s = run.playtime_s + 1
	w:Update()
	H.eq(w.clock:GetText(), "47:12:09", "within 200 ms")
	M.time_ms = M.time_ms + 250
	w:Update()
	H.eq(w.clock:GetText(), "47:12:10")
	-- lines, no seconds, another corner
	mcm.hud_day = true
	mcm.hud_money = true
	mcm.timer_seconds = false
	mcm.timer_pos = "bottom_left"
	mcm.timer_size = "large"
	mcm.timer_color = "amber"
	M.fire("on_option_change")
	H.eq(w.clock:GetText(), "47:12")
	H.eq(w.lines[1]:IsShown(), true)
	H.contains(w.lines[1]:GetText(), "Day")
	H.contains(w.lines[2]:GetText(), "RU")
	H.eq(w.lines[3]:IsShown(), false)
	H.eq(w.shown_lines, 2)
	H.eq(w.align, "l")
	-- gone with the level
	M.fire("actor_on_net_destroy")
	H.eq(ui_bzm_timer.HUD, nil)
	H.eq(next(hud), nil, "removed from the HUD")
	H.eq(H.log_contains("!BZM"), false, table.concat(H.log, " | "))
end

-- crash 2026-12-12: pda_dynamic_tabs.register asks the engine for the PDA menu at once, and
-- the engine dereferences a null game UI when that happens in on_game_start
function T.pda_tab_is_registered_once_the_game_ui_exists()
	setup_runs()
	local ui_ready, registered = false, {}
	_G.pda_dynamic_tabs = { register = function(caption)
		if not ui_ready then error("PDA menu asked for before the game UI exists (engine crash)") end
		registered[#registered + 1] = caption
		return "ept_dynamic_" .. #registered
	end }
	bzm_tracker.on_game_start()
	ui_bzm_journal.on_game_start()
	M.fire("load_state", {})
	H.eq(#registered, 0, "nothing registered in on_game_start")
	ui_ready = true
	M.fire("actor_on_first_update")
	H.eq(#registered, 1)
	H.eq(registered[1], "ui_bzm_pda_tab")
	M.fire("actor_on_first_update")
	H.eq(#registered, 1, "only once")
	_G.pda_dynamic_tabs = nil
	H.eq(H.log_contains("!BZM"), false, table.concat(H.log, " | "))
end

return T
