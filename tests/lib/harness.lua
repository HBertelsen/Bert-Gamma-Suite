-- Zone Memory test harness: X-Ray style script loader + small mock engine.
-- Scripts are loaded like X-Ray does it: one environment per .script file, exposed as a
-- global named after the file, loaded lazily on first access.

local H = {}

local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
H.REPO = this_dir .. "/../.."
H.ROOT = H.REPO .. "/mods/zone_memory/gamedata"
H.ROOTS = { H.ROOT }

-- point the harness at a mod (and optionally more mods for integration tests)
function H.set_root(mod, ...)
	H.ROOT = H.REPO .. "/mods/" .. mod .. "/gamedata"
	H.ROOTS = { H.ROOT }
	for _, m in ipairs({ ... }) do table.insert(H.ROOTS, H.REPO .. "/mods/" .. m .. "/gamedata") end
end

function H.add_mod(mod)
	table.insert(H.ROOTS, H.REPO .. "/mods/" .. mod .. "/gamedata")
end
H.TMP = os.getenv("BZM_TMP") or "/tmp/claude-0/s/749406268754/scratchpad/bzm_test"
os.execute("mkdir -p '" .. H.TMP .. "'")

local dir_counter = 0
-- a fresh, empty, unique directory (ends with "/")
function H.fresh_dir(prefix)
	dir_counter = dir_counter + 1
	local d = string.format("%s/%s_%d_%d_%d/", H.TMP, prefix or "t", os.time(), math.floor(os.clock() * 1e6), dir_counter)
	os.execute("rm -rf '" .. d .. "' && mkdir -p '" .. d .. "'")
	return d
end

local loaded = {}
local extra_paths = {}

function H.add_script_path(dir) table.insert(extra_paths, dir) end

local function script_path(name)
	for _, root in ipairs(H.ROOTS) do
		local p = root .. "/scripts/" .. name .. ".script"
		local f = io.open(p, "r")
		if f then f:close() return p end
	end
	local p, f
	for _, d in ipairs(extra_paths) do
		p = d .. "/" .. name .. ".script"
		f = io.open(p, "r")
		if f then f:close() return p end
	end
	return nil
end

-- game scripts get the game's os and io (see engine_lua.lua)
local engine_lua = dofile(this_dir .. "/engine_lua.lua")
H.GAME_OS, H.GAME_IO = engine_lua.os, engine_lua.io

function H.load_script(name, force)
	if loaded[name] and not force then return loaded[name] end
	local path = script_path(name)
	assert(path, "script not found: " .. name)
	local f = assert(io.open(path, "r"))
	local src = f:read("*a")
	f:close()
	local chunk, err = loadstring(src, "@" .. name .. ".script")
	assert(chunk, err)
	local env = setmetatable({ os = H.GAME_OS, io = H.GAME_IO }, { __index = _G })
	env._M = env
	setfenv(chunk, env)
	loaded[name] = env
	rawset(_G, name, env)
	chunk()
	return env
end

function H.unload_all()
	for name in pairs(loaded) do
		rawset(_G, name, nil)
	end
	loaded = {}
end

-- lazy module loading through _G
setmetatable(_G, {
	__index = function(t, k)
		if type(k) == "string" and script_path(k) then
			return H.load_script(k)
		end
		return nil
	end,
})

---------------------------------------------------------------------------
-- translations: parse the addon's text XML files
---------------------------------------------------------------------------
H.strings = {}
function H.load_strings()
	H.strings = {}
	for _, root in ipairs(H.ROOTS) do
		local dir = root .. "/configs/text/eng"
		local p = io.popen("ls '" .. dir .. "' 2>/dev/null")
		for file in p:lines() do
			if file:match("%.xml$") then
				local f = io.open(dir .. "/" .. file, "r")
				local s = f:read("*a")
				f:close()
				for id, text in s:gmatch('<string%s+id="([^"]+)"%s*>%s*<text>(.-)</text>') do
					H.strings[id] = text
				end
			end
		end
		p:close()
	end
end

function H.tr(id)
	return H.strings[id] or id
end

---------------------------------------------------------------------------
-- logging
---------------------------------------------------------------------------
H.log = {}
function H.printf(fmt, ...)
	local ok, s = pcall(string.format, fmt, ...)
	s = ok and s or tostring(fmt)
	table.insert(H.log, s)
	if os.getenv("BZM_VERBOSE") then print("[log] " .. s) end
end

function H.log_contains(pat)
	for _, l in ipairs(H.log) do
		if l:find(pat, 1, true) then return true end
	end
	return false
end

---------------------------------------------------------------------------
-- minimal engine globals (extended by tests that need more)
---------------------------------------------------------------------------
function H.install_base()
	H.log = {}
	_G.printf = H.printf
	_G.game = _G.game or {}
	_G.game.translate_string = H.tr
	H.load_strings()
end

---------------------------------------------------------------------------
-- tiny assertion helpers
---------------------------------------------------------------------------
function H.eq(a, b, msg)
	if a ~= b then
		error((msg or "values differ") .. ": expected <" .. tostring(b) .. "> got <" .. tostring(a) .. ">", 2)
	end
end

function H.ok(v, msg)
	if not v then error(msg or "expected truthy", 2) end
end

function H.contains(s, sub, msg)
	if type(s) ~= "string" or not s:find(sub, 1, true) then
		error((msg or "missing substring") .. ": <" .. tostring(sub) .. "> in <" .. tostring(s) .. ">", 2)
	end
end

function H.not_contains(s, sub, msg)
	if type(s) == "string" and s:find(sub, 1, true) then
		error((msg or "unexpected substring") .. ": <" .. tostring(sub) .. "> in <" .. tostring(s) .. ">", 2)
	end
end

return H
