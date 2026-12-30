--!strict
-- Teams a player might really have, from the live roster: what a stage must
-- be fair to, besides Ladder.CREW. Each has a plan, none is a silly one, and
-- some stand in a mediocre order. Slots 1 and 3 are the front row.
-- The last three are what the players of tools/economy_sim end up with: the best
-- rarities they pulled, no tank. Such teams get stuck where the others don't.
-- `quick` marks the few that the tests play; tools/team_check plays all of them.

export type Team = { name: string, about: string, units: { string }, quick: boolean? }

local Panel: { Team } = {
	{
		name = "Crew",
		about = "four Rares with a tank and a healer (Ladder.CREW)",
		units = { "iron_monk", "gale_ronin", "venom_shade", "lotus_sage" },
	},
	{
		name = "Starters",
		about = "the four free heroes (Profile.STARTERS): long chains, no tank, no healer",
		units = { "orange_fox_ninja", "crimson_crow", "tidebreaker", "lightning_avenger" },
		quick = true,
	},
	{
		name = "Wall",
		about = "tank and healer, one Legendary",
		units = { "iron_monk", "shrine_tyrant", "crimson_crow", "cherry_blossom_medic" },
	},
	{
		name = "NoHealer",
		about = "a tank, nobody heals",
		units = { "iron_monk", "lightning_avenger", "gale_ronin", "crimson_crow" },
	},
	{
		name = "Summons",
		about = "no tank, sturdy healer in front",
		units = { "jade_empress", "gale_ronin", "shrine_tyrant", "crimson_crow" },
	},
	{
		name = "Foxtide",
		about = "no tank, healer in the back",
		units = { "tidebreaker", "orange_fox_ninja", "yellow_flash", "jade_empress" },
		quick = true,
	},
	{
		name = "AllDamage",
		about = "four attackers, no tank, no healer",
		units = { "black_wolf", "shrine_tyrant", "tidebreaker", "lightning_avenger" },
		quick = true,
	},
	{
		name = "Mythics",
		about = "two Mythics, a healer, no tank",
		units = { "black_wolf", "limitless_frost", "tidebreaker", "lotus_sage" },
		quick = true,
	},
	{
		name = "Frost",
		about = "one Mythic in the crew",
		units = { "iron_monk", "limitless_frost", "gale_ronin", "lotus_sage" },
	},
	{
		name = "Control",
		about = "Stun, Charm, Silence",
		units = { "limitless_frost", "venom_shade", "jade_empress", "crimson_crow" },
	},
	{
		name = "Embers",
		about = "Poison and Burn",
		units = { "shrine_tyrant", "lightning_avenger", "venom_shade", "cherry_blossom_medic" },
	},
	{
		name = "Budget",
		about = "Rares and Epics without a tank",
		units = { "orange_fox_ninja", "gale_ronin", "tidebreaker", "cherry_blossom_medic" },
		quick = true,
	},
	{
		name = "BadOrder",
		about = "a fine team, standing the wrong way around",
		units = { "yellow_flash", "lotus_sage", "gale_ronin", "iron_monk" },
	},
	{
		name = "Lucky",
		about = "four pulls of the second week",
		units = { "jade_empress", "yellow_flash", "shrine_tyrant", "lightning_avenger" },
	},
	{
		name = "Dream",
		about = "two Mythics and two Legendaries of the second month",
		units = { "shrine_tyrant", "jade_empress", "limitless_frost", "black_wolf" },
	},
	{
		name = "Sprint",
		about = "fast and frail, two who heal",
		units = { "jade_empress", "yellow_flash", "orange_fox_ninja", "cherry_blossom_medic" },
	},
}

return table.freeze(Panel)
