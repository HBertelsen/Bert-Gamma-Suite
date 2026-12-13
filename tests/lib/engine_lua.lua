-- The game's Lua as the modded exes give it to scripts. xray-monolith
-- (src/xrServerEntities/script_storage.cpp, disable_os_funcs) removes os.execute, os.rename,
-- os.remove, os.exit and io.popen. Both test harnesses load game scripts with these
-- libraries, so a script that calls one fails in its tests as it would in the game.
-- Tests and harnesses themselves keep the full libraries.
local M = {}

M.MISSING = { os = { execute = true, rename = true, remove = true, exit = true }, io = { popen = true } }

local function lib(name)
	return setmetatable({}, {
		__index = function(_, k)
			if M.MISSING[name][k] then return nil end
			return rawget(_G, name)[k]
		end,
		-- a test may stub a function (os.time ...) through the script's view
		__newindex = function(_, k, v) rawget(_G, name)[k] = v end,
	})
end

M.os = lib("os")
M.io = lib("io")

return M
