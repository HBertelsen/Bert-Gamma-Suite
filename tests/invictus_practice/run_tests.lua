local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/?.lua;" .. this_dir .. "/../lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("invictus_practice")
local R = require("runner")
local ok = R.run(this_dir, { "test_count", "test_time", "test_streak", "test_deaths", "test_timer", "test_stats_page", "test_inventory" }, arg and arg[1], function() H.set_root("invictus_practice") end)
os.exit(ok and 0 or 1)
