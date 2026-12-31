--!strict
-- Crests: one emblem per unit, raised with Forge Ore. The late use for Ore, once the
-- team's gear is done. The player picks the crest and always gets what it says: Ore can
-- come in Robux bundles, so a crest is never rolled (PRD D-07). Another crest keeps the
-- level, so trying them all out costs nothing.

local Types = require("../Meta/Types")

type StatId = Types.StatId

export type CrestDef = {
	id: string, -- never reuse or rename; saved in profiles
	name: string,
	icon: string,
	tone: string,
	perLevel: { [StatId]: number }, -- HP / ATK / DEF: a share. Crit: added as is.
}

local Crests = {}

-- Ore for each level. Income is about 200 a day by then, part of it for gear.
Crests.COSTS = { 150, 350, 700, 1200, 2000 }
Crests.MAX = #Crests.COSTS

-- All about as strong as each other: 4 to 7% power at the top (tests/meta/crests).
Crests.list = {
	{ id = "bear", name = "Bear Crest", icon = "HEART", tone = "green", perLevel = { HP = 0.024 } },
	{ id = "tiger", name = "Tiger Crest", icon = "WEAPON", tone = "red", perLevel = { ATK = 0.024 } },
	{ id = "turtle", name = "Turtle Crest", icon = "SNAIL_SHELL", tone = "blue", perLevel = { DEF = 0.037 } },
	{
		id = "hawk",
		name = "Hawk Crest",
		icon = "BOLT",
		tone = "gold",
		perLevel = { CRIT_RATE = 0.024, CRIT_DMG = 0.05 },
	},
	{ id = "wolf", name = "Wolf Crest", icon = "STAR", tone = "violet", perLevel = { ATK = 0.014, DEF = 0.015 } },
	{
		id = "dragon",
		name = "Dragon Crest",
		icon = "CROWN",
		tone = "teal",
		perLevel = { HP = 0.009, ATK = 0.009, DEF = 0.009 },
	},
} :: { CrestDef }

Crests.byId = {} :: { [string]: CrestDef }
for _, def in Crests.list do
	Crests.byId[def.id] = def
end

-- What it adds at a level. Nothing for a crest that isn't in the game.
function Crests.bonuses(id: string?, level: number?): { [StatId]: number }
	local def = Crests.byId[id or ""]
	local out: { [StatId]: number } = {}
	if def then
		for stat, amount in def.perLevel do
			out[stat] = amount * math.clamp(level or 0, 0, Crests.MAX)
		end
	end
	return out
end

return table.freeze(Crests)
