-- Modern PDA Chat: the touches on every message (bpc_messages), with window stubs
local H = require("harness")
local M = require("mock_engine")
local T = {}

---------------------------------------------------------------------------
-- windows: position, size, shown, colours, children in drawing order
---------------------------------------------------------------------------
local Wnd = {}
Wnd.__index = Wnd

local function wnd(name, x, y, w, h)
	return setmetatable({ name = name, x = x, y = y, w = w, h = h, shown = true, kids = {} }, Wnd)
end
function Wnd:GetWndPos() return { x = self.x, y = self.y } end
function Wnd:SetWndPos(v) self.x, self.y = v.x, v.y end
function Wnd:GetWidth() return self.w end
function Wnd:GetHeight() return self.h end
function Wnd:SetWndSize(v) self.w, self.h = v.x, v.y end
function Wnd:Show(b) self.shown = b end
function Wnd:IsShown() return self.shown end
function Wnd:SetTextColor(c) self.text_color = c end
function Wnd:SetTextureColor(c) self.texture_color = c end
function Wnd:InitTexture(t) self.texture = t end
function Wnd:AttachChild(c)
	self.adopted = (self.adopted or 0) + 1
	table.insert(self.kids, c)
end
function Wnd:DetachChild(c)
	for i, k in ipairs(self.kids) do if k == c then table.remove(self.kids, i) return end end
	error("not a child")
end
function Wnd:AttachChildKeepOwner(c) table.insert(self.kids, c) end
-- the engine's message windows are members of CUIPdaMsgListItem: not auto-deleted
function Wnd:IsAutoDelete() return self.autodelete or false end
function Wnd:SetEllipsis(b) self.ellipsis = b end
FONT_LINE = 12.8 -- one line of the font, in UI units (18 px at 1080p)
function Wnd:AdjustHeightToText() self.h = FONT_LINE end

local function order(item)
	local t = {}
	for _, k in ipairs(item.kids) do t[#t + 1] = k.name end
	return table.concat(t, ",")
end

local created
local function install_ui()
	created = {}
	_G.vector2 = function() return { set = function(self, x, y) self.x, self.y = x, y return self end } end
	_G.GetARGB = function(a, r, g, b) return string.format("%d,%d,%d,%d", a, r, g, b) end
	_G.CScriptXmlInit = function()
		return {
			ParseFile = function(self, f) self.file = f end,
			InitStatic = function(self, path, parent)
				local s = wnd(path, 0, 0, 10, 10)
				created[#created + 1] = { file = self.file, path = path, s = s }
				parent:AttachChild(s)
				return s
			end,
		}
	end
end

-- a message as the engine leaves it, laid out from the patched maingame_pda_msg_16.xml
local function message()
	local L = bpc_style.layout({}, true)
	local item = wnd("item", 0, 0, L.list_w, 40)
	local icon = wnd("icon", L.icon.x, L.icon.y, L.icon.w, L.icon.h)
	local time = wnd("time", L.time.x, L.time.y, 22, L.time.h)          -- AdjustWidthToText
	local caption = wnd("caption", L.time.x + 22 + 3, L.caption.y, L.caption.w, L.caption.h) -- after the time
	local msg = wnd("msg", L.msg.x, L.msg.y, L.msg.w, 26)              -- two lines
	for _, w in ipairs({ icon, time, caption, msg }) do item:AttachChildKeepOwner(w) end
	return item, time, caption, msg, icon, L
end

local function boot(mcm)
	M.install({})
	install_ui()
	_G.ui_mcm = mcm and { get = function(k) return mcm[(k:gsub("^pda_chat/", ""))] end } or nil
	_G.utils_xml = { screen_ratio = function() return 0.75 end }
end

function T.header_sender_left_time_right()
	boot()
	local item, time, caption, msg, icon, L = message()
	local h = bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	local right = L.msg.x + L.msg.w
	H.eq(time.x + time.w, right, "time ends at the right edge of the text")
	H.eq(time.y, L.time.y)
	H.eq(caption.x, L.msg.x, "sender where the text starts")
	H.eq(caption.w, right - time.w - L.gap_x - L.msg.x, "sender stops before the time")
	H.eq(caption.text_color, "255,232,188,112", "accent")
	H.eq(time.text_color, "255,138,140,134", "muted")
	H.eq(msg.text_color, "255,218,218,210")
	H.eq(caption.ellipsis, true, "a long sender is cut, never drawn under the time")
	H.eq(msg.y, L.caption.y + FONT_LINE + 1, "the text starts one font line under the sender")
	H.eq(caption.h, FONT_LINE)
	H.eq(h, msg.y + 26 + L.pad, "height: text plus padding")
	H.eq(item.h, h)
end

function T.the_header_line_follows_the_real_font()
	-- older exes may pick a bigger atlas (or 720p with its minimum size): no overlap
	boot()
	FONT_LINE = 15.4
	local item, time, caption, msg, icon, L = message()
	local h = bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(msg.y, L.caption.y + 15.4 + 1)
	H.eq(h, msg.y + 26 + L.pad)
	FONT_LINE = 12.8
end

function T.a_wider_text_than_the_column_stays_inside()
	-- width switched to "wide" mid-session: messages are wider, the column is not (until reload)
	boot()
	local item, time, caption, msg, icon, L = message()
	msg.w = 600
	bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(time.x + time.w, item.w - L.pad_x, "time inside the column")
	H.ok(created[1].s.w <= item.w, "panel inside the column")
end

function T.panel_and_bar_under_the_text()
	boot()
	local item, time, caption, msg, icon, L = message()
	local h = bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(order(item), "bpc_panel,bpc_bar,icon,time,caption,msg", "drawn first, so under everything")
	H.eq(created[1].file, "ui_bpc.xml")
	local panel, bar = created[1].s, created[2].s
	H.eq(panel.texture, "ui\\bpc_panel_light")
	H.eq(panel.x, 0); H.eq(panel.y, 0)
	H.eq(panel.w, L.msg.x + L.msg.w + L.pad_x)
	H.eq(panel.h, h)
	H.eq(bar.w, L.bar_w); H.eq(bar.h, h)
	H.eq(bar.texture_color, "255,232,188,112")
	H.eq(item.adopted, 2, "only our own statics are adopted; the engine keeps its windows")
	H.eq(panel.shown, true)
end

function T.options()
	boot({ time = false, icons = "off", panel = "dark", accent = "green" })
	local item, time, caption, msg, icon, L = message()
	local h = bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(time.shown, false)
	H.eq(caption.w, L.msg.w, "the whole line for the sender")
	H.eq(icon.shown, false)
	H.eq(h, msg.y + 26 + L.pad)
	H.eq(created[1].s.texture, "ui\\bpc_panel_dark")
	H.eq(caption.text_color, "255,152,214,140")

	boot({ panel = "off" })
	item, time, caption, msg, icon = message()
	bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(#created, 0, "no panel")
	H.eq(order(item), "icon,time,caption,msg")
end

function T.a_tall_icon_sets_the_height()
	boot()
	local item, time, caption, msg, icon, L = message()
	msg.h = 8
	icon.h = 30
	local h = bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(h, L.icon.y + 30 + L.pad)
	H.ok(msg.y + msg.h < h)
end

-- DetachChild frees an auto-deleted window: such a window is never moved (and then there is
-- no panel, which would cover it)
function T.windows_the_engine_would_free_are_never_detached()
	boot()
	local item, time, caption, msg, icon = message()
	caption.autodelete = true
	bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(#created, 0, "no panel")
	H.eq(order(item), "icon,time,caption,msg", "engine windows not moved")
	-- an exe without IsAutoDelete: we cannot tell, so nothing is moved either
	boot()
	item, time, caption, msg, icon = message()
	msg.IsAutoDelete = false
	bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(#created, 0)
	H.eq(order(item), "icon,time,caption,msg")
end

function T.older_exes_without_keep_owner_get_no_panel()
	boot()
	local item, time, caption, msg, icon = message()
	item.AttachChildKeepOwner = false -- the method is missing
	bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(#created, 0, "no panel at all")
	H.eq(order(item), "icon,time,caption,msg", "engine windows not moved")
	-- luabind may raise on an unknown member instead of giving nil
	boot()
	item, time, caption, msg, icon = message()
	setmetatable(item, { __index = function(t, k)
		if k == "AttachChildKeepOwner" or k == "SetEllipsis" then error("no such member") end
		return Wnd[k]
	end })
	item.AttachChildKeepOwner = nil
	bpc_messages.style(item, time, caption, msg, icon, bpc_mcm.opts())
	H.eq(#created, 0)
	H.eq(H.log_contains("!BPC"), false)
end

function T.callback_registration()
	boot()
	_G.callbacks_gameobject = nil
	rawset(_G, "CUIMessagesWindow__AddIconedPdaMessage", nil)
	bpc_messages.on_game_start()
	H.eq(M.callbacks.on_news_received, nil, "plain exes: nothing registered, no error")
	rawset(_G, "CUIMessagesWindow__AddIconedPdaMessage", function() end)
	bpc_messages.on_game_start()
	H.ok(M.callbacks.on_news_received, "modded exes: registered")
	local item, time, caption, msg, icon = message()
	M.fire("on_news_received", item, time, caption, msg, icon, wnd("list", 0, 0, 1, 1), {})
	H.eq(time.x + time.w, msg.x + msg.w, "styled through the callback")
	-- switched off: left as the engine made it
	_G.ui_mcm = { get = function(k) if k == "pda_chat/enabled" then return false end end }
	item, time, caption, msg, icon = message()
	local before = caption.x
	M.fire("on_news_received", item, time, caption, msg, icon, wnd("list", 0, 0, 1, 1), {})
	H.eq(caption.x, before)
	H.eq(#item.kids, 4)
	-- an error is logged once per message, never thrown into the engine
	_G.ui_mcm = nil
	local before_log = #H.log
	M.fire("on_news_received", item, nil, caption, msg, icon, nil, {})
	H.eq(#H.log, before_log, "a missing window is skipped quietly")
	item, time, caption, msg, icon = message()
	M.fire("on_news_received", item, time, caption, msg, { GetWndPos = function() error("boom") end, Show = function() end }, nil, {})
	H.eq(#H.log, before_log + 1, "one line for one bad message")
	H.ok(H.log_contains("!BPC news"), "logged")
	rawset(_G, "CUIMessagesWindow__AddIconedPdaMessage", nil)
end

function T.mcm_menu_has_every_string()
	boot()
	local m = bpc_mcm.on_mcm_load()
	H.eq(m.id, "pda_chat")
	H.ok(H.strings["ui_mcm_menu_pda_chat"], "menu name")
	for _, o in ipairs(m.gr) do
		if o.type == "slide" then
			H.ok(H.strings[o.text], o.text)
		else
			H.ok(H.strings["ui_mcm_pda_chat_" .. o.id], o.id)
			H.eq(o.def, bpc_mcm.DEFAULTS[o.id], "default of " .. o.id)
		end
		for _, c in ipairs(o.content or {}) do
			H.ok(H.strings["ui_mcm_lst_" .. c[2]], c[2])
		end
	end
end

return T
