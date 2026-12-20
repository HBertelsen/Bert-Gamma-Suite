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
	_G.db = { actor = {} }
	E.new_session()
end

-- a fresh Lua state: the game's scripts are loaded again and on_game_start runs
function E.new_session()
	H.unload_all()
	E.normal, E.post = {}, {}
	bip_invictus_practice.on_game_start()
end

function E.fire(name, ...) SendScriptCallback(name, ...) end

function E.new_game()
	E.new_session()
	E.fire("actor_on_first_update", {}, 0)
end

function E.save()
	local m = {}
	E.fire("save_state", m)
	return m
end

function E.load(m)
	E.new_session()
	E.fire("load_state", copy(m))
	E.fire("actor_on_first_update", {}, 0)
end

function E.die()
	local flags = { ret_value = true }
	E.fire("actor_on_before_death", 0, flags)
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

return E
