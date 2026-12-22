--!strict
-- Promo codes. Server only, so nobody can read them out of the client.
--
-- `id` is the code itself in capitals. Keep an expired code in this list for at
-- least 28 days after its last day: the gem limit looks its reward up again.

local list = {
	{
		id = "FIRSTCHAIN",
		lastDay = { 2027, 3, 31 }, -- the last UTC day it works
		reward = { resources = { FREE_GEMS = 100 } },
	},
	{
		id = "SIXTEENHITS",
		lastDay = { 2027, 6, 30 },
		reward = { cosmetics = { "title_sixteen_hit_club" } },
	},
	{
		id = "SNOWLANTERN",
		lastDay = { 2027, 1, 13 },
		reward = { resources = { GOLD = 1000 }, cosmetics = { "title_snowball_champion" } },
	},
	{
		id = "TRAININGDAY",
		lastDay = { 2027, 3, 31 },
		reward = { resources = { GOLD = 1000, UNIT_XP = 500 } },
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
