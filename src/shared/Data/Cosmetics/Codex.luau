--!strict
-- What reading on in the Codex pays (Data/Codex, `goals`).

local make = require("./Builder")()
local add = make.add

local SOURCE = "Codex"

add(
	"TITLE",
	"title_page_turner",
	"Page Turner",
	"A paper-white nameplate. Just one more page.",
	SOURCE,
	{ 240, 232, 205 }
)
add(
	"FRAME",
	"frame_open_book",
	"Open Book",
	"A cream frame with a paper bird's book on top.",
	SOURCE,
	{ 235, 225, 195 },
	{ 120, 200, 215 }
)
add(
	"TITLE",
	"title_nosy_reader",
	"Nosy Reader",
	"A sky-blue nameplate for someone who reads the small notes, too.",
	SOURCE,
	{ 130, 205, 235 }
)
add(
	"TITLE",
	"title_no_blank_pages",
	"No Blank Pages",
	"A golden nameplate with a pencil. Every page has somebody on it.",
	SOURCE,
	{ 255, 215, 110 }
)
add(
	"TITLE",
	"title_giant_spotter",
	"Giant Spotter",
	"A mossy nameplate. You can't really miss them.",
	SOURCE,
	{ 150, 205, 120 }
)

return make.list
