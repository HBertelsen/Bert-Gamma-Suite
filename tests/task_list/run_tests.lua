local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/?.lua;" .. this_dir .. "/../lib/?.lua;" .. package.path
local H = require("harness")
-- Wide Minimap is optional for the addon; the tests load it to check the list sits on its map.
local function setup() H.set_root("task_list", "wide_minimap") end
setup()
local R = require("runner")
local ok = R.run(this_dir, { "test_core", "test_hud", "test_mcm" }, arg and arg[1], setup)
os.exit(ok and 0 or 1)
