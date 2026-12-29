--!strict
-- Co-op raids: the bosses, how hard they are, and what a raid pays. Check the
-- balance with `lune run tools/raid_check`.
--
-- Everyone in a raid fights the same boss in battles of their own, and all their
-- damage comes off one HP pool. So a boss's stats don't grow with the party,
-- only the pool does.

local BattleTypes = require("../BattleSim/Types")
local Phases = require("../BattleSim/Phases")
local Types = require("../Meta/Types")

export type BossDef = {
	id: string,
	name: string,
	title: string,
	element: BattleTypes.Element,
	tint: { number },
	art: string, -- the hero whose art it wears
	quote: string, -- what it says when you meet
	text: string, -- what it does
	tip: string, -- what beats it
	-- Next to a difficulty's own numbers.
	hp: number,
	atk: number,
	def: number,
	kit: { ATTACK: string, SKILL: string, ULT: string? },
	form: { id: string, name: string, kit: { [string]: string } }?, -- what its Ult turns it into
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
	title: boolean?, -- a win also pays the title of that boss ("title_" and its id)
}

export type TierDef = {
	id: string,
	name: string,
	from: number, -- share of an equal part of the damage
	share: number, -- of the reward for taking part
}

-- For now the bosses are heroes of the game, far stronger than anyone's own. Each wears the
-- hero's art, about one and a half times as big (Battle/Manifests).
local BOSSES: { BossDef } = {
	{
		id = "raid_limitless_frost",
		name = "Limitless Frost",
		title = "The One Nobody Can Touch",
		element = "LIGHT",
		tint = { 90, 150, 255 },
		art = "limitless_frost",
		quote = "You may all attack at once. I'll wait.",
		text = "Puts up a barrier every other turn. In round 4 his Void hits and silences everyone.",
		tip = "A chain of 3 or more chases breaks the barrier and lowers his Defense.",
		hp = 0.66,
		atk = 1,
		def = 80,
		kit = {
			ATTACK = "raid_limitless_frost_attack",
			SKILL = "raid_limitless_frost_skill",
			ULT = "raid_limitless_frost_ult",
		},
		passive = {
			id = "raid_limitless_frost_passive",
			name = "Infinity",
			text = "A chain of 3 or more chases breaks his barrier and lowers his Defense.",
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
		id = "raid_black_wolf",
		name = "Black Wolf",
		title = "The Sword That Won't Stop",
		element = "FIRE",
		tint = { 200, 50, 50 },
		art = "black_wolf",
		quote = "Bring a bigger wall.",
		text = "The less HP he has, the harder he hits. In round 3 he becomes the wolf and cuts everyone at once.",
		tip = "Silence holds the wolf back. Keep your sturdiest team for the end.",
		hp = 1,
		atk = 1,
		def = 60,
		kit = { ATTACK = "raid_black_wolf_attack", SKILL = "raid_black_wolf_skill", ULT = "raid_black_wolf_ult" },
		form = { id = "awakened_wolf", name = "Awakened Wolf", kit = { ATTACK = "raid_awakened_wolf_attack" } },
		passive = {
			id = "raid_black_wolf_passive",
			name = "Struggler",
			text = "+10% damage for every 15% of HP missing, up to 60%.",
			damagePerMissingHp = { step = 0.15, bonus = 0.1, max = 0.6 },
		},
		item = "tea_cup",
		pet = "sock_bat",
	},
	{
		id = "raid_light_hawk",
		name = "Light Hawk",
		title = "The Dream With Wings",
		element = "LIGHT",
		tint = { 190, 170, 255 },
		art = "light_hawk",
		quote = "You are standing in my castle. It isn't built yet.",
		text = "Dodges moves and hunts one hero at a time. In round 5 he puts on the hawk helm and hits twice as hard.",
		tip = "Deal your damage early, before the helm goes on.",
		hp = 0.9,
		atk = 1,
		def = 60,
		kit = { ATTACK = "raid_light_hawk_attack", SKILL = "raid_light_hawk_skill", ULT = "raid_light_hawk_ult" },
		form = { id = "awakened_hawk", name = "Awakened Hawk", kit = { ATTACK = "raid_awakened_hawk_attack" } },
		passive = {
			id = "raid_light_hawk_passive",
			name = "Chosen Prey",
			text = "Every hit on the same enemy adds 10% to his damage against it, up to 50%.",
			prey = { bonus = 0.1, max = 5 },
		},
		item = "early_beak",
		pet = "hug_cactus",
	},
}

local DIFFICULTIES: { DifficultyDef } = {
	{
		id = "NORMAL",
		name = "Normal",
		tone = "green",
		power = 2500,
		hp = 30000,
		atk = 1000,
		def = 1,
		reward = { resources = { GOLD = 200, GEAR_ORE = 12, AWAKEN_MAT = 2 } },
		kill = { resources = { GOLD = 150, GEAR_ORE = 8, AWAKEN_MAT = 1 } },
		weekly = { resources = { FREE_GEMS = 20 } },
	},
	{
		id = "HARD",
		name = "Hard",
		tone = "gold",
		power = 4500,
		hp = 50000,
		atk = 2000,
		def = 1.3,
		reward = { resources = { GOLD = 400, GEAR_ORE = 24, AWAKEN_MAT = 4 } },
		kill = { resources = { GOLD = 300, GEAR_ORE = 16, AWAKEN_MAT = 3 }, cosmetics = { "title_giant_toppler" } },
		weekly = { resources = { FREE_GEMS = 30 } },
		odds = "RAID_HARD",
	},
	{ -- for the last chapters
		id = "EXTREME",
		name = "Extreme",
		tone = "red",
		power = 8000,
		hp = 105000,
		atk = 4000,
		def = 1.5,
		reward = { resources = { GOLD = 550, GEAR_ORE = 36, AWAKEN_MAT = 5 } },
		kill = { resources = { GOLD = 400, GEAR_ORE = 24, AWAKEN_MAT = 4 }, cosmetics = { "frame_molten_crown" } },
		weekly = { resources = { FREE_GEMS = 50, GEAR_ORE = 60, AWAKEN_MAT = 20 } },
		odds = "RAID_EXTREME",
		pet = true,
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
	BAR_RESIST = 0.5, -- share of a push or steal of its turn bar that a boss shrugs off
	COMBO_WORTH_CHEERING = 12, -- hits in a chain that the others hear about

	BOSSES = table.freeze(BOSSES),
	bosses = table.freeze(bosses),
	DIFFICULTIES = table.freeze(DIFFICULTIES),
	difficulties = table.freeze(difficulties),
	TIERS = table.freeze(TIERS),
}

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
	local kit = kitOf(boss.kit, moves)
	local form: BattleTypes.Form? = nil
	if boss.form then
		local formKit = table.clone(kit)
		for slot, move in kitOf(boss.form.kit, moves) :: any do
			(formKit :: any)[slot] = move
		end
		form = { id = boss.form.id, name = boss.form.name, kit = formKit }
	end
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
		kit = kit,
		form = form,
		passive = Phases.resolve(boss.passive, moves),
		startHp = hp,
		poisonHp = Raids.POISON_HP,
		barResist = Raids.BAR_RESIST,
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
