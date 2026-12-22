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
	bip_invictus_practice.on_game_start()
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

-- time passes in the game, in frames of 100 ms
function E.play(ms)
	for _ = 1, ms / 100 do
		E.time_ms = E.time_ms + 100
		E.fire("actor_on_update", {}, 100)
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
-- the inventory: windows, the XML loader and the player panel of each layout
---------------------------------------------------------------------------

E.XML = H.REPO .. "/mods/invictus_practice/gamedata/configs/ui/ui_bip_invictus_practice.xml"

-- a window that remembers its place, size, visibility and text
function E.wnd(x, y, w, h, shown)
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

-- a node's size in the addon's own XML, as the game reads it
function E.node_size(path)
	local s = E.read(E.XML)
	local w, h = s:match("<" .. path .. '%s[^>]-width="(%d+)"[^>]-height="(%d+)"')
	return tonumber(w) or 0, tonumber(h) or 0
end

-- CScriptXmlInit and vector2; every window the addon makes is in E.made, every node it asks
-- for in ui_mock's requested list
function E.install_ui()
	local U = require("ui_mock")
	E.made = {}
	_G.CScriptXmlInit = function()
		local x = {}
		function x:ParseFile(f) self.file = f end
		function x:InitTextWnd(path, parent)
			local w, h = E.node_size(path)
			local o = E.wnd(0, 0, w, h)
			o.parent = parent
			table.insert(E.made, o)
			table.insert(U.requested, { file = self.file, path = path, kind = "InitTextWnd" })
			return o
		end
		return x
	end
	_G.vector2 = function()
		return { set = function(v, x, y) v.x, v.y = x, y return v end }
	end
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
