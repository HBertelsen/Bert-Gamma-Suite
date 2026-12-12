-- Generic test runner: runner.run(test_dir, files, opts)
local R = {}
function R.run(test_dir, files, filter, setup_fn)
	local H = require("harness")
	local passed, failed, failures = 0, 0, {}
	for _, name in ipairs(files) do
		if (not filter) or name:find(filter, 1, true) then
			local path = test_dir .. "/" .. name .. ".lua"
			local f = io.open(path, "r")
			if f then
				f:close()
				H.unload_all()
				if setup_fn then setup_fn() end
				H.install_base()
				local ok, suite = pcall(dofile, path)
				if not ok then
					failed = failed + 1
					table.insert(failures, name .. " (load): " .. tostring(suite))
				else
					local names = {}
					for k in pairs(suite) do if k ~= "setup" then table.insert(names, k) end end
					table.sort(names)
					for _, tname in ipairs(names) do
						H.unload_all()
						if setup_fn then setup_fn() end
						H.install_base()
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
	for _, f in ipairs(failures) do print("\n--- " .. f) end
	print(string.format("\n%d passed, %d failed", passed, failed))
	return failed == 0
end
return R
