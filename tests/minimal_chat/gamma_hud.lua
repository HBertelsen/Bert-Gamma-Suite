-- G.A.M.M.A.'s HUD in the lower left corner for the tests: the body health panel made of custom
-- statics (zzz_player_injuries.script), the radiation bar (ui_sidhud_mcm.script) and the engine's
-- fire mode, ammo and psi bar. The windows are the strict ones of bmc_engine.
local H = require("harness")
local E = require("bmc_engine")
local U = require("ui_mock")
local G = {}

local PARTS = { "head", "torso", "leftarm", "rightarm", "leftleg", "rightleg" }
G.NAMES = { "body_health_system", "bhs_stamina_bar", "bhs_health_bar" }
for _, p in ipairs(PARTS) do
	table.insert(G.NAMES, "bhs_health_" .. p .. "_bar")
	table.insert(G.NAMES, "bhs_health_" .. p .. "_bar_green")
end

-- HUDUpdate: a static that is missing is made; one that is there is left as it is
local function panel_update()
	for _, n in ipairs(G.NAMES) do
		n = n .. G.suffix
		if not G.statics[n] then G.statics[n] = E.static(0, 611, 168, 154) end
	end
end

-- the H key takes them all away; they are made anew after it
function G.press_h() G.statics = {} end

function G.engine_hud()
	G.states = {
		m_ui_weapon_cur_ammo = E.text(64, 725, 24, 37, "letterica16"),
		m_fire_mode = E.text(14, 725, 24, 37, "letterica16"),
		m_back = E.static(12, 728, 138, 16),
		m_ui_psy_bar_show = true,
	}
end

function G.new_level()
	G.statics, G.rendered = {}, {}
	G.engine_hud()
	local rad = E.static(13, 38, 80, 9)
	rawset(_G, "ui_sidhud_mcm", { HUD = { radhealthwindow = rad, Refresh = function() rad:Show(true) end } })
	G.rad = rad
	G.psy = 0 / 0 -- the engine does not set it
end

-- another resolution in the middle of a level: the engine makes its own HUD anew, G.A.M.M.A.'s
-- panel keeps the set of statics it chose when the save was loaded
function G.resolution(w, h)
	G.w, G.h = w, h
	G.engine_hud()
end

-- the frames of `ms` milliseconds: the scripts' update, then the windows, then it is drawn
function G.play(ms)
	for _ = 1, math.max(1, math.floor((ms or 16) / 16)) do
		G.now = G.now + 16
		if G.gamma then panel_update() end
		if G.now - G.started > 1000 and G.psy ~= G.psy then G.psy = G.psy_health end
		for w in pairs(G.rendered) do w:Update() end
		for n, s in pairs(G.statics) do
			if s.shown then G.seen[n] = true end
		end
	end
end

function G.leave_level()
	for _, fn in ipairs(E.callbacks.actor_on_net_destroy or {}) do fn() end
end

function G.enter_level()
	G.new_level()
	G.started = G.now
	for _, fn in ipairs(E.callbacks.actor_on_first_update or {}) do fn() end
end

function G.options(values)
	for k, v in pairs(values) do E.mcm[k] = v end
	for _, fn in ipairs(E.callbacks.on_option_change or {}) do fn() end
end

-- AmmoCheck (Mags Redux): hides the ammo by turning its place around, and back
function G.ammo_check(hide)
	local w = G.states.m_ui_weapon_cur_ammo
	local p = w:GetWndPos()
	if hide == (p.x > 0) then w:SetWndPos(vector2():set(-p.x, p.y)) end
end

-- o.mcm: the options; o.no_gamma: Anomaly alone; o.text_mode: the panel as text; o.w, o.h: screen
function G.boot(o)
	o = o or {}
	U.install_ui()
	U.reset_requests()
	G.now, G.started, G.seen, G.hud_draw = 100000, 100000, {}, true
	G.text_mode = o.text_mode
	G.gamma, G.suffix, G.psy_health = not o.no_gamma, o.suffix or "", 1
	_G.time_global = function() return G.now end
	G.w, G.h = o.w or 1920, o.h or 1080
	_G.device = function() return { width = G.w, height = G.h } end
	_G.get_console_cmd = function(_, name) return name ~= "hud_draw" or G.hud_draw end
	_G.get_hud = function()
		return {
			GetCustomStatic = function(_, n)
				local s = G.statics[n]
				return s and { wnd = function() return s end } or nil
			end,
			AddDialogToRender = function(_, w) G.rendered[w] = true end,
			RemoveDialogToRender = function(_, w) G.rendered[w] = nil end,
		}
	end
	_G.CScriptXmlInit = E.make_xml
	rawset(_G, "ActorMenu", { get_maingame = function() return { m_ui_hud_states = G.states } end })
	_G.db = { actor = {
		health = 1, power = 1, radiation = 0,
		alive = function() return true end,
		cast_Actor = function() return { conditions = function() return { GetPsyBar = function() return G.psy end } end } end,
	} }
	local full = { head = 11, torso = 11, leftarm = 5, rightarm = 5, leftleg = 5, rightleg = 5 }
	local p = { health = {}, maxhp = full, timedhp = {}, preview = { health = {}, bonus = {} } }
	for k, v in pairs(full) do p.health[k], p.timedhp[k] = v, 0 end
	G.body = p
	rawset(_G, "zzz_player_injuries", G.gamma and p or false)
	rawset(_G, "zzz_player_injuries_mcm", G.gamma and { get_config = function(k)
		return k == "TEXT_BASED_PATCH" and (G.text_mode or false)
	end } or false)
	G.new_level()
	H.unload_all() -- the game loads the scripts anew with each save
	E.boot({ mcm = o.mcm })
	ui_bmc_health.on_game_start()
	G.enter_level()
end

return G
