--!strict
-- Co-op raids: the bosses, how hard they are, and what a raid pays. Check the
-- balance with `lune run tools/raid_check`.
--
-- Everyone in a raid fights the same boss in battles of their own, and all their
-- damage comes off one HP pool. So a boss's stats don't grow with the party,
-- only the pool does.

local BattleTypes = require("../BattleSim/Types")
local Calendar = require("../Meta/Calendar")
local Gear = require("./Gear")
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
	-- No single hit takes more than this share of the difficulty's power. It can't be a
	-- `damageCap` in the passive: that is a share of the HP, which the whole party owns.
	cap: number?,
	field: BattleTypes.FieldDef?, -- the rule of its battlefield
	helper: HelperDef?, -- stands behind it in every battle, new each time
	set: string, -- the gear it carries (Data/Gear): the weapon one day, the charm the next
	pet: string, -- comes along with the first Extreme win of the week
}

-- Its HP isn't the party's: only what the boss itself loses counts.
export type HelperDef = {
	id: string,
	name: string,
	element: BattleTypes.Element,
	hp: number, -- next to the difficulty's ATK
	atk: number, -- next to the boss's
	def: number,
	kit: { ATTACK: string, SKILL: string? },
	passive: BattleTypes.PassiveDef,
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
	gear: string?, -- the first win of the day also pays the boss's item, in this quality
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
		set = "snail",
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
		set = "tea",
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
		set = "bird",
		pet = "sock_bat",
	},
	{
		id = "raid_brrr",
		name = "Grandpa Brrr",
		title = "The Iceberg With a Cold",
		element = "WATER",
		tint = { 120, 200, 245 },
		quote = "Close the door! You're letting the cold out!",
		text = "His snowballs leave a Mark. When he sneezes, everyone with a Mark freezes.",
		tip = "Cleanse the Marks before the sneeze every second turn, or Silence him.",
		hp = 1.18,
		atk = 1,
		def = 70,
		kit = { ATTACK = "raid_brrr_attack", SKILL = "raid_brrr_skill" },
		passive = {
			id = "raid_brrr_passive",
			name = "Stuffy Nose",
			text = "Sneezes every second turn. Whoever has a Mark then freezes.",
			immuneStatuses = { "FREEZE" },
		},
		set = "snow",
		pet = "popsicle_penguin",
	},
	{
		id = "raid_fairshare",
		name = "Duke Fairshare",
		title = "The Strictest Referee Alive",
		element = "LIGHT",
		tint = { 250, 205, 90 },
		quote = "One hit each! No pushing! I have a whistle!",
		text = "Big hits are against his rules. Anything too strong only counts a little.",
		tip = "Bring many small hits: long chains, Burn and Poison.",
		hp = 1.05,
		atk = 1,
		def = 40,
		kit = { ATTACK = "raid_fairshare_attack", SKILL = "raid_fairshare_skill" },
		cap = 0.24,
		passive = {
			id = "raid_fairshare_passive",
			name = "House Rules",
			text = "No single hit takes much HP. Every chase, Burn and Poison counts by itself.",
		},
		set = "pepper",
		pet = "bullseye_owl",
	},
	{
		id = "raid_lullaby",
		name = "Lady Lullaby",
		title = "The Show That Never Ends",
		element = "DARK",
		tint = { 170, 120, 230 },
		quote = "This next song has only ninety-nine verses.",
		text = "Harmony, her backup singer, takes most hits for her and sings heroes to sleep.",
		tip = "Beat Harmony first. After that the show is just noise.",
		hp = 1,
		atk = 0.7,
		def = 70,
		kit = { ATTACK = "raid_lullaby_attack", SKILL = "raid_lullaby_skill" },
		passive = {
			id = "raid_lullaby_passive",
			name = "The Star",
			text = "Harmony takes most of the damage aimed at her. Beat Harmony first!",
			immuneStatuses = { "SLEEP" },
		},
		helper = {
			id = "raid_lullaby_echo",
			name = "Harmony",
			element = "DARK",
			hp = 5,
			atk = 0.4,
			def = 0,
			kit = { ATTACK = "raid_lullaby_echo_attack", SKILL = "raid_lullaby_echo_skill" },
			passive = {
				id = "raid_lullaby_echo_passive",
				name = "Backup Singer",
				text = "Takes 60% of the damage aimed at Lady Lullaby. Goes home when she does.",
				protects = { ally = "raid_lullaby", share = 0.6 },
				onAllyDefeated = { { op = "DAMAGE", scale = "MAX_HP", mult = 1, scope = "SELF" } },
			},
		},
		set = "drum",
		pet = "cloud_sheep",
	},
	{
		id = "raid_boomerang",
		name = "Baron Boomerang",
		title = "What Goes Around",
		element = "WIND",
		tint = { 90, 215, 190 },
		quote = "Throw anything! I always give it back.",
		text = "Throws chains of 3 or more chases back at the last chaser. Angrier at 60% and 30% HP.",
		tip = "The tailwind makes chains long. Let your sturdiest hero chase last.",
		hp = 1.4,
		atk = 1,
		def = 70,
		kit = { ATTACK = "raid_boomerang_attack", SKILL = "raid_boomerang_skill" },
		passive = {
			id = "raid_boomerang_passive",
			name = "Return to Sender",
			text = "After a chain of 3 or more chases, hits whoever chased last.",
			onChained = { chases = 3, effects = { { op = "DAMAGE", mult = 0.9 } } },
			-- The HP is the whole party's, so a phase that one player opens is on for
			-- everyone from their next battle on.
			phases = {
				{
					below = 0.6,
					name = "Double Throw!",
					moves = { SKILL = "raid_boomerang_skill2" },
				},
				{
					below = 0.3,
					name = "Everything Comes Back!",
					effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2, duration = 99 } },
				},
			},
		},
		field = {
			id = "raid_tailwind",
			name = "Tailwind",
			text = "Everyone can chase twice a round, so chains get long.",
			chases = 2,
		},
		set = "kite",
		pet = "umbrella_frog",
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
		gear = "masterwork",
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
		gear = "astral",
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
local helpers: { [string]: HelperDef } = {}
for _, boss in BOSSES do
	bosses[boss.id] = boss
	if boss.helper then
		helpers[boss.helper.id] = boss.helper
	end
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
	helpers = table.freeze(helpers),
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

-- The item the boss drops at this difficulty on a day (Calendar.day); nil if it drops
-- none. The two pieces of its set take turns, so two wins in a row make a pair.
function Raids.drop(boss: BossDef, difficulty: DifficultyDef, day: number): { defId: string, secondary: Types.StatId? }?
	local quality = difficulty.gear
	if not quality then
		return nil
	end
	local weapon, second = day % 2 == 0, Gear.sets[boss.set].secondary
	return {
		defId = Gear.setPiece(boss.set, if weapon then "weapon" else "charm", quality),
		secondary = if weapon then second.weapon else second.charm,
	}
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
	local passive = Phases.resolve(boss.passive, moves)
	if boss.cap and passive then
		passive = table.clone(passive)
		passive.damageCap = boss.cap * difficulty.power / max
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
		kit = kitOf(boss.kit, moves),
		passive = passive,
		startHp = hp,
		poisonHp = Raids.POISON_HP,
	}
end

-- Everyone on the boss's side. The boss is always first; only its damage counts.
function Raids.team(
	boss: BossDef,
	difficulty: DifficultyDef,
	moves: { [string]: BattleTypes.MoveDef },
	hp: number,
	max: number
): BattleTypes.TeamSnapshot
	local team = { Raids.snapshot(boss, difficulty, moves, hp, max) }
	local helper = boss.helper
	if helper then
		team[2] = {
			defId = helper.id,
			name = helper.name,
			element = helper.element,
			stats = {
				hp = math.floor(difficulty.atk * helper.hp),
				atk = math.floor(difficulty.atk * boss.atk * helper.atk),
				def = math.floor(difficulty.def * helper.def),
				critRate = 0.05,
				critDmg = 1.5,
			},
			kit = kitOf(helper.kit, moves),
			passive = Phases.resolve(helper.passive, moves),
		}
	end
	return team
end

return table.freeze(Raids)
