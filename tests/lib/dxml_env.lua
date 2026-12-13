-- Loads modded exes' real DXML (dxml_core + slaxml from a local xray-monolith checkout) into the
-- mock engine, so XML patches can be tested on real parser output.
-- Returns COnXmlRead(file_name, xml_string) -> patched string, or nil (and a reason) when the
-- checkout is not there.
local H = require("harness")
local D = {}

D.MONOLITH = os.getenv("MONOLITH_SCRIPTS") or "/home/user/themrdemonized/xray-monolith/gamedata/scripts"

function D.available()
	local f = io.open(D.MONOLITH .. "/dxml_core.script", "r")
	if f then f:close() return true end
	return false
end

-- modxml: names of the modxml_*.script files DXML should find
function D.load(modxml)
	if not D.available() then return nil, "xray-monolith scripts not found at " .. D.MONOLITH end
	H.add_script_path(D.MONOLITH)
	local g = {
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
		AddScriptCallback = function(name) end,
	}
	for k, v in pairs(g) do _G[k] = v end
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
			local files = {}
			for _, n in ipairs(modxml or {}) do
				files[#files + 1] = { NameShort = function() return n .. ".script" end, Size = function() return 100 end }
			end
			return { Size = function() return #files end, GetAt = function(_, i) return files[i + 1] end }
		end }
	end
	rawset(_G, "ui_options_modded_exes", {})
	H.load_script("slaxml")
	H.load_script("dxml_core")
	return _G.COnXmlRead
end

return D
