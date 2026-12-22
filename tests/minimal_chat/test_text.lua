-- Minimal Chat: the sender's name and the text, without the game's codes (bmc_text)
local H = require("harness")
local T = {}

function T.sender_loses_its_colon_codes_and_spaces()
	H.eq(bmc_text.sender("Item received:"), "Item received")
	H.eq(bmc_text.sender("  Wolf, Rookie Village "), "Wolf, Rookie Village")
	H.eq(bmc_text.sender("%c[255,250,218,94]Wolf%c[default] :"), "Wolf")
	H.eq(bmc_text.sender("Wolf\\nRookie Village"), "Wolf Rookie Village", "a sender is one line")
	H.eq(bmc_text.sender("Radio: 104.5"), "Radio: 104.5", "a colon inside stays")
end

function T.no_sender()
	H.eq(bmc_text.sender(nil), "")
	H.eq(bmc_text.sender(""), "")
	H.eq(bmc_text.sender("%c[default] "), "")
end

function T.text_loses_every_colour_code()
	H.eq(bmc_text.body("%c[default]Hi", false), "Hi")
	H.eq(bmc_text.body("Got %c[255,56,209,115]Medkit%c[default] x2", false), "Got Medkit x2")
	H.eq(bmc_text.body("%c[ui_gray_2]Named", false), "Named")
	H.eq(bmc_text.body("100%c done [really]", false), "100%c done [really]", "only whole codes go")
end

function T.text_keeps_its_colours_when_asked()
	local s = "Got %c[255,56,209,115]Medkit%c[default] x2"
	H.eq(bmc_text.body(s, true), s)
end

function T.line_breaks_at_the_ends_go_those_inside_stay()
	H.eq(bmc_text.body("\\n\\nOne\\nTwo\\n", false), "One\\nTwo")
	H.eq(bmc_text.body("%c[default]\\n One", true), "%c[default]One", "also behind a code")
	H.eq(bmc_text.body("\n One \n", false), "One")
end

function T.text_with_nothing_to_see_is_empty()
	H.eq(bmc_text.body(nil, false), "")
	H.eq(bmc_text.body("", true), "")
	H.eq(bmc_text.body("%c[default]\\n ", true), "", "codes and breaks only")
end

function T.shorten_keeps_what_fits()
	local function fits(n) return function(s) return #s <= n end end
	H.eq(bmc_text.shorten("Wolf", fits(4)), "Wolf")
	H.eq(bmc_text.shorten("Wolf, Rookie Village", fits(10)), "Wolf, Ro..")
	H.eq(bmc_text.shorten("Wolf, Rookie Village", fits(8)), "Wolf,..", "no space before the dots")
	H.eq(bmc_text.shorten("Wolf", fits(1)), "..", "never an endless loop")
end

return T
