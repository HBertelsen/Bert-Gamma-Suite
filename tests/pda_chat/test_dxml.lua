-- Modern PDA Chat: the XML patches, run through modded exes' real DXML
local H = require("harness")
local M = require("mock_engine")
local D = require("dxml_env")
local T = {}

local here = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."

local function fixture(name)
	local f = assert(io.open(here .. "/fixtures/" .. name, "r"))
	local s = f:read("*a")
	f:close()
	return s
end

local function boot(mcm, ratio)
	H.unload_all() -- DXML registers its callbacks once per load
	M.install({})
	_G.ui_mcm = mcm and { get = function(k) return mcm[(k:gsub("^pda_chat/", ""))] end } or nil
	_G.utils_xml = ratio and { screen_ratio = function() return ratio end } or nil
	return D.load({ "modxml_bpc_messages" })
end

local function node(xml, name)
	return xml:match("<" .. name .. "[ >/].-</" .. name .. ">") or xml:match("<" .. name .. "[^>]*/>")
end

local function attr(block, name)
	return tonumber((block or ""):match("[ \t]" .. name .. '="([%d%.%-]+)"'))
end

local function skip()
	print("  (skipped: " .. D.MONOLITH .. " not available)")
end

function T.message_item_on_widescreen()
	local read = boot()
	if not read then return skip() end
	local out = read([[ui\maingame_pda_msg_16.xml]], fixture("maingame_pda_msg_16.xml"))
	local L = bpc_style.layout({}, true)
	local icon = node(out, "icon_static")
	H.eq(attr(icon, "width"), L.icon.w)
	H.eq(attr(icon, "height"), 22)
	H.eq(attr(icon, "x"), L.icon.x)
	local msg = node(out, "msg_static")
	H.eq(attr(msg, "x"), L.msg.x)
	H.eq(attr(msg, "y"), L.msg.y)
	H.eq(attr(msg, "width"), L.msg.w)
	H.contains(msg, 'complex_mode="1"', "colour codes in text still work")
	for _, n in ipairs({ "time_static", "caption_static", "msg_static" }) do
		local b = node(out, n)
		H.contains(b, 'font="arial_14"', n)
		H.not_contains(b, "color=", n .. ": named colour removed")
		H.contains(b, 'a="255"', n)
	end
	H.contains(node(out, "caption_static"), 'r="232"', "accent")
	H.eq(H.log_contains("!BPC"), false, table.concat(H.log, " | "))
end

function T.message_item_on_4_3_and_ultrawide()
	local read = boot()
	if not read then return skip() end
	local out = read([[ui\maingame_pda_msg.xml]], fixture("maingame_pda_msg_16.xml"))
	H.eq(attr(node(out, "icon_static"), "width"), 37, "4:3 file, 4:3 shapes")
	read = boot(nil, 0.5625)
	out = read([[ui\maingame_pda_msg_16.xml]], fixture("maingame_pda_msg_16.xml"))
	H.eq(attr(node(out, "icon_static"), "width"), 21, "the screen's real ratio wins")
end

function T.options_reach_the_xml()
	local read = boot({ font = false, width = "wide", icons = "small", accent = "teal" })
	if not read then return skip() end
	local out = read([[ui\maingame_pda_msg_16.xml]], fixture("maingame_pda_msg_16.xml"))
	H.contains(node(out, "msg_static"), 'font="letterica16"')
	H.eq(attr(node(out, "msg_static"), "width"), 390)
	H.eq(attr(node(out, "icon_static"), "height"), 16)
	H.contains(node(out, "caption_static"), 'g="204"')
end

function T.switched_off_leaves_the_files_alone()
	local read = boot({ enabled = false })
	if not read then return skip() end
	local src = fixture("maingame_pda_msg_16.xml")
	local out = read([[ui\maingame_pda_msg_16.xml]], src)
	H.contains(node(out, "msg_static"), 'font="letterica16"')
	H.contains(node(out, "msg_static"), 'width="454"')
	local logs = read([[ui\pda_logs_16.xml]], fixture("pda_logs_16.xml"))
	H.contains(node(logs, "text_static"), 'font="letterica16"')
end

function T.message_window_column()
	local read = boot()
	if not read then return skip() end
	local out = read([[ui\messages_window.xml]], fixture("messages_window.xml"))
	local sp = node(out, "sp_log_list")
	local L = bpc_style.layout({}, false)
	H.eq(attr(sp, "width"), L.list_w)
	H.eq(attr(sp, "vert_interval"), 4)
	H.eq(attr(sp, "x"), 15, "position kept")
	H.eq(attr(sp, "y"), 365)
	H.eq(attr(sp, "height"), 270)
	H.contains(node(out, "chat_log_list"), 'width="324"', "multiplayer chat untouched")
end

function T.pda_log_items()
	local read = boot()
	if not read then return skip() end
	local out = read([[ui\pda_logs_16.xml]], fixture("pda_logs_16.xml"))
	local item = node(out, "logs_item")
	H.eq(attr(node(item, "image"), "width"), 28)
	H.eq(attr(node(item, "text_static"), "x"), 33)
	H.eq(attr(node(item, "text_static"), "width"), 687)
	H.eq(attr(node(item, "caption_static"), "x"), 113)
	for _, n in ipairs({ "date_static", "caption_static", "text_static" }) do
		H.contains(node(item, n), 'font="arial_14"', n)
	end
	H.contains(node(out, "filter_news"), 'font="letterica16"', "the rest of the PDA log untouched")
	-- and off when asked
	read = boot({ pda_log = false })
	out = read([[ui\pda_logs_16.xml]], fixture("pda_logs_16.xml"))
	H.contains(node(out, "text_static"), 'font="letterica16"')
end

function T.other_files_and_a_second_pass()
	local read = boot()
	if not read then return skip() end
	local src = fixture("maingame_pda_msg_16.xml")
	local other = read([[ui\ui_mm_main_16.xml]], src)
	H.contains(other, 'width="41"', "another file is not touched")
	H.contains(other, 'font="letterica16"')
	local once = read([[ui\maingame_pda_msg_16.xml]], src)
	local twice = read([[ui\maingame_pda_msg_16.xml]], once)
	-- the same tags with the same attributes (DXML writes attributes in table order)
	local function norm(x)
		return (x:gsub("<([%w_]+)([^>]-)(/?)>", function(tag, attrs, close)
			local list = {}
			for k, v in attrs:gmatch('([%w_]+)="([^"]*)"') do list[#list + 1] = k .. "=" .. v end
			table.sort(list)
			return "<" .. tag .. " " .. table.concat(list, " ") .. close .. ">"
		end))
	end
	H.eq(norm(twice), norm(once), "patching again changes nothing")
end

function T.file_names()
	local k, w = modxml_bpc_messages.file_kind([[ui\maingame_pda_msg_16.xml]])
	H.eq(k, "maingame_pda_msg"); H.eq(w, true)
	k, w = modxml_bpc_messages.file_kind("UI/Messages_Window.xml")
	H.eq(k, "messages_window"); H.eq(w, false)
	H.eq(modxml_bpc_messages.file_kind([[ui\maingame_pda_msg_extra.xml]]), nil)
	H.eq(modxml_bpc_messages.file_kind([[ui\pda_logs_21.xml]]), "pda_logs")
end

return T
