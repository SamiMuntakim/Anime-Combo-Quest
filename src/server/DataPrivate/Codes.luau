--!strict
-- Promo codes. Server only, so nobody can read them out of the client.
--
-- `id` is the code itself in capitals. It works from `firstDay` (left out: from
-- the start) through `lastDay`, both UTC; before that nobody is told it exists.
-- Keep an expired code in this list for at least 28 days after its last day: the
-- gem limit looks its reward up again.

local list: { any } = {
	-- The public test and the first months.
	{
		id = "FIRSTCHAIN",
		lastDay = { 2027, 6, 30 },
		reward = { resources = { FREE_GEMS = 100 } },
	},
	{
		id = "HELLOCREASE",
		lastDay = { 2027, 3, 31 },
		reward = { resources = { GOLD = 1500 }, cosmetics = { "title_day_one" } },
	},
	{
		id = "SIXTEENHITS",
		lastDay = { 2027, 9, 30 },
		reward = { cosmetics = { "title_sixteen_hit_club" } },
	},
	{
		id = "TRAININGDAY",
		lastDay = { 2027, 6, 30 },
		reward = { resources = { GOLD = 1000, UNIT_XP = 500 } },
	},
	-- One for each event, printed in its announcement.
	{
		id = "EXTRANOODLES",
		firstDay = { 2027, 3, 3 },
		lastDay = { 2027, 3, 24 },
		reward = { resources = { GOLD = 1000 }, cosmetics = { "title_extra_noodles" } },
	},
	{
		id = "BACKWARDSISEDOC",
		firstDay = { 2027, 3, 31 },
		lastDay = { 2027, 4, 21 },
		reward = { resources = { GEAR_ORE = 60 } },
	},
	{
		id = "WINDYDAY",
		firstDay = { 2027, 4, 28 },
		lastDay = { 2027, 5, 19 },
		reward = { resources = { UNIT_XP = 750 } },
	},
	{
		id = "SHOESOFF",
		firstDay = { 2027, 5, 26 },
		lastDay = { 2027, 6, 16 },
		reward = { resources = { GOLD = 1000 } },
	},
	{
		id = "BELLYFLOP",
		firstDay = { 2027, 6, 23 },
		lastDay = { 2027, 7, 14 },
		reward = { resources = { GEAR_ORE = 60 } },
	},
	{
		id = "GHOSTSTORY",
		firstDay = { 2027, 7, 21 },
		lastDay = { 2027, 8, 11 },
		reward = { resources = { AWAKEN_MAT = 15 } },
	},
	{
		id = "EXTRALIFE",
		firstDay = { 2027, 8, 18 },
		lastDay = { 2027, 9, 8 },
		reward = { resources = { UNIT_XP = 750 } },
	},
	{
		id = "NOSCISSORS",
		firstDay = { 2027, 9, 29 },
		lastDay = { 2027, 10, 20 },
		reward = { resources = { GOLD = 1000 } },
	},
	{
		id = "TRICKORTREAT",
		firstDay = { 2027, 10, 27 },
		lastDay = { 2027, 11, 17 },
		reward = { resources = { AWAKEN_MAT = 15 } },
	},
	{
		id = "TICKTOCK",
		firstDay = { 2027, 11, 24 },
		lastDay = { 2027, 12, 15 },
		reward = { resources = { GEAR_ORE = 60 } },
	},
	{
		id = "SNOWLANTERN",
		firstDay = { 2027, 12, 22 },
		lastDay = { 2028, 1, 12 },
		reward = { resources = { GOLD = 1000 }, cosmetics = { "title_snowball_champion" } },
	},
	-- For milestones of the community.
	{
		id = "PSSST",
		firstDay = { 2027, 5, 12 },
		lastDay = { 2027, 12, 31 },
		reward = { resources = { UNIT_XP = 500 }, cosmetics = { "title_secret_handshake" } },
	},
	{
		id = "THANKYOU",
		firstDay = { 2027, 9, 15 },
		lastDay = { 2027, 12, 31 },
		reward = { resources = { FREE_GEMS = 100 } },
	},
}

local byId = {}
for _, def in list do
	assert(byId[def.id] == nil, `duplicate code {def.id}`)
	byId[def.id] = def
end

local Codes = { list = list }

-- Spaces around the code and small letters are fine.
function Codes.find(code: string): any
	return byId[string.upper(string.match(code, "^%s*(.-)%s*$") :: string)]
end

return table.freeze(Codes)
