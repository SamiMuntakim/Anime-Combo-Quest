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

local Plaza = {}

Plaza.WIDTH = 3600
Plaza.LANES = 60
Plaza.SPEED = 260 -- per second
Plaza.SPAWN = { x = 1745, lane = 34, spread = 150 }
-- Anyone this close can hit it.
Plaza.DUMMY = { x = 2830, lane = 16, reach = 130 }
Plaza.EMOTES = table.freeze({ "SMILE", "LAUGH", "LOVE", "WOW", "FIRE", "GG" }) :: { string }
Plaza.PODIUMS = table.freeze({
	{ board = "waves", x = 2143 },
	{ board = "stars", x = 2567 },
}) :: { { board: string, x: number } }

Plaza.STATIONS = table.freeze({
	{ id = "Auction", x = 330, lane = 14, screen = "Auction", name = "AUCTION" },
	{ id = "Shop", x = 740, lane = 14, screen = "Shop", name = "SHOP" },
	{ id = "Quests", x = 1080, lane = 14, screen = "Quests", name = "QUESTS" },
	{ id = "Altar", x = 1455, lane = 14, screen = "Summon", name = "SUMMON" },
	{ id = "Gate", x = 1830, lane = 14, screen = "Stages", name = "BATTLE" },
	{ id = "Leaders", x = 2355, lane = 14, screen = "Leaders", name = "BEST PLAYERS" },
	{ id = "Arena", x = 3230, lane = 14, screen = "Arena", name = "ARENA" },
}) :: { Station }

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
