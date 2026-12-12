local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/../lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("last_words")
local R = require("runner")
local ok = R.run(this_dir, { "test_story", "test_sim" }, arg and arg[1], function() H.set_root("last_words") end)
os.exit(ok and 0 or 1)
