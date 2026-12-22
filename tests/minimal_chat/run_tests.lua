local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/?.lua;" .. this_dir .. "/../lib/?.lua;" .. package.path
local H = require("harness")
H.set_root("minimal_chat")
local R = require("runner")
local ok = R.run(this_dir, { "test_text", "test_mcm", "test_chat", "test_health", "test_rep", "test_task" }, arg and arg[1], function() H.set_root("minimal_chat") end)
os.exit(ok and 0 or 1)
