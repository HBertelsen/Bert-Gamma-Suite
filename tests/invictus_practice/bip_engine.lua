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
	E.precache = 0
	E.crashed = nil
	E.pda = E.new_pda()
	-- the engine's one device: every call makes a new wrapper, and a wrapper reads live values
	E.device_calls = 0
	_G.device = function()
		E.device_calls = E.device_calls + 1
		return setmetatable({}, { __index = function(_, k) return k == "precache_frame" and E.precache or nil end })
	end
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
	-- the C runtime of the game counts os.clock() from the start of the process
	E.started = os.time()
	os.clock = function() return os.time() - E.started end
	E.level = "l01_escape"
	_G.level = { name = function() return E.level end }
	_G.db = { actor = {
		character_name = function() return E.name end,
		alive = function() return E.alive end,
		id = function() return 0 end,
		bleeding = 0,
		radiation = 0,
	} }
	E.install_hits()
	E.new_session()
end

-- who and what can hit the player, as _g.script, the creatures' ltx and the game's texts have it
function E.install_hits()
	_G.hit = { burn = 0, shock = 1, chemical_burn = 2, radiation = 3, telepatic = 4, wound = 5, fire_wound = 6,
		strike = 7, explosion = 8, light_burn = 11 }
	for _, f in ipairs({ "IsStalker", "IsMonster", "IsAnomaly", "IsHelicopter" }) do
		_G[f] = function(o) return o.is == f end
	end
	local INI = {
		bloodsucker_strong = { class = "SM_BLOOD" },
		psysucker_normal = { class = "SM_BLOOD", kind = "SM_PSYSUCKER" },
		new_beast = { class = "SM_NEW" },
	}
	_G.ini_sys = { r_string_ex = function(_, sec, key) return INI[sec] and INI[sec][key] end }
	E.surge, E.psy_storm = false, false
	rawset(_G, "surge_manager", { is_started = function() return E.surge end })
	rawset(_G, "psi_storm_manager", { is_started = function() return E.psy_storm end })
	for id, text in pairs({ l01_escape = "Cordon", l02_garbage = "Garbage", st_faction_bandit = "Bandit",
		st_faction_greh = "Sin", encyclopedia_mutants_bloodsucker = "Bloodsucker",
		encyclopedia_mutants_psysucker = "Psysucker" }) do
		H.strings[id] = text
	end
end

local function object(is, t)
	t.is = is
	function t:id() return 4711 end
	function t:section() return self.sec end
	function t:character_community() return self.community end
	return t
end
function E.npc(community) return object("IsStalker", { community = community }) end
function E.mutant(sec) return object("IsMonster", { sec = sec }) end
function E.anomaly() return object("IsAnomaly", {}) end
function E.helicopter() return object("IsHelicopter", {}) end
function E.thing() return object("nothing special", {}) end

-- a hit on the player; without `who` it is the player's own (a fall, an emission). G.A.M.M.A.'s
-- damage balancer has taken the power and may have cancelled the hit before the addon sees it.
function E.hit(kind, who)
	E.fire("actor_on_before_hit", { type = hit[kind], power = 0, draftsman = who or db.actor }, 0, { ret_value = false })
end

-- the game is closed; what is loaded next runs in a new process
function E.restart_game()
	E.leave()
	E.started = E.started + 3600
end

-- the game runs on_game_start of every script file there is
local SCRIPTS = {}
for path in io.popen("ls '" .. H.REPO .. "/mods/invictus_practice/gamedata/scripts'"):lines() do
	table.insert(SCRIPTS, (path:gsub("%.script$", "")))
end

-- a fresh Lua state: the game's scripts are loaded again and on_game_start runs
function E.new_session()
	H.unload_all()
	E.normal, E.post = {}, {}
	E.hud = {}
	E.tabs = {}
	E.pda.lua_closed()
	for _, name in ipairs(SCRIPTS) do
		local start = rawget(H.load_script(name), "on_game_start")
		if start then start() end
	end
end

function E.fire(name, ...) SendScriptCallback(name, ...) end

-- the level is left: a load, a level change, quit to the menu
function E.leave()
	if E.pda.shown then E.close_pda() end
	if E.in_game then E.fire("actor_on_net_destroy", {}) end
	E.in_game = false
end

-- the game is gone without leaving the level
function E.crash() E.in_game = false end

local function enter()
	E.in_game, E.alive = true, true
	E.time_ms = E.time_ms + 7000 -- the loading screen
	-- its last frames (Device.dwPrecacheFrame): the actor is there and updates already
	E.precache = 4
	E.fire("actor_on_first_update", {}, 0)
	while E.precache > 0 do
		E.time_ms = E.time_ms + 400
		E.fire("actor_on_update", {}, 400)
		E.precache = E.precache - 1
	end
	E.fire("actor_on_update", {}, 0)
	assert(not E.crashed, E.crashed)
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
		if E.pda.shown then E.pda.active:Update() end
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

-- the engine names whoever hit last, also when that was hours ago
function E.die(who_id)
	local flags = { ret_value = true }
	E.fire("actor_on_before_death", who_id or 0, flags)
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

-- the thin lines a node draws (its <auto_frameline> children), where its parent sees them
function E.lines(path)
	local n, lines = E.node(path), {}
	local body = E.read(E.XML):match("<" .. path:match("[^:]+$") .. "%s[^>]*>(.-)</" .. path:match("[^:]+$") .. ">")
	for a in body:gmatch("<auto_frameline([^>]*)>") do
		local function v(k) return tonumber(a:match("%s" .. k .. '="(-?%d+)"')) or 0 end
		table.insert(lines, { x = n.x + v("x"), y = n.y + v("y"), w = v("width"), h = v("height") })
	end
	return lines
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
		local x = { InitTextWnd = init("InitTextWnd"), InitStatic = init("InitStatic"), InitFrame = init("InitFrame") }
		local scroll = init("InitScrollView")
		function x:InitScrollView(path, parent)
			local o = scroll(self, path, parent)
			o.items = {}
			function o:AddWindow(w, auto_delete)
				assert(auto_delete == true, "else nobody frees the row")
				w.parent = self
				table.insert(self.items, w)
			end
			function o:Clear() self.items = {} end
			return o
		end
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
		if not E.in_game then return nil end
		return {
			AddDialogToRender = function(_, w) E.hud[w] = true end,
			RemoveDialogToRender = function(_, w) E.hud[w] = nil end,
		}
	end
	_G.main_hud_shown = function() return E.hud_shown end
	-- the engine has a PDA only once the level is entered; asking for it earlier crashes the game
	rawset(_G, "pda_dynamic_tabs", {
		register = function(caption, get_ui)
			local pda = ActorMenu.get_pda_menu()
			table.insert(E.tabs, { caption = caption, get_ui = get_ui })
			pda:RebuildTabs()
			return "ept_dynamic_" .. #E.tabs
		end,
	})
	rawset(_G, "ActorMenu", {
		get_pda_menu = function()
			if not E.in_game then E.crash_to_desktop("the PDA was asked for before it exists") end
			return E.pda
		end,
	})
	E.mcm = nil
	rawset(_G, "ui_mcm", nil)
end

-- what no pcall in the game catches; the next E.load or E.new_game fails with it
function E.crash_to_desktop(why)
	E.crashed = E.crashed or ("crash to desktop: " .. why)
	error(E.crashed)
end

-- The engine's PDA (xray-monolith, UIPdaWnd.cpp). It outlives a load on the same level while
-- Lua starts over, remembers the tab, and keeps a pointer to the page it last asked for.
function E.new_pda()
	local tasks = { Show = function() end, Update = function() end }
	local pda = { section = "eptTasks", active = nil, shown = false }
	function pda.lua_closed()
		if pda.active and pda.active ~= tasks then pda.freed = pda.active end
	end
	function pda:SetActiveSubdialog(section)
		if self.active and self.active == self.freed then
			E.crash_to_desktop("the PDA used a page that Lua has freed")
		end
		local tab = E.tabs[tonumber(section:match("^ept_dynamic_(%d+)$"))]
		self.active = tab and tab.get_ui() or tasks
		self.section = section
	end
	function pda:RebuildTabs()
		if self.section:find("^ept_dynamic_") then self:SetActiveSubdialog(self.section) end
	end
	function pda:GetActiveSection() return self.section end
	function pda:SetActiveDialog(w) self.active = w end
	function pda:open(section)
		self.shown = true
		self:SetActiveSubdialog(section or self.section)
	end
	function pda:close()
		if self.active then self.active = tasks end
		self.shown = false
	end
	return pda
end

-- the player opens the addon's tab in the PDA; E.close_pda closes it
function E.open_tab()
	E.pda:open("ept_dynamic_1")
	return E.pda.active
end

function E.close_pda() E.pda:close() end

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
