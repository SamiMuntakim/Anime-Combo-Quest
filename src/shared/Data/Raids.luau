--!strict
-- Co-op raids: the bosses, how hard they are, and what a raid pays. Check the
-- balance with `lune run tools/raid_check`.
--
-- Everyone in a raid fights the same boss in battles of their own, and all their
-- damage comes off one HP pool. So a boss's stats don't grow with the party,
-- only the pool does.

local BattleTypes = require("../BattleSim/Types")
local Calendar = require("../Meta/Calendar")
local Phases = require("../BattleSim/Phases")
local Types = require("../Meta/Types")

export type BossDef = {
	id: string,
	name: string,
	title: string,
	element: BattleTypes.Element,
	tint: { number },
	quote: string, -- what it says when you meet
	text: string, -- what it does
	tip: string, -- what beats it
	-- Next to a difficulty's own numbers.
	hp: number,
	atk: number,
	def: number,
	kit: { ATTACK: string, SKILL: string, ULT: string? },
	passive: BattleTypes.PassiveDef,
	item: string, -- the unique item it drops (Data/Gear)
	pet: string, -- comes along with the first Extreme win of the week
}

export type DifficultyDef = {
	id: string,
	name: string,
	tone: string, -- UI/Theme tone
	power: number, -- a good team for it
	hp: number, -- of the pool, for a party of one
	atk: number,
	def: number,
	reward: Types.Reward, -- for taking part, times the share of the tier reached
	kill: Types.Reward, -- on top, when the boss falls
	weekly: Types.Reward, -- on top, for the first win of the week
	odds: string?, -- the first win of the day also drops the boss's item, this good (Data/Drops)
	pet: boolean?, -- the first win of the week also pays the boss's pet
	title: boolean?, -- and the title of that boss ("title_" and its id)
}

export type TierDef = {
	id: string,
	name: string,
	from: number, -- share of an equal part of the damage
	share: number, -- of the reward for taking part
}

local BOSSES: { BossDef } = {
	{
		id = "raid_basalt",
		name = "King Basalt",
		title = "The Mountain That Walks",
		element = "FIRE",
		tint = { 235, 120, 50 },
		quote = "I'm not slow. I'm scenic.",
		text = "Grows a hard shell every other turn. The shell takes the hits for him.",
		tip = "A chain of 3 or more chases breaks the shell and cracks his armor.",
		hp = 0.7,
		atk = 1,
		def = 90,
		kit = { ATTACK = "raid_basalt_attack", SKILL = "raid_basalt_skill" },
		passive = {
			id = "raid_basalt_passive",
			name = "Brittle Shell",
			text = "A chain of 3 or more chases breaks his shell and lowers his Defense.",
			onLongChain = {
				chases = 3,
				effects = {
					{ op = "DISPEL", scope = "SELF" },
					{ op = "STATUS", status = "DEFENSE_DOWN", scope = "SELF", duration = 1 },
				},
			},
		},
		item = "snail_shell",
		pet = "chalk_snail",
	},
	{
		id = "raid_wildroot",
		name = "Lady Wildroot",
		title = "The Forest That Woke Up",
		element = "WIND",
		tint = { 110, 200, 90 },
		quote = "Please keep off the grass. I am the grass.",
		text = "Heals herself every time she acts.",
		tip = "Burn or Poison stops all of her healing.",
		hp = 1.2,
		atk = 1,
		def = 60,
		kit = { ATTACK = "raid_wildroot_attack", SKILL = "raid_wildroot_skill" },
		passive = {
			id = "raid_wildroot_passive",
			name = "Deep Roots",
			text = "Heals with every move. She can't heal while she has Burn or Poison.",
			noHealingWith = { "BURN", "POISON" },
		},
		item = "tea_cup",
		pet = "hug_cactus",
	},
	{
		id = "raid_redmoon",
		name = "Lord Redmoon",
		title = "The Night With an Axe",
		element = "DARK",
		tint = { 220, 60, 70 },
		quote = "Give me five minutes. I'm not a morning person.",
		text = "Calm at first. In round 5 the red moon rises and he hits twice as hard.",
		tip = "Deal your damage early, or bring a team that can take a beating.",
		hp = 1,
		atk = 1,
		def = 70,
		kit = { ATTACK = "raid_redmoon_attack", SKILL = "raid_redmoon_skill", ULT = "raid_redmoon_ult" },
		passive = {
			id = "raid_redmoon_passive",
			name = "Moonrise",
			text = "In round 5 the red moon rises: his Attack doubles until the battle ends.",
		},
		item = "early_beak",
		pet = "sock_bat",
	},
}

local DIFFICULTIES: { DifficultyDef } = {
	{
		id = "NORMAL",
		name = "Normal",
		tone = "green",
		power = 2200,
		hp = 18000,
		atk = 800,
		def = 1,
		reward = { resources = { GOLD = 200, GEAR_ORE = 12, AWAKEN_MAT = 2 } },
		kill = { resources = { GOLD = 150, GEAR_ORE = 8, AWAKEN_MAT = 1 } },
		weekly = { resources = { FREE_GEMS = 20 } },
	},
	{
		id = "HARD",
		name = "Hard",
		tone = "gold",
		power = 3200,
		hp = 26000,
		atk = 1250,
		def = 1.15,
		reward = { resources = { GOLD = 300, GEAR_ORE = 16, AWAKEN_MAT = 3 } },
		kill = { resources = { GOLD = 200, GEAR_ORE = 14, AWAKEN_MAT = 2 }, cosmetics = { "title_giant_toppler" } },
		weekly = { resources = { FREE_GEMS = 30 } },
	},
	{
		id = "EXTREME",
		name = "Extreme",
		tone = "red",
		power = 4000,
		hp = 38000,
		atk = 1800,
		def = 1.3,
		reward = { resources = { GOLD = 400, GEAR_ORE = 24, AWAKEN_MAT = 4 } },
		kill = { resources = { GOLD = 300, GEAR_ORE = 16, AWAKEN_MAT = 3 }, cosmetics = { "frame_molten_crown" } },
		weekly = { resources = { FREE_GEMS = 50 } },
		odds = "EXTREME",
		pet = true,
	},
	{ -- for the last chapters
		id = "ULTRA",
		name = "Ultra",
		tone = "violet",
		power = 8000,
		hp = 90000,
		atk = 4000,
		def = 1.5,
		reward = { resources = { GOLD = 550, GEAR_ORE = 36, AWAKEN_MAT = 5 } },
		kill = { resources = { GOLD = 400, GEAR_ORE = 24, AWAKEN_MAT = 4 } },
		weekly = { resources = { GEAR_ORE = 60, AWAKEN_MAT = 20 } },
		odds = "ULTRA",
		title = true,
	},
}

-- Best first. An equal part is the damage dealt divided by the number of players,
-- so nobody has to be stronger than their friends for the best one.
local TIERS: { TierDef } = {
	{ id = "HERO", name = "Raid Hero", from = 0.8, share = 1 },
	{ id = "FIGHTER", name = "Brave Fighter", from = 0.4, share = 0.85 },
	{ id = "HELPER", name = "Big Help", from = 0, share = 0.7 },
}

local bosses: { [string]: BossDef } = {}
for _, boss in BOSSES do
	bosses[boss.id] = boss
end
local difficulties: { [string]: DifficultyDef } = {}
for _, difficulty in DIFFICULTIES do
	difficulties[difficulty.id] = difficulty
end

local Raids = {
	SIZE = 4, -- players in a party
	-- The pool of a bigger party: a little less for each, so friends are welcome.
	PARTY = { 1, 1.9, 2.75, 3.55 },
	ROUNDS = 8, -- of one battle
	SECONDS = 300, -- to start battles in
	GRACE = 150, -- more, to end the ones that are going on
	KEEP = 900, -- how long the server remembers a raid that is over
	REWARDED = 3, -- raids that pay, each UTC day; they don't add up
	POISON_HP = 5000, -- Poison takes its share of this, not of the whole pool
	COMBO_WORTH_CHEERING = 12, -- hits in a chain that the others hear about

	ROTATION = table.freeze(BOSSES),
	bosses = table.freeze(bosses),
	DIFFICULTIES = table.freeze(DIFFICULTIES),
	difficulties = table.freeze(difficulties),
	TIERS = table.freeze(TIERS),
}

-- The boss of the week, or of a week further on.
function Raids.boss(now: number, weeksOn: number?): BossDef
	return BOSSES[(Calendar.week(now) + (weeksOn or 0)) % #BOSSES + 1]
end

function Raids.pool(boss: BossDef, difficulty: DifficultyDef, party: number): number
	return math.floor(difficulty.hp * boss.hp * Raids.PARTY[party] / 100 + 0.5) * 100
end

local function kitOf(ids: any, moves: { [string]: BattleTypes.MoveDef }): BattleTypes.Kit
	local kit: BattleTypes.Kit = {}
	for slot, id in ids :: { [BattleTypes.KitSlot]: string } do
		kit[slot] = moves[id]
	end
	return kit
end

-- The boss as BattleSim takes it, with `hp` left of a pool of `max`.
function Raids.snapshot(
	boss: BossDef,
	difficulty: DifficultyDef,
	moves: { [string]: BattleTypes.MoveDef },
	hp: number,
	max: number
): BattleTypes.UnitSnapshot
	return {
		defId = boss.id,
		name = boss.name,
		element = boss.element,
		stats = {
			hp = max,
			atk = math.floor(difficulty.atk * boss.atk),
			def = math.floor(difficulty.def * boss.def),
			critRate = 0.05,
			critDmg = 1.5,
		},
		kit = kitOf(boss.kit, moves),
		passive = Phases.resolve(boss.passive, moves),
		startHp = hp,
		poisonHp = Raids.POISON_HP,
	}
end

-- The boss's side of a battle: nobody but the boss.
function Raids.team(
	boss: BossDef,
	difficulty: DifficultyDef,
	moves: { [string]: BattleTypes.MoveDef },
	hp: number,
	max: number
): BattleTypes.TeamSnapshot
	return { Raids.snapshot(boss, difficulty, moves, hp, max) }
end

return table.freeze(Raids)
