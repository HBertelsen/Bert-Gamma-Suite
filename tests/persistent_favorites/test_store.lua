-- Persistent Favorites: the list file
local H = require("harness")
local T = {}

local function lists(fav, junk)
	local t = { fav = {}, junk = {} }
	for _, s in ipairs(fav or {}) do t.fav[s] = true end
	for _, s in ipairs(junk or {}) do t.junk[s] = true end
	return t
end

local function same(a, b)
	for _, k in ipairs({ "fav", "junk" }) do
		for s in pairs(a[k]) do H.ok(b[k][s], k .. " " .. s .. " missing") end
		for s in pairs(b[k]) do H.ok(a[k][s], k .. " " .. s .. " extra") end
	end
end

function T.round_trip()
	local l = lists({ "medkit", "bandage" }, { "vodka" })
	local text = bpf_store.serialize(l)
	H.eq(text, "fav bandage\nfav medkit\njunk vodka\n", "sorted, one per line")
	same(bpf_store.parse(text), l)
end

function T.ignores_bad_lines()
	local l = bpf_store.parse("# a comment\n\nfav medkit\nfoo bar\nfav\n  junk  vodka  \r\n")
	same(l, lists({ "medkit" }, { "vodka" }))
end

function T.exclusive_on_parse()
	local l = bpf_store.parse("junk medkit\nfav medkit\n")
	same(l, lists({ "medkit" }, {}))
end

function T.missing_file_is_nil()
	H.eq(bpf_store.read(H.fresh_dir("bpf") .. "none.txt"), nil)
end

function T.write_and_read_back()
	local p = H.fresh_dir("bpf") .. "bpf_favorites.txt"
	H.ok(bpf_store.write(p, lists({ "medkit" }, { "vodka" })))
	same(bpf_store.read(p), lists({ "medkit" }, { "vodka" }))
end

function T.write_keeps_bak()
	local p = H.fresh_dir("bpf") .. "bpf_favorites.txt"
	bpf_store.write(p, lists({ "medkit" }))
	bpf_store.write(p, lists({ "bandage" }))
	same(bpf_store.read(p .. ".bak"), lists({ "medkit" }))
	same(bpf_store.read(p), lists({ "bandage" }))
end

function T.bak_used_when_main_missing()
	local p = H.fresh_dir("bpf") .. "bpf_favorites.txt"
	bpf_store.write(p, lists({ "medkit" }))
	bpf_store.write(p, lists({ "bandage" }))
	os.remove(p)
	same(bpf_store.read(p), lists({ "medkit" }))
end

return T
