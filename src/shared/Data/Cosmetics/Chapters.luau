--!strict
-- What the star chests of chapters 3 to 10 hold: a title, a frame and a recolor
-- for each world. Data/Story/<World> hands them out; until it does, nobody is
-- told they can be won (Meta/Domains/Loadout).

local make = require("./Builder")()
local add, skin = make.add, make.skin

local function from(chapter: number): string
	return `Chapter {chapter} star chest`
end

-- Palebell Court
add(
	"TITLE",
	"title_palebell_court",
	"Bell Ringer",
	"A pale mint nameplate with a silver bell. Case closed.",
	from(3),
	{ 175, 235, 205 }
)
add(
	"FRAME",
	"frame_palebell_court",
	"Palebell",
	"A moonlit mint frame with a bell on top.",
	from(3),
	{ 130, 190, 170 },
	{ 245, 250, 235 }
)
skin(
	"jade_empress",
	"palebell",
	"Palebell Empress",
	"A soft lilac dress and gray-streaked hair, neatly filed under L.",
	from(3),
	{ -60, 0.45, 1.65 }
)

-- Midnight Railway
add(
	"TITLE",
	"title_midnight_railway",
	"Night Conductor",
	"A steel-blue nameplate with a train wheel. Mind the gap.",
	from(4),
	{ 115, 145, 215 }
)
add(
	"FRAME",
	"frame_midnight_railway",
	"Midnight Express",
	"A night-blue frame with a row of lit windows and a wheel on top.",
	from(4),
	{ 40, 50, 100 },
	{ 255, 205, 105 }
)
skin(
	"lightning_avenger",
	"midnight_railway",
	"Railway Avenger",
	"Indigo hair and trousers and a plum belt, dressed for the last train.",
	from(4),
	{ 30, 1.2, 1 }
)

-- Cursebound Academy
add(
	"TITLE",
	"title_cursebound_academy",
	"Teacher's Trouble",
	"An ink-purple nameplate with a scroll. See me after class.",
	from(5),
	{ 175, 100, 215 }
)
add(
	"FRAME",
	"frame_cursebound_academy",
	"Crossed-Out Name",
	"A bruise-purple frame with a jagged edge and a scroll on top.",
	from(5),
	{ 90, 40, 115 },
	{ 215, 245, 120 }
)
skin(
	"limitless_frost",
	"cursebound",
	"Cursebound Frost",
	"Lilac-pink hair and a wine-purple uniform. The school rules say no.",
	from(5),
	{ 60, 1.5, 1.4 }
)

-- The Last Rampart
add(
	"TITLE",
	"title_last_rampart",
	"Wall Watcher",
	"A stone-brown nameplate built like a wall, with a tower on it.",
	from(6),
	{ 200, 175, 135 }
)
add(
	"FRAME",
	"frame_last_rampart",
	"The Wall",
	"A brick frame with a watchtower on top. Nothing gets over it.",
	from(6),
	{ 125, 105, 90 },
	{ 175, 155, 130 }
)
skin(
	"black_wolf",
	"last_rampart",
	"Rampart Wolf",
	"Olive armor and a moss-brown cape for a long watch.",
	from(6),
	{ -179, 1.65, 1.19 }
)

-- Capeline City
add(
	"TITLE",
	"title_capeline_city",
	"Licensed Hero",
	"A hero-blue striped nameplate with a mask. License included.",
	from(7),
	{ 80, 165, 255 }
)
add(
	"FRAME",
	"frame_capeline_city",
	"Hero License",
	"A blue and yellow candy-striped frame with a mask on top.",
	from(7),
	{ 35, 105, 225 },
	{ 255, 220, 65 }
)
skin(
	"tidebreaker",
	"capeline",
	"Capeline Breaker",
	"An indigo hat, a sky-blue vest and lime-green shorts. Heroes don't match.",
	from(7),
	{ -150, 1.05, 1.15 }
)

-- Cloudpeak Tournament
add(
	"TITLE",
	"title_cloudpeak_tournament",
	"Ring Out",
	"A bright cloud-blue nameplate with a mountain top. Watch the edge!",
	from(8),
	{ 150, 215, 250 }
)
add(
	"FRAME",
	"frame_cloudpeak_tournament",
	"Cloudpeak",
	"An orange frame with a white wave and a snowy mountain on top.",
	from(8),
	{ 235, 130, 45 },
	{ 250, 250, 255 }
)
skin(
	"orange_fox_ninja",
	"cloudpeak",
	"Cloudpeak Fox",
	"Sky-blue hair and pale turquoise pants, straight off the mountain.",
	from(8),
	{ 150, 0.5, 1.15 }
)

-- Eclipse Keep
add(
	"TITLE",
	"title_eclipse_keep",
	"Keeper of the Dark",
	"A dusky red nameplate with a black sun. It's cozier than it looks.",
	from(9),
	{ 215, 85, 105 }
)
add(
	"FRAME",
	"frame_eclipse_keep",
	"Black Sun",
	"A near-black frame with a thin gold line and an eclipse on top.",
	from(9),
	{ 38, 28, 46 },
	{ 255, 185, 80 }
)
skin(
	"shrine_tyrant",
	"eclipse",
	"Eclipse Tyrant",
	"A dark indigo sash and deep green trousers, for evenings at the keep.",
	from(9),
	{ -90, 1.5, 0.8 }
)

-- The Blank Page
add(
	"TITLE",
	"title_blank_page",
	"To Be Continued",
	"A paper-white nameplate with a pencil. The story goes on.",
	from(10),
	{ 240, 240, 235 }
)
add(
	"FRAME",
	"frame_blank_page",
	"The Blank Page",
	"A paper frame with folded corners and a pencil on top. Draw your own.",
	from(10),
	{ 238, 236, 228 },
	{ 120, 125, 140 }
)
skin(
	"yellow_flash",
	"blank_page",
	"Unfinished Flash",
	"White hair and gray clothes. Somebody forgot to color this one in.",
	from(10),
	{ 0, 0.02, 1.15 }
)

return make.list
