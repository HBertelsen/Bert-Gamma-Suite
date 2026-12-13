-- Task List: the HUD list in a fake engine.
local H = require("harness")
local E = require("btl_engine")
local T = {}

function T.setup()
	H.unload_all()
	E.install()
end

function T.shows_the_active_task_first()
	E.add_task("a", { title = "Kill the bandit leader", priority = 5 })
	E.add_task("b", { title = "Find the stash", active = true })
	E.load()
	local s = E.shown()
	H.eq(#s, 2, "two lines")
	H.eq(s[1].text, "Find the stash")
	H.eq(s[2].text, "Kill the bandit leader")
	H.ok(s[1].color.a > s[2].color.a, "the active line is brighter")
end

function T.completed_and_failed_tasks_are_not_shown()
	E.add_task("done", { title = "Done", status = "completed", state = "completed" })
	E.add_task("failed", { title = "Failed", status = "fail", state = "fail" })
	-- task_manager marks a task before the engine does: its own status counts too
	E.add_task("marked", { title = "Marked", status = "completed" })
	E.add_task("gone", { title = "Gone", gone = true })
	E.add_task("open", { title = "Open" })
	E.load()
	local s = E.shown()
	H.eq(#s, 1, "only the open task")
	H.eq(s[1].text, "Open")
end

function T.new_and_finished_tasks_update_within_a_second()
	E.load()
	H.eq(#E.shown(), 0)
	E.add_task("new", { title = "New task" })
	E.advance(999)
	H.eq(#E.shown(), 0, "not before a second")
	E.advance(1)
	H.eq(#E.shown(), 1, "after a second")
	E.remove_task("new")
	E.advance(1000)
	H.eq(#E.shown(), 0, "gone")
end

function T.hidden_while_the_hud_is_hidden()
	E.add_task("a", { title = "A" })
	E.add_task("b", { title = "B" })
	E.load()
	E.hud_shown = false
	E.frame()
	for _, r in ipairs(btl_task_list.HUD.rows) do H.eq(r:IsShown(), false) end
	for _, s in ipairs(btl_task_list.HUD.shadows) do H.eq(s:IsShown(), false) end
	E.hud_shown = true
	E.frame()
	H.eq(#E.shown(), 2)
end

function T.keeps_its_place_until_the_next_load()
	E.add_task("a", { title = "A" })
	E.load()
	local y = E.shown()[1].pos.y
	E.mcm["wide_minimap/height"] = 40
	E.callbacks.on_option_change()
	E.advance(1000)
	H.eq(E.shown()[1].pos.y, y, "same place until a load")
	E.load()
	H.ok(E.shown()[1].pos.y < y, "higher above the taller map after a load")
end

function T.switched_off_shows_nothing()
	E.mcm["task_list/enabled"] = false
	E.add_task("a", { title = "A", active = true })
	E.load()
	E.advance(1000)
	H.eq(#E.shown(), 0)
end

-- the HUD keeps a pointer to the window; a load frees the old Lua state, so the window must be
-- taken off the HUD when the actor goes (quickload on the same level)
function T.a_load_leaves_one_list_on_the_hud()
	E.add_task("a", { title = "A" })
	E.load()
	H.eq(E.windows_on_hud(), 1)
	E.load()
	H.eq(E.windows_on_hud(), 1, "the old list was taken off the HUD")
	E.callbacks.actor_on_net_destroy()
	H.eq(E.windows_on_hud(), 0, "none after the actor is gone")
end

-- an error while the list is built or read is logged and the game carries on
function T.errors_are_logged_not_thrown()
	E.add_task("a", { title = "A" })
	local real = _G.task_manager
	_G.task_manager = { get_task_manager = function() error("boom") end }
	E.load()
	E.advance(1000)
	H.ok(H.log_contains("!BTL"), "logged")
	_G.task_manager = real
	E.advance(1000)
	H.eq(#E.shown(), 1, "works again once the error is gone")
	_G.CScriptXmlInit = function() error("no xml") end
	E.load()
	H.ok(H.log_contains("!BTL"), "a failed build is logged")
	E.callbacks.on_option_change()
end

return T
