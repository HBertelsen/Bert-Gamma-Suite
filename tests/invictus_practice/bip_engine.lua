-- A small engine for Invictus Practice: callbacks (with the modded exes' Post tier), saves,
-- loads, deaths and the folder the counter files go to. Every load is a fresh Lua state,
-- as in the game.
local H = require("harness")
local E = {}

local function copy(t)
	local c = {}
	for k, v in pairs(t or {}) do c[k] = v end
	return c
end

local function reg(name, fn, post)
	local list = post and E.post or E.normal
	list[name] = list[name] or {}
	table.insert(list[name], fn)
end

function E.install(opts)
	E.opts = opts or {}
	E.dir = H.fresh_dir("bip")
	E.changing = false
	E.alive = true
	E.in_game = false
	E.time_ms = 50000
	_G.time_global = function() return E.time_ms end
	_G.RegisterScriptCallback = function(name, fn) reg(name, fn, false) end
	_G.RegisterScriptCallbackPost = (not E.opts.no_post) and function(name, fn) reg(name, fn, true) end or nil
	_G.UnregisterScriptCallback = function() end
	-- normal tier first, then the Post tier, each in registration order
	_G.SendScriptCallback = function(name, ...)
		for _, list in ipairs({ E.normal, E.post }) do
			for _, fn in ipairs(list[name] or {}) do fn(...) end
		end
	end
	_G.level_changing = function() return E.changing end
	_G.getFS = function()
		return { update_path = function(_, root, f) assert(root == "$app_data_root$") return E.dir .. f end }
	end
	E.install_ui()
	E.name = "Mitya Korol"
	_G.db = { actor = {
		character_name = function() return E.name end,
		alive = function() return E.alive end,
	} }
	E.new_session()
end

-- a fresh Lua state: the game's scripts are loaded again and on_game_start runs
function E.new_session()
	H.unload_all()
	E.normal, E.post = {}, {}
	E.hud = {}
	E.tabs, E.page = {}, nil
	bip_invictus_practice.on_game_start()
	ui_bip_stats.on_game_start()
	ui_bip_timer.on_game_start()
end

function E.fire(name, ...) SendScriptCallback(name, ...) end

-- the level is left: a load, a level change, quit to the menu
function E.leave()
	if E.in_game then E.fire("actor_on_net_destroy", {}) end
	E.in_game = false
end

-- the game is gone without leaving the level
function E.crash() E.in_game = false end

local function enter()
	E.in_game, E.alive = true, true
	E.time_ms = E.time_ms + 7000 -- the loading screen
	E.fire("actor_on_first_update", {}, 0)
	E.fire("actor_on_update", {}, 0)
end

function E.new_game()
	E.leave()
	E.new_session()
	enter()
end

-- time passes in the game, in frames of 100 ms (or `frame` ms); the engine then updates
-- every window it draws
function E.play(ms, frame)
	frame = frame or 100
	for _ = 1, ms / frame do
		E.time_ms = E.time_ms + frame
		E.fire("actor_on_update", {}, frame)
		for w in pairs(E.hud) do w:Update() end
		if E.page then E.page:Update() end
	end
end

function E.save()
	local m = {}
	E.fire("save_state", m)
	return m
end

function E.load(m)
	E.leave()
	E.new_session()
	E.fire("load_state", copy(m))
	enter()
end

function E.die()
	local flags = { ret_value = true }
	E.fire("actor_on_before_death", 0, flags)
	E.alive = flags.ret_value ~= true
	return flags
end

function E.counts() return bip_invictus_practice.counts() end

function E.read(path)
	local f = io.open(path, "rb")
	if not f then return nil end
	local s = f:read("*a")
	f:close()
	return s
end

function E.write(path, s)
	local f = assert(io.open(path, "wb"))
	f:write(s)
	f:close()
end

---------------------------------------------------------------------------
-- windows, the XML loader, the HUD and the inventory's player panel of each layout
---------------------------------------------------------------------------

E.XML = H.REPO .. "/mods/invictus_practice/gamedata/configs/ui/ui_bip_invictus_practice.xml"

-- a window that remembers what it is given; only methods the exe gives a CUITextWnd
function E.wnd(x, y, w, h, shown)
	local o = { x = x, y = y, w = w, h = h, shown = shown ~= false }
	function o:GetWndPos() return { x = self.x, y = self.y } end
	function o:SetWndPos(v) self.x, self.y = v.x, v.y end
	function o:GetWidth() return self.w end
	function o:GetHeight() return self.h end
	function o:IsShown() return self.shown end
	function o:Show(v) self.shown = v end
	function o:SetWndSize(v) self.w, self.h = v.x, v.y end
	function o:SetText(s) self.text = s self.sets = (self.sets or 0) + 1 end
	function o:SetFont(f) self.font = f end
	function o:SetTextColor(c) self.color = c end
	function o:SetTextAlignment(a) self.align = a end
	function o:GetText() return self.text end
	return o
end

-- a node's place and size in the addon's own XML, as the game reads it: "timer:clock" is
-- <clock> inside <timer>
function E.node(path)
	local s = E.read(E.XML)
	local attrs
	for name in path:gmatch("[^:]+") do
		local at, rest = s:match("<" .. name .. "(%s[^>]*)>(.*)$")
		if not at then return nil end
		attrs, s = at, rest:match("^(.-)</" .. name .. ">") or ""
	end
	local function n(k) return tonumber(attrs:match("%s" .. k .. '="(-?%d+)"')) or 0 end
	return { x = n("x"), y = n("y"), w = n("width"), h = n("height") }
end

function E.node_size(path)
	local n = E.node(path)
	return n and n.w or 0, n and n.h or 0
end

-- the UI: the shared class mocks, and an XML loader whose windows remember what they are
-- given. Every window is in E.made, every node asked for in ui_mock's requested list.
function E.install_ui()
	local U = require("ui_mock")
	U.install_ui()
	E.made = {}
	E.hud = {}
	E.hud_shown = true
	local function init(kind)
		return function(x, path, parent)
			local n = E.node(path) or { x = 0, y = 0, w = 0, h = 0 }
			local o = E.wnd(n.x, n.y, n.w, n.h)
			o.parent, o.path = parent, path
			table.insert(E.made, o)
			table.insert(U.requested, { file = x.file, path = path, kind = kind })
			return o
		end
	end
	_G.CScriptXmlInit = function()
		local x = { InitTextWnd = init("InitTextWnd"), InitStatic = init("InitStatic") }
		function x:ParseFile(f) self.file = f end
		return x
	end
	_G.vector2 = function()
		return { set = function(v, x, y) v.x, v.y = x, y return v end }
	end
	_G.GetARGB = function(a, r, g, b) return table.concat({ a, r, g, b }, ",") end
	for _, f in ipairs({ "GetFontLetterica16Russian", "GetFontLetterica18Russian", "GetFontLetterica25" }) do
		_G[f] = function() return f end
	end
	_G.get_hud = function()
		return {
			AddDialogToRender = function(_, w) E.hud[w] = true end,
			RemoveDialogToRender = function(_, w) E.hud[w] = nil end,
		}
	end
	_G.main_hud_shown = function() return E.hud_shown end
	-- the engine has a PDA only once the level is entered; asking for it earlier crashes the game
	rawset(_G, "pda_dynamic_tabs", {
		register = function(caption, get_ui)
			if not E.in_game then error("the PDA was asked for before it exists (a crash in the game)") end
			table.insert(E.tabs, { caption = caption, get_ui = get_ui })
			return "ept_dynamic_" .. #E.tabs
		end,
	})
	E.mcm = nil
	rawset(_G, "ui_mcm", nil)
end

-- the player opens the addon's tab in the PDA; E.close_pda closes it
function E.open_tab()
	E.page = E.tabs[1].get_ui()
	return E.page
end

function E.close_pda() E.page = nil end

-- MCM with these values under invictus_practice/ (a missing one reads as nil)
function E.install_mcm(values)
	E.mcm = values
	local function key(path) return (path:gsub("^invictus_practice/", "")) end
	rawset(_G, "ui_mcm", {
		get = function(path) return E.mcm[key(path)] end,
		set = function(path, v) E.mcm[key(path)] = v end,
	})
end

-- the player panel as G.A.M.M.A. lays it out (16:9, G.A.M.M.A. UI) and as plain Anomaly does
function E.gamma_gui()
	return {
		player_dialog = E.wnd(648, 0, 377, 768),
		player_name = E.wnd(17, 28, 217, 16),
		player_community = E.wnd(17, 46, 217, 14),
		player_rank = E.wnd(17, 55, 217, 14),
		player_money = E.wnd(137, 80, 104, 22),
	}
end

function E.vanilla_gui()
	return {
		player_dialog = E.wnd(683, 0, 341, 768),
		player_name = E.wnd(21, 28, 140, 16),
		player_community = E.wnd(21, 46, 140, 14),
		player_money = E.wnd(50, 80, 130, 22),
	}
end

return E
