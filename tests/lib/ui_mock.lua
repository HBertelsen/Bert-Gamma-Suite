-- Reusable UI mocks (luabind-like classes, permissive widgets) for addon tests.
local U = {}
U.requested = {}
---------------------------------------------------------------------------
-- XML node paths of ui_bzm.xml
---------------------------------------------------------------------------
function U.xml_paths(src)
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
local requested = U.requested

function U.stub()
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
			return U.stub()
		end
	end })
end

function U.make_xml()
	local x = {}
	return setmetatable(x, { __index = function(t, k)
		if k == "ParseFile" then return function(_, f) x.file = f end end
		if k:find("^Init") then
			return function(_, path, parent)
				table.insert(requested, { file = x.file, path = path, kind = k })
				if k == "InitListBox" then
					local lb = U.stub()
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
					local sv = U.stub()
					local kids = {}
					rawset(sv, "AddWindow", function(_, w) table.insert(kids, w) end)
					rawset(sv, "Clear", function() for i = #kids, 1, -1 do kids[i] = nil end end)
					rawset(sv, "_kids", kids)
					return sv
				end
				return U.stub()
			end
		end
		return function() return U.stub() end
	end })
end

function U.install_ui()
	_G.CScriptXmlInit = U.make_xml
	_G.CUIMessageBoxEx = function() return U.stub() end
	_G.Frect = function() return U.stub() end
	_G.vector2 = function() return U.stub() end
	_G.GetARGB = function() return 0 end
	_G.GetFontLetterica16Russian = function() return U.stub() end
	_G.GetFontLetterica18Russian = function() return U.stub() end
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
					local ti = rawget(self, "_ti") or U.stub()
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
					return U.stub()
				end
			end
			return nil
		end
		cls.__init = function(self) rawset(self, "_cb", {}) end
		-- static calls like CUIScriptWnd.OnKeyboard(self, ...) / CUIScriptWnd.Update(self)
		setmetatable(cls, { __index = function(_, k)
			if k == "OnKeyboard" then return function() return false end end
			if type(k) == "string" and k:find("^%u") then return function() end end
			return nil
		end })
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

function U.click(wnd, id, ev)
	local f = rawget(wnd, "_cb")[id .. "#" .. (ev or ui_events.BUTTON_CLICKED)]
	assert(f, "no callback " .. id)
	f()
end


function U.reset_requests()
	for i = #U.requested, 1, -1 do U.requested[i] = nil end
end

-- every requested node of `file` must exist in the XML at `xml_path`
function U.missing_nodes(file, xml_path)
	local f = io.open(xml_path, "rb")
	local paths = U.xml_paths(f:read("*a"))
	f:close()
	local missing = {}
	for _, r in ipairs(U.requested) do
		if r.file == file and not paths[r.path] then missing[#missing + 1] = r.path end
	end
	return missing
end

return U
