-- Persistent Favorites: MCM defaults and texts
local H = require("harness")
local T = {}

function T.defaults()
	_G.ui_mcm = nil
	local o = bpf_mcm.opts()
	H.eq(o.favorites, true); H.eq(o.junk, true); H.eq(o.clear, false)
	local ids = {}
	for _, x in ipairs(bpf_mcm.on_mcm_load().gr) do
		if x.type == "check" then ids[x.id] = x.def end
	end
	H.eq(ids.favorites, true); H.eq(ids.junk, true); H.eq(ids.clear, false)
end

function T.every_option_has_text()
	H.load_strings()
	H.ok(H.strings.ui_mcm_menu_persistent_favorites, "menu name")
	for _, x in ipairs(bpf_mcm.on_mcm_load().gr) do
		if x.type ~= "line" then
			local id = x.text or ("ui_mcm_persistent_favorites_" .. x.id)
			H.ok(H.strings[id], "text for " .. id)
		end
	end
	local f = assert(io.open(H.ROOT .. "/configs/text/eng/ui_st_bpf.xml", "rb"))
	local s = f:read("*a"); f:close()
	H.ok(not s:find("[\128-\255]"), "ASCII")
end

return T
