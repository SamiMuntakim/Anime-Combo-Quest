--!strict
-- Seasonal event schedule and contents. Every event runs on the same code: a
-- tinted backdrop, five stages, event quests and a fixed shop that takes only
-- EVENT_TOKENs. Tokens can only be earned by playing, and nothing turns them
-- into gold. How to run one: docs/04-economy-and-liveops/liveops-calendar.md.

local Calendar = require("../Meta/Calendar")
local Quests = require("./Quests")
local Types = require("../Meta/Types")

-- Same shape as a story enemy: `hp` and `atk` multiply what the level gives.
export type Enemy = { unitId: string, level: number, hp: number?, atk: number?, boss: boolean? }

export type EventStage = {
	name: string,
	power: number, -- recommended team power
	enemies: { Enemy }, -- in formation order
	tokens: number, -- for every win
	firstClear: Types.Reward, -- on top, once
}

export type ShopItem = {
	id: string, -- unique within the event
	name: string,
	cost: number, -- tokens each
	stock: number, -- per player
	reward: Types.Reward,
}

export type EventDef = {
	id: string, -- never reuse one; saved progress is keyed by it
	name: string,
	blurb: string,
	tint: { number }, -- backdrop color, 0-255
	startsAt: number, -- UTC seconds
	endsAt: number, -- stages close; quests and the shop stay open for GRACE
	headliner: string, -- shop item shown big
	stages: { EventStage }, -- always 5; ids are "event-1".."event-5"
	quests: { Quests.TaskDef }, -- counted over the whole event
	shop: { ShopItem },
}

local utc = Calendar.utc

local function tokens(amount: number, resources: { [string]: number }?): Types.Reward
	return { eventTokens = amount, resources = resources }
end

-- A friendly way to spend leftovers: small packs, plenty in stock.
local function pack(resource: string, name: string, amount: number, cost: number, stock: number): ShopItem
	return {
		id = `pack_{string.lower(resource)}`,
		name = name,
		cost = cost,
		stock = stock,
		reward = { resources = { [resource] = amount } },
	}
end

local function cosmetic(id: string, name: string, cost: number): ShopItem
	return { id = id, name = name, cost = cost, stock = 1, reward = { cosmetics = { id } } }
end

-- One of the pets of Data/Pets; the shop leaves it out while pets are closed.
local function pet(id: string, name: string, cost: number): ShopItem
	return { id = `pet_{id}`, name = name, cost = cost, stock = 1, reward = { pets = { id } } }
end

local list: { EventDef } = {
	-- Calm and cozy: come back when you like, warm up, light a lantern.
	{
		id = "snow_lanterns_2026",
		name = "Snow Lantern Festival",
		blurb = "The town went dark in the snow. Win battles to light the lanterns again.",
		tint = { 150, 185, 255 },
		startsAt = utc(2026, 12, 23),
		endsAt = utc(2027, 1, 6),
		headliner = "skin_yellow_flash_frostlight",
		stages = {
			{
				name = "The Frozen Gate",
				power = 1150,
				enemies = {
					{ unitId = "duskveil_trainee", level = 3, hp = 1.7, atk = 2.45 },
					{ unitId = "duskveil_trainee", level = 3, hp = 1.7, atk = 2.45 },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "Snowball Ambush",
				power = 1300,
				enemies = {
					{ unitId = "duskveil_trainee", level = 6, hp = 1.4, atk = 1.65 },
					{ unitId = "duskveil_smoke", level = 6, hp = 1.4, atk = 1.65 },
					{ unitId = "duskveil_trainee", level = 6, hp = 1.4, atk = 1.65 },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "Duel on Thin Ice",
				power = 1450,
				enemies = {
					{ unitId = "redwake_corsair", level = 9, hp = 1.2, atk = 1.3 },
					{ unitId = "duskveil_medic", level = 9, hp = 1.2, atk = 1.3 },
					{ unitId = "redwake_corsair", level = 9, hp = 1.2, atk = 1.3 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "The Lantern Thieves",
				power = 1700,
				enemies = {
					{ unitId = "duskveil_twin", level = 12, hp = 0.8, atk = 1.45 },
					{ unitId = "duskveil_smoke", level = 12, hp = 0.8, atk = 1.45 },
					{ unitId = "duskveil_twin", level = 12, hp = 0.8, atk = 1.45 },
					{ unitId = "duskveil_medic", level = 12, hp = 0.8, atk = 1.45 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "A Hundred Lights",
				power = 1950,
				enemies = {
					{ unitId = "duskveil_boulder", level = 15, hp = 1, atk = 1.3 },
					{ unitId = "duskveil_cleaver", level = 15, hp = 1, atk = 1.3, boss = true },
					{ unitId = "duskveil_sealer", level = 15, hp = 1, atk = 1.3 },
					{ unitId = "duskveil_medic", level = 15, hp = 1, atk = 1.3 },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_days_3",
				text = "Check in on 3 days",
				counter = "DAYS_PLAYED",
				target = 3,
				reward = tokens(80),
			},
			{
				id = "e_days_7",
				text = "Check in on 7 days",
				counter = "DAYS_PLAYED",
				target = 7,
				reward = tokens(160),
			},
			{
				id = "e_win_10",
				text = "Win 10 battles",
				counter = "BATTLES_WON",
				target = 10,
				reward = tokens(80),
			},
			{
				id = "e_win_40",
				text = "Win 40 battles",
				counter = "BATTLES_WON",
				target = 40,
				reward = tokens(160),
			},
			{
				id = "e_chase_100",
				text = "Trigger 100 chases",
				counter = "CHASES_TRIGGERED",
				target = 100,
				reward = tokens(120),
			},
			{
				id = "e_summon_7",
				text = "Summon 7 times",
				counter = "SUMMONS_PERFORMED",
				target = 7,
				reward = tokens(100),
			},
			{
				id = "e_test_2",
				text = "Test your team 2 times",
				counter = "TEAM_TESTED",
				target = 2,
				reward = tokens(50),
			},
		},
		shop = {
			cosmetic("skin_yellow_flash_frostlight", "Frostlight Flash", 800),
			cosmetic("aura_falling_snow", "Falling Snow", 350),
			cosmetic("frame_paper_lantern", "Paper Lantern", 200),
			cosmetic("title_lantern_lighter", "Lantern Lighter", 100),
			pet("lantern_moth", "Lantern Moth", 400),
			pack("GOLD", "Gold pouch", 500, 25, 10),
			pack("UNIT_XP", "Training notes", 250, 25, 10),
			pack("AWAKEN_MAT", "Awakening Shards", 10, 50, 5),
		},
	},

	-- Loud and hungry: two food stalls, and everything is about building up.
	{
		id = "noodle_war_2027",
		name = "The Great Noodle War",
		blurb = "Two noodle stalls. One street. Train hard, spend big and pick up every coupon.",
		tint = { 255, 165, 95 },
		startsAt = utc(2027, 2, 17),
		endsAt = utc(2027, 3, 3),
		headliner = "skin_orange_fox_ninja_chili",
		stages = {
			{
				name = "Soup's On",
				power = 1150,
				enemies = {
					{ unitId = "redwake_deckhand", level = 3, hp = 2, atk = 3.1 },
					{ unitId = "redwake_deckhand", level = 3, hp = 2, atk = 3.1 },
				},
				tokens = 8,
				firstClear = tokens(50, { UNIT_XP = 200 }),
			},
			{
				name = "The Chopstick Duel",
				power = 1300,
				enemies = {
					{ unitId = "redwake_corsair", level = 6, hp = 2, atk = 1.75 },
					{ unitId = "redwake_corsair", level = 6, hp = 2, atk = 1.75 },
				},
				tokens = 10,
				firstClear = tokens(60, { GEAR_ORE = 30 }),
			},
			{
				name = "Too Many Cooks",
				power = 1450,
				enemies = {
					{ unitId = "redwake_deckhand", level = 9, hp = 1.2, atk = 1.7 },
					{ unitId = "redwake_deckhand", level = 9, hp = 1.2, atk = 1.7 },
					{ unitId = "redwake_deckhand", level = 9, hp = 1.2, atk = 1.7 },
					{ unitId = "redwake_deckhand", level = 9, hp = 1.2, atk = 1.7 },
				},
				tokens = 12,
				firstClear = tokens(80, { GOLD = 800 }),
			},
			{
				name = "Steam in the Alley",
				power = 1700,
				enemies = {
					{ unitId = "duskveil_smoke", level = 12, hp = 1.2, atk = 1.85 },
					{ unitId = "redwake_tempest", level = 12, hp = 1.2, atk = 1.85 },
					{ unitId = "redwake_surgeon", level = 12, hp = 1.2, atk = 1.85 },
				},
				tokens = 15,
				firstClear = tokens(100, { UNIT_XP = 500 }),
			},
			{
				name = "Battle of the Big Pot",
				power = 1950,
				enemies = {
					{ unitId = "redwake_deckhand", level = 15, hp = 1, atk = 1.45 },
					{ unitId = "redwake_brute", level = 15, hp = 1, atk = 1.45, boss = true },
					{ unitId = "redwake_marksman", level = 15, hp = 1, atk = 1.45 },
					{ unitId = "redwake_surgeon", level = 15, hp = 1, atk = 1.45 },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_level_5",
				text = "Level up units 5 times",
				counter = "UNITS_LEVELED",
				target = 5,
				reward = tokens(80),
			},
			{
				id = "e_level_20",
				text = "Level up units 20 times",
				counter = "UNITS_LEVELED",
				target = 20,
				reward = tokens(140),
			},
			{
				id = "e_gold_2000",
				text = "Spend 2,000 gold",
				counter = "GOLD_SPENT",
				target = 2000,
				reward = tokens(80),
			},
			{
				id = "e_gold_10000",
				text = "Spend 10,000 gold",
				counter = "GOLD_SPENT",
				target = 10000,
				reward = tokens(160),
			},
			{
				id = "e_gear_5",
				text = "Upgrade gear 5 times",
				counter = "GEAR_UPGRADED",
				target = 5,
				reward = tokens(100),
			},
			{
				id = "e_win_30",
				text = "Win 30 battles",
				counter = "BATTLES_WON",
				target = 30,
				reward = tokens(140),
			},
		},
		shop = {
			cosmetic("skin_orange_fox_ninja_chili", "Chili Fox", 800),
			cosmetic("trail_noodle_ribbon", "Noodle Ribbon", 350),
			cosmetic("frame_hot_bowl", "Hot Bowl", 200),
			cosmetic("title_soup_boss", "Soup Boss", 100),
			pet("ember_chick", "Ember Chick", 250),
			pack("UNIT_XP", "Second helping", 250, 20, 16),
			pack("GOLD", "Tip jar", 500, 25, 8),
			pack("GEAR_ORE", "Old pots and pans", 25, 30, 6),
		},
	},

	-- Silly and tricky: it runs over April 1 and asks you to play the wrong way.
	{
		id = "upside_down_2027",
		name = "Upside-Down Carnival",
		blurb = "Everything is backwards here. Try the teams and tricks you never use.",
		tint = { 235, 130, 230 },
		startsAt = utc(2027, 3, 31),
		endsAt = utc(2027, 4, 14),
		headliner = "skin_lightning_avenger_opposite",
		stages = {
			{
				name = "The Exit Is the Entrance",
				power = 1150,
				enemies = {
					{ unitId = "duskveil_trainee", level = 3, hp = 1.7, atk = 2.75 },
					{ unitId = "redwake_deckhand", level = 3, hp = 1.7, atk = 2.75 },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "Three Healers Walk In",
				power = 1300,
				enemies = {
					{ unitId = "redwake_surgeon", level = 6, hp = 1, atk = 1.7 },
					{ unitId = "redwake_brute", level = 6, hp = 1, atk = 1.7 },
					{ unitId = "duskveil_medic", level = 6, hp = 1, atk = 1.7 },
					{ unitId = "redwake_surgeon", level = 6, hp = 1, atk = 1.7 },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "The Hall of Mirrors",
				power = 1450,
				enemies = {
					{ unitId = "duskveil_twin", level = 9, hp = 0.9, atk = 1.4 },
					{ unitId = "duskveil_twin", level = 9, hp = 0.9, atk = 1.4 },
					{ unitId = "duskveil_twin", level = 9, hp = 0.9, atk = 1.4 },
					{ unitId = "duskveil_twin", level = 9, hp = 0.9, atk = 1.4 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "One Very Big Joke",
				power = 1700,
				enemies = {
					{ unitId = "redwake_deckhand", level = 12, hp = 6, atk = 5, boss = true },
				},
				tokens = 15,
				firstClear = tokens(100, { UNIT_XP = 500 }),
			},
			{
				name = "The Last Act Goes First",
				power = 1950,
				enemies = {
					{ unitId = "redwake_captain", level = 15, hp = 0.9, atk = 1.2, boss = true },
					{ unitId = "duskveil_sealer", level = 15, hp = 0.9, atk = 1.2 },
					{ unitId = "duskveil_twin", level = 15, hp = 0.9, atk = 1.2 },
					{ unitId = "duskveil_smoke", level = 15, hp = 0.9, atk = 1.2 },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_no_chain_3",
				text = "Win 3 battles without a single chase",
				counter = "NON_CHAIN_WINS",
				target = 3,
				reward = tokens(120),
			},
			{
				id = "e_no_chain_8",
				text = "Win 8 battles without a single chase",
				counter = "NON_CHAIN_WINS",
				target = 8,
				reward = tokens(160),
			},
			{
				id = "e_test_5",
				text = "Test your team 5 times",
				counter = "TEAM_TESTED",
				target = 5,
				reward = tokens(80),
			},
			{
				id = "e_combo_12",
				text = "Land a 12-hit combo",
				counter = "MAX_COMBO_REACHED",
				target = 12,
				reward = tokens(100),
			},
			{
				id = "e_upgrade_10",
				text = "Upgrade units or gear 10 times",
				counter = "UPGRADES_DONE",
				target = 10,
				reward = tokens(100),
			},
			{
				id = "e_win_25",
				text = "Win 25 battles",
				counter = "BATTLES_WON",
				target = 25,
				reward = tokens(140),
			},
		},
		shop = {
			cosmetic("skin_lightning_avenger_opposite", "Opposite Avenger", 800),
			cosmetic("aura_rising_confetti", "Rising Confetti", 350),
			cosmetic("frame_wrong_way_up", "Wrong Way Up", 200),
			cosmetic("title_professional_clown", "Professional Clown", 100),
			pet("ink_octopus", "Ink Octopus", 600),
			pack("AWAKEN_MAT", "Awakening Shards", 10, 40, 8),
			pack("GEAR_ORE", "Juggling balls", 25, 30, 6),
			pack("GOLD", "Prize tickets", 500, 25, 8),
		},
	},
}

return table.freeze({
	list = list, -- in start order; each starts after the last one's shop closed
	GRACE = 7 * 86400,
})
