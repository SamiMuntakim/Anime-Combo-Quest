--!strict
-- What The Margins give for getting far (MILESTONES in Data/Margins).

local make = require("./Builder")()
local add = make.add

local SOURCE = "The Margins"

add("TITLE", "title_margin_doodler", "Margin Doodler", "A paper nameplate with a red line down the side.", SOURCE, {
	245,
	225,
	190,
})
add(
	"TRAIL",
	"trail_ink_drops",
	"Ink Drops",
	"Blue ink drips behind your unit. It says it's washable.",
	SOURCE,
	{ 70, 95, 215 },
	{ 170, 195, 255 }
)
add(
	"FRAME",
	"frame_torn_page",
	"Torn Page",
	"A cream paper frame with a red pencil line and folded corners.",
	SOURCE,
	{ 236, 224, 190 },
	{ 226, 84, 84 }
)
add("TITLE", "title_smudge_proof", "Smudge-Proof", "An ink-blue nameplate. Nothing sticks to you.", SOURCE, {
	120,
	150,
	250,
})
add("TITLE", "title_off_the_page", "Off the Page", "A bright pink nameplate for ten whole smudges.", SOURCE, {
	255,
	125,
	185,
})

return make.list
