-- The game's message feed for the tests: CUIMessagesWindow, CUIGameLog, CUIPdaMsgListItem and
-- CUITextWnd of xray-monolith, as far as a script can see and touch them. Layout and rules are the
-- engine's: a text is measured with its own font, wraps at the width of its window, and a message
-- that does not fit inside the list is removed.
local H = require("harness")
local E = {}

-- widths and heights in HUD units (1024 x 768)
E.FONTS = {
	letterica16 = { w = 6, h = 13 },
	letterica18 = { w = 7, h = 15 },
	letterica25 = { w = 10, h = 20 },
}
local function measure(font, s)
	local f = E.FONTS[font]
	local _, ones = s:gsub("1", "")
	return #s * f.w - ones * f.w / 2 -- 1 is a narrow digit
end

-- luabind raises for a method the class does not have; so do these windows
local Wnd = {}
local function class(methods, base)
	for k, v in pairs(base or {}) do if methods[k] == nil then methods[k] = v end end
	local meta = { __index = function(o, k)
		if methods[k] == nil or (rawget(o, "missing") or {})[k] then
			error("no such method in the exe: " .. tostring(k), 2)
		end
		return methods[k]
	end }
	return meta
end

function Wnd:GetWndPos() return rawget(self, "pos") end -- the window's own vector, as in the engine
function Wnd:SetWndPos(v) self.pos.x, self.pos.y = v.x, v.y end
function Wnd:SetWndSize(v) self.w, self.h = v.x, v.y end
function Wnd:GetWidth() return self.w end
function Wnd:GetHeight() return self.h end
function Wnd:Show(b) self.shown = b end
function Wnd:IsShown() return self.shown end
local WND = class(Wnd)

local Text = {}
function Text:SetFont(f) self.font = f end
function Text:SetTextColor(c) self.color = c end
function Text:GetText() return self.text end
function Text:SetText(s)
	assert(type(s) == "string", "SetText wants a string")
	self.text = s
end
function Text:AdjustWidthToText() self.w = measure(self.font, self.text) end
-- the lines of a text that wraps: words, at the width of the window
function Text:Lines()
	if not rawget(self, "complex") then return { self.text } end
	local lines = {}
	for part in (self.text:gsub("%%c%[[^%]]*%]", "") .. "\\n"):gmatch("(.-)\\n") do
		local line = ""
		for word in part:gmatch("%S+") do
			local try = line == "" and word or line .. " " .. word
			if line ~= "" and measure(self.font, try) > self.w then
				lines[#lines + 1] = line
				line = word
			else
				line = try
			end
		end
		lines[#lines + 1] = line
	end
	return lines
end
function Text:AdjustHeightToText() self.h = E.FONTS[self.font].h * #self:Lines() end
local TEXT = class(Text, Wnd)

local function wnd(meta, x, y, w, h, more)
	local o = { pos = { x = x, y = y }, w = w, h = h, shown = true }
	for k, v in pairs(more or {}) do o[k] = v end
	return setmetatable(o, meta)
end

local Static = {}
function Static:SetTextureColor(c) self.color = c end
function Static:SetTextureRect(r) self.rect = assert(rawget(r, "x2") and r, "a Frect") end
local STATIC = class(Static, Wnd)

function E.static(x, y, w, h) return wnd(STATIC, x, y, w, h) end
function E.text(x, y, w, h, font) return wnd(TEXT, x, y, w, h, { font = font, text = "" }) end

-- CScriptXmlInit: only nodes that are in the addon's file; a child of a hidden window is not seen
function E.make_xml()
	local paths
	local function init(make)
		return function(_, path, parent)
			assert(paths[path], "not in the XML: " .. path)
			local w = make(0, 0, 10, 10, "letterica16")
			w.parent = parent
			return w
		end
	end
	return {
		ParseFile = function(_, name)
			local f = assert(io.open(H.ROOT .. "/configs/ui/" .. name, "rb"))
			paths = require("ui_mock").xml_paths(f:read("*a"))
			f:close()
		end,
		InitStatic = init(E.static),
		InitTextWnd = init(E.text),
	}
end

function E.visible(w)
	while w do
		if rawget(w, "shown") == false then return false end
		w = rawget(w, "parent")
	end
	return true
end

---------------------------------------------------------------------------
-- a level: a new list from messages_window.xml
---------------------------------------------------------------------------
E.INTERVAL = 3

function E.new_level()
	E.messages = wnd(WND, 0, 0, 0, 0) -- CUIMessagesWindow, which the list is in
	E.list = wnd(WND, 15, 365, 800, 270)
	E.items = {}
end

-- CUIScrollView::RecalcSize with inverse_dir: the bottom of the pad is the bottom of the list
local function layout()
	local pad = 0
	for _, it in ipairs(E.items) do pad = pad + it.item.h + E.INTERVAL end
	local y = E.list.pos.y + E.list.h - pad + E.INTERVAL
	for _, it in ipairs(E.items) do
		it.top, it.bottom = y, y + it.item.h
		y = y + it.item.h + E.INTERVAL
	end
end

-- CUIGameLog::Update: a message that is not wholly inside the list (3 units of slack) goes
local function drop_what_sticks_out()
	local l = E.list
	for i = #E.items, 1, -1 do
		local it = E.items[i]
		if it.top + 3 < l.pos.y or it.bottom - 3 > l.pos.y + l.h or it.item.w - 3 > l.w then
			table.remove(E.items, i)
		end
	end
	layout()
end

function E.fade_oldest()
	table.remove(E.items, 1)
	layout()
end

-- CUIMessagesWindow::AddIconedPdaMessage with maingame_pda_msg_16.xml
function E.receive(caption, text, clock, missing)
	local time = wnd(TEXT, 46, 0, 42, 14, { font = "letterica16", text = clock or "14:31", missing = missing })
	local cap = wnd(TEXT, 75, 0, 408, 14, { font = "letterica16", text = caption or "" })
	local msg = wnd(TEXT, 46, 20, 454, 14, { font = "letterica16", text = text or "", complex = true })
	local icon = wnd(WND, 0, 0, 41, 29)
	local item = wnd(WND, 0, 0, E.list.w, 10)
	time:AdjustWidthToText()
	cap.pos.x = time.pos.x + time.w + 3
	msg:AdjustHeightToText()
	item.h = math.max(icon.h, msg.pos.y + msg.h) + 3
	local it = { item = item, time = time, caption = cap, msg = msg, icon = icon }
	E.items[#E.items + 1] = it
	local hook = rawget(_G, "CUIMessagesWindow__AddIconedPdaMessage")
	if hook then hook(item, time, cap, msg, icon, E.list) end
	layout()
	drop_what_sticks_out()
	return it
end

function E.on_screen(it)
	for _, v in ipairs(E.items) do if v == it then return true end end
	return false
end

---------------------------------------------------------------------------
-- the script side
---------------------------------------------------------------------------
E.mcm = {}

-- o.no_callback: an exe without on_news_received
function E.boot(o)
	o = o or {}
	E.mcm = o.mcm or {}
	E.callbacks = {}
	_G.ui_mcm = { get = function(path) return E.mcm[path:match("^minimal_chat/(.+)$")] end }
	_G.vector2 = function() return { set = function(self, x, y) self.x, self.y = x, y return self end } end
	_G.Frect = function()
		return { set = function(self, a, b, c, d) self.x1, self.y1, self.x2, self.y2 = a, b, c, d return self end }
	end
	_G.GetARGB = function(a, r, g, b) return string.format("%d,%d,%d,%d", a, r, g, b) end
	_G.GetFontLetterica16Russian = function() return "letterica16" end
	_G.GetFontLetterica18Russian = function() return "letterica18" end
	_G.GetFontLetterica25 = function() return "letterica25" end
	_G.RegisterScriptCallback = function(name, fn)
		E.callbacks[name] = E.callbacks[name] or {}
		table.insert(E.callbacks[name], fn)
	end
	rawset(_G, "callbacks_gameobject", {})
	rawset(_G, "CUIMessagesWindow__AddIconedPdaMessage", not o.no_callback and function(...)
		local args = { ... }
		args[7] = {}
		for _, fn in ipairs(E.callbacks.on_news_received or {}) do fn(unpack(args, 1, 7)) end
	end or nil)
	E.new_level()
	bmc_chat.on_game_start()
end

return E
