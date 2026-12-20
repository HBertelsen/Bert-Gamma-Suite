local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/?.lua;" .. this_dir .. "/../lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("loot_popups")
local R = require("runner")
local ok = R.run(this_dir, { "test_core", "test_pda", "test_mcm", "test_rarity", "test_colours" }, arg and arg[1], function() H.set_root("loot_popups") end)
os.exit(ok and 0 or 1)
