-- Task List: a small fake engine around btl_task_list.script.
-- Text lines record their text, position, colour and visibility; a ruler line measures
-- 7 HUD units per character after AdjustWidthToText, like a fixed-width font.
local H = require("harness")
local U = require("ui_mock")
local E = {}

local CHAR_W = 7

local function line()
	local l = { text = "", shown = true, w = 300, pos = { x = 0, y = 0 } }
	function l:SetText(t) self.text = tostring(t) end
	function l:GetText() return self.text end
	function l:Show(v) self.shown = v end
	function l:IsShown() return self.shown end
	function l:SetWndPos(v) self.pos = { x = v.x, y = v.y } end
	function l:SetWndSize(v) self.w = v.x end
	function l:AdjustWidthToText() self.w = #self.text * CHAR_W end
	function l:GetWidth() return self.w end
	function l:SetTextColor(c) self.color = c end
	function l:SetFont(f) self.font = f end
	return l
end

function E.install()
	H.install_base()
	U.install_ui()
	E.now = 100000
	E.callbacks = {}
	E.rendered = {}
	E.mcm = {}
	E.hud_shown = true
	E.task_info = {}
	E.game_tasks = {}

	_G.CScriptXmlInit = function()
		local x = {}
		function x:ParseFile(f) self.file = f end
		function x:InitTextWnd(path) return line() end
		return x
	end
	_G.vector2 = function()
		local v = {}
		function v:set(x, y) self.x, self.y = x, y return self end
		return v
	end
	_G.GetARGB = function(a, r, g, b) return { a = a, r = r, g = g, b = b } end
	for _, f in ipairs({ "GetFontLetterica16Russian", "GetFontLetterica18Russian", "GetFontGraffiti22Russian" }) do
		_G[f] = function() return f end
	end
	_G.time_global = function() return E.now end
	_G.RegisterScriptCallback = function(name, fn) E.callbacks[name] = fn end
	_G.device = function() return { width = 1920, height = 1080 } end
	_G.ui_mcm = { get = function(path) return E.mcm[path] end }
	_G.main_hud_shown = function() return E.hud_shown end
	_G.get_hud = function()
		return {
			AddDialogToRender = function(_, w) E.rendered[w] = true end,
			RemoveDialogToRender = function(_, w) E.rendered[w] = nil end,
		}
	end
	_G.task_manager = { get_task_manager = function() return { task_info = E.task_info } end }
	_G.db = { actor = {
		-- only_in_process: the engine gives no task that is completed or failed
		get_task = function(_, id, only_in_process)
			local t = E.game_tasks[id]
			if t and only_in_process and t._state ~= "in_process" then return nil end
			return t
		end,
		is_active_task = function(_, t) return t._active or false end,
	} }
	_G.actor_menu = nil
end

-- task_manager's entries are luabind class instances (userdata), not tables
local function task_object(fields)
	local u = newproxy(true)
	getmetatable(u).__index = fields
	return u
end

-- t: { title, priority, active, status ("normal" by default), gone (no engine task),
--      state: the engine's ("in_process" by default; "completed" / "fail" after) }
function E.add_task(id, t)
	E.task_info[id] = task_object({ status = t.status or "normal" })
	if not t.gone then
		E.game_tasks[id] = {
			_state = t.state or "in_process",
			_active = t.active,
			get_title = function() return t.title end,
			get_priority = function() return t.priority or 0 end,
			get_id = function() return id end,
		}
	end
end

function E.remove_task(id)
	E.task_info[id], E.game_tasks[id] = nil, nil
end

-- One frame of every window drawn on the HUD.
function E.frame()
	for w in pairs(E.rendered) do w:Update() end
end

function E.advance(ms)
	E.now = E.now + ms
	E.frame()
end

-- A save loads: the actor is destroyed (when one exists), the scripts restart with a fresh Lua
-- state (the HUD keeps whatever windows were not removed), then the first update builds the list.
function E.load()
	if E.callbacks.actor_on_net_destroy then E.callbacks.actor_on_net_destroy() end
	E.callbacks = {}
	H.unload_all()
	btl_task_list.on_game_start()
	E.callbacks.actor_on_first_update()
	E.frame()
end

function E.windows_on_hud()
	local n = 0
	for _ in pairs(E.rendered) do n = n + 1 end
	return n
end

-- The lines currently shown, top to bottom.
function E.shown()
	local out = {}
	local hud = btl_task_list.HUD
	if not hud then return out end
	for i, r in ipairs(hud.rows) do
		if r:IsShown() then out[#out + 1] = r end
	end
	table.sort(out, function(a, b) return a.pos.y < b.pos.y end)
	return out
end

return E
