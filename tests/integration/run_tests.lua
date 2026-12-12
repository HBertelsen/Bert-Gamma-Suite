local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../lib/?.lua;" .. package.path
local H = require("harness")
local function roots() H.set_root("zone_memory", "last_words", "acquaintances", "dreams") end
roots()
local R = require("runner")
local ok = R.run(this_dir, { "test_all" }, arg and arg[1], roots)
os.exit(ok and 0 or 1)
