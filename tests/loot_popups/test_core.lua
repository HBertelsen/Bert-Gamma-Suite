-- Lightweight Loot Popups: llp_core.pda_text, the text of one PDA chat message.
local H = require("harness")
local T = {}

local NAMES = {
	bandage = "Bandage", medkit = "Medkit", ammo_545 = "5.45x39 PS",
	hide_boar = "Boar hide", walkie = "Walkie-talkie",
	prt_i_resistors = "Resistors", prt_i_transistors = "Transistors", prt_i_fasteners = "Fasteners",
}

local function cfg(max_items)
	return {
		name_of = function(sec) return NAMES[sec] or sec end,
		str = { dis = "disassembled", strip = "field stripped", more = "+ %d more",
			money_in = "+%d RU", money_out = "-%d RU" },
		max_items = max_items,
		nl = "|", -- readable line breaks in the expectations
	}
end

local function row(sec, n, extra)
	local b = { kind = "row", sec = sec, n = n or 1 }
	for k, v in pairs(extra or {}) do b[k] = v end
	return b
end

function T.loose_items_share_one_line_in_loot_order()
	H.eq(llp_core.pda_text({ row("medkit"), row("bandage", 3), row("ammo_545", 30) }, cfg()),
		"Medkit, Bandage x3, 5.45x39 PS x30")
end

function T.same_item_from_several_flushes_is_counted_once()
	local blocks = { row("bandage", 2), row("medkit"), row("bandage", 1) }
	H.eq(llp_core.pda_text(blocks, cfg()), "Bandage x3, Medkit")
end

function T.pelts_keep_their_quality_apart()
	local blocks = { row("hide_boar", 1, { variant = "73%" }), row("hide_boar", 1, { variant = "41%" }),
		row("hide_boar", 1, { variant = "73%" }) }
	H.eq(llp_core.pda_text(blocks, cfg()), "Boar hide 73% x2, Boar hide 41%")
end

function T.labelled_rows_are_never_merged()
	local blocks = { row(nil, 1, { label = "+500 RU" }), row(nil, 1, { label = "+500 RU" }) }
	H.eq(llp_core.pda_text(blocks, cfg()), "+500 RU, +500 RU")
end

function T.groups_get_their_own_line_with_parts()
	local blocks = {
		{ kind = "group", gkind = "dis", name = "Walkie-talkie", sec = "walkie",
			parts = { { "prt_i_resistors", 1 }, { "prt_i_transistors", 2 } } },
		row("bandage"),
	}
	H.eq(llp_core.pda_text(blocks, cfg()), "Walkie-talkie - disassembled: Resistors, Transistors x2|Bandage")
end

function T.field_strip_groups_use_their_word()
	local blocks = { { kind = "group", gkind = "strip", name = "AK-74", parts = { { "prt_i_fasteners", 1 } } } }
	H.eq(llp_core.pda_text(blocks, cfg()), "AK-74 - field stripped: Fasteners")
end

function T.item_line_sits_where_the_first_item_was()
	local blocks = {
		{ kind = "text", lines = { { text = "Loot popup preview" } } },
		row("bandage", 3),
		{ kind = "group", gkind = "dis", name = "Walkie-talkie", parts = { { "prt_i_resistors", 1 } } },
		row("medkit"),
	}
	H.eq(llp_core.pda_text(blocks, cfg()),
		"Loot popup preview|Bandage x3, Medkit|Walkie-talkie - disassembled: Resistors")
end

function T.long_lists_end_with_n_more()
	local blocks = {}
	for i = 1, 5 do blocks[i] = row("item_" .. i) end
	H.eq(llp_core.pda_text(blocks, cfg(3)), "item_1, item_2, item_3 + 2 more")
	local g = { kind = "group", gkind = "dis", name = "Box", parts = {} }
	for i = 1, 4 do g.parts[i] = { "p" .. i, 1 } end
	H.eq(llp_core.pda_text({ g }, cfg(2)), "Box - disassembled: p1, p2 + 2 more")
end

function T.exactly_max_items_has_no_more()
	local blocks = { row("a"), row("b"), row("c") }
	H.eq(llp_core.pda_text(blocks, cfg(3)), "a, b, c")
end

function T.default_limit_and_line_break()
	local blocks = {}
	for i = 1, llp_core.PDA_MAX_ITEMS + 1 do blocks[i] = row("i" .. i) end
	local c = cfg()
	c.nl = nil
	c.max_items = nil
	local text = llp_core.pda_text({ { kind = "text", lines = { { text = "x" } } }, unpack(blocks) }, c)
	H.contains(text, "x\\n", "lines are joined with the game's backslash-n")
	H.contains(text, "+ 1 more")
end

function T.nothing_to_say_is_nil()
	H.eq(llp_core.pda_text({}, cfg()), nil)
	H.eq(llp_core.pda_text({ { kind = "text", lines = { { text = "" } } } }, cfg()), nil)
	H.eq(llp_core.pda_text({ { kind = "group", gkind = "dis", name = "X", parts = {} } }, cfg()), nil)
end

return T
