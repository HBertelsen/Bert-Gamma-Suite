-- Usage: luajit tests/zone_memory/run_tests.lua [test_file_pattern]
local this_dir = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = this_dir .. "/?.lua;" .. package.path

local H = require("harness")

local files = {
	"test_util",
	"test_model",
	"test_journal",
	"test_archive",
	"test_tracker_sim",
	"test_views",
	"test_ui_smoke",
	"test_invictus",
	"test_story",
	"test_progress",
	"test_remember_sim",
	"test_timer",
}

local filter = arg and arg[1]
local passed, failed, missing = 0, 0, 0
local failures = {}

for _, name in ipairs(files) do
	if (not filter) or name:find(filter, 1, true) then
		local path = this_dir .. "/" .. name .. ".lua"
		local f = io.open(path, "r")
		if not f then
			missing = missing + 1
		else
			f:close()
			H.unload_all()
			H.install_base()
			local ok, suite = pcall(dofile, path)
			if not ok then
				failed = failed + 1
				table.insert(failures, name .. " (load): " .. tostring(suite))
			else
				local names = {}
				for k in pairs(suite) do table.insert(names, k) end
				table.sort(names)
				for _, tname in ipairs(names) do
					H.unload_all()
					H.install_base()
					if tname ~= "setup" then
						local tok, err = xpcall(function()
							if suite.setup then suite.setup() end
							suite[tname]()
						end, debug.traceback)
						if tok then
							passed = passed + 1
							print("PASS " .. name .. "." .. tname)
						else
							failed = failed + 1
							print("FAIL " .. name .. "." .. tname)
							table.insert(failures, name .. "." .. tname .. ": " .. tostring(err))
						end
					end
				end
			end
		end
	end
end

for _, f in ipairs(failures) do
	print("\n--- " .. f)
end
print(string.format("\n%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
