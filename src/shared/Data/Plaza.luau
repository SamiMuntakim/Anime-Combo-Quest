--!strict
-- The hub plaza: how big it is, how people walk in it and where everything
-- stands. Distances are canvas pixels. `x` runs along the street; a lane is how
-- far in front of the buildings someone stands, 0 at the back. The server and
-- every client walk people with the same `walk`, so only goals are sent.

export type Station = {
	id: string,
	x: number, -- where its middle is
	lane: number, -- where someone who uses it stands
	screen: string, -- the client screen it opens; it is only there if that can open
	name: string,
}

export type Home = {
	person: string, -- of Data/Townsfolk; the place in the list is the chapter
	x: number,
	from: number,
	to: number,
	lane: number,
}

local Plaza = {}

Plaza.WIDTH = 4650
Plaza.LANES = 60
Plaza.SPEED = 260 -- per second
Plaza.SPAWN = { x = 2248, lane = 34, spread = 150 }
-- Anyone this close can hit it.
Plaza.DUMMY = { x = 3763, lane = 16, reach = 130 }
Plaza.EMOTES = table.freeze({ "SMILE", "LAUGH", "LOVE", "WOW", "FIRE", "GG" }) :: { string }
Plaza.PODIUMS = table.freeze({
	{ board = "waves", x = 2897 },
	{ board = "stars", x = 3321 },
}) :: { { board: string, x: number } }

Plaza.STATIONS = table.freeze({
	{ id = "Auction", x = 330, lane = 14, screen = "Auction", name = "AUCTION" },
	{ id = "Shop", x = 910, lane = 14, screen = "Shop", name = "SHOP" },
	{ id = "Quests", x = 1434, lane = 14, screen = "Quests", name = "QUESTS" },
	{ id = "Altar", x = 1958, lane = 14, screen = "Summon", name = "SUMMON" },
	{ id = "Gate", x = 2333, lane = 14, screen = "Stages", name = "BATTLE" },
	{ id = "Leaders", x = 3109, lane = 14, screen = "Leaders", name = "BEST PLAYERS" },
	{ id = "Arena", x = 4277, lane = 14, screen = "Arena", name = "ARENA" },
}) :: { Station }

-- Between two stations is a yard of 270 pixels, for two homes: what a saved world
-- brings (client UI/Scenes/Plaza/Homes), and the person of Data/Townsfolk who comes
-- with it. `from` and `to` are as far as they walk; the same number is somebody who
-- stays put. The first two are next to the entrance.
Plaza.HOMES = table.freeze({
	{ person = "doc", x = 2576, from = 2545, to = 2612, lane = 10 },
	{ person = "pip", x = 2712, from = 2676, to = 2743, lane = 10 },
	{ person = "fortythree", x = 1741, from = 1712, to = 1712, lane = 12 },
	{ person = "snooze", x = 1605, from = 1610, to = 1610, lane = 8 },
	{ person = "pemberton", x = 1263, from = 1227, to = 1294, lane = 10 },
	{ person = "ladle", x = 3506, from = 3475, to = 3542, lane = 10 },
	{ person = "wallflower", x = 3642, from = 3606, to = 3673, lane = 12 },
	{ person = "lou", x = 3884, from = 3853, to = 3920, lane = 10 },
	{ person = "rust", x = 1127, from = 1096, to = 1163, lane = 8 },
	{ person = "bob", x = 4020, from = 3984, to = 4051, lane = 6 },
}) :: { Home }

-- Crease sits in the air beside the lamp between the Altar and the Gate, over
-- everybody's heads.
Plaza.PERCH = { person = "crease", x = 2133, lane = 0, up = 160 }

-- Two of the shop's featured skins, in the yard next to it.
Plaza.PEDESTALS = table.freeze({ 557, 693 }) :: { number }

-- Where someone at (x, lane) is after `seconds` of walking to a goal.
function Plaza.walk(x: number, lane: number, toX: number, toLane: number, seconds: number): (number, number)
	local dx, dy = toX - x, toLane - lane
	local far, step = math.sqrt(dx * dx + dy * dy), Plaza.SPEED * math.max(seconds, 0)
	if far <= step then
		return toX, toLane
	end
	return x + dx / far * step, lane + dy / far * step
end

return table.freeze(Plaza)
