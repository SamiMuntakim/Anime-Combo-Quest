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
	id: string, -- ends in the year it starts; never reuse one, saved progress is keyed by it
	name: string,
	blurb: string,
	tint: { number }, -- backdrop color, 0-255
	startsAt: number, -- UTC seconds
	endsAt: number, -- stages close; quests and the shop stay open for GRACE
	headliner: string, -- shop item shown big
	stages: { EventStage }, -- always 5; ids are "event-1".."event-5"
	quests: { Quests.TaskDef }, -- counted over the whole event
	shop: { ShopItem }, -- at most 8: two rows of four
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

-- One fixed piece of gear, twice each.
local function gear(defId: string, name: string, secondary: Types.StatId, cost: number): ShopItem
	return {
		id = `gear_{defId}`,
		name = name,
		cost = cost,
		stock = 2,
		reward = { gear = { { defId = defId, secondary = secondary } } },
	}
end

local list: { EventDef } = {
	-- Loud and hungry: two food stalls, and everything is about building up.
	{
		id = "noodle_war_2027",
		name = "The Great Noodle War",
		blurb = "Two noodle stalls. One street. Train hard, spend big and pick up every coupon.",
		tint = { 255, 165, 95 },
		startsAt = utc(2027, 3, 3),
		endsAt = utc(2027, 3, 17),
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
					{ unitId = "duskveil_smoke", level = 12, hp = 1.2, atk = 1.74 },
					{ unitId = "redwake_tempest", level = 12, hp = 1.2, atk = 1.74 },
					{ unitId = "redwake_surgeon", level = 12, hp = 1.2, atk = 1.74 },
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
					{ unitId = "duskveil_twin", level = 9, hp = 0.9, atk = 1.32 },
					{ unitId = "duskveil_twin", level = 9, hp = 0.9, atk = 1.32 },
					{ unitId = "duskveil_twin", level = 9, hp = 0.9, atk = 1.32 },
					{ unitId = "duskveil_twin", level = 9, hp = 0.9, atk = 1.32 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "One Very Big Joke",
				power = 1700,
				enemies = {
					{ unitId = "redwake_deckhand", level = 12, hp = 5.4, atk = 3.4, boss = true },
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

	-- Quick and windy: soft enemies that hit hard, so the fight goes to whoever is
	-- faster. Ask for speed and the healer stays home.
	{
		id = "kite_race_2027",
		name = "The Great Kite Race",
		blurb = "The wind is up and it waits for nobody. Win fast, before your string snaps!",
		tint = { 110, 190, 255 },
		startsAt = utc(2027, 4, 28),
		endsAt = utc(2027, 5, 12),
		headliner = "skin_tidebreaker_kite",
		stages = {
			{
				name = "Let Out the String",
				power = 1150,
				enemies = {
					{ unitId = "redwake_corsair", level = 3, hp = 0.8, atk = 3.05 },
					{ unitId = "redwake_corsair", level = 3, hp = 0.8, atk = 3.05 },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "Crosswind",
				power = 1300,
				enemies = {
					{ unitId = "redwake_tempest", level = 6, hp = 0.8, atk = 1.85 },
					{ unitId = "redwake_corsair", level = 6, hp = 0.8, atk = 1.85 },
					{ unitId = "redwake_tempest", level = 6, hp = 0.8, atk = 1.85 },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "Who Cut My String?",
				power = 1450,
				enemies = {
					{ unitId = "redwake_viper", level = 9, hp = 0.7, atk = 2.48 },
					{ unitId = "duskveil_smoke", level = 9, hp = 0.7, atk = 2.48 },
					{ unitId = "redwake_viper", level = 9, hp = 0.7, atk = 2.48 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "Tangled!",
				power = 1700,
				enemies = {
					{ unitId = "redwake_tempest", level = 12, hp = 0.6, atk = 1.6 },
					{ unitId = "redwake_marksman", level = 12, hp = 0.6, atk = 1.6 },
					{ unitId = "redwake_corsair", level = 12, hp = 0.6, atk = 1.6 },
					{ unitId = "redwake_tempest", level = 12, hp = 0.6, atk = 1.6 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "The Last Gust",
				power = 1950,
				enemies = {
					{ unitId = "redwake_corsair", level = 15, hp = 0.6, atk = 2 },
					{ unitId = "redwake_tempest", level = 15, hp = 1.8, atk = 2, boss = true },
					{ unitId = "redwake_corsair", level = 15, hp = 0.6, atk = 2 },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_quick_3",
				text = "Win 3 battles within 5 rounds",
				counter = "QUICK_WINS",
				target = 3,
				reward = tokens(100),
			},
			{
				id = "e_quick_12",
				text = "Win 12 battles within 5 rounds",
				counter = "QUICK_WINS",
				target = 12,
				reward = tokens(140),
			},
			{
				id = "e_quick_30",
				text = "Win 30 battles within 5 rounds",
				counter = "QUICK_WINS",
				target = 30,
				reward = tokens(160),
			},
			{
				id = "e_event_10",
				text = "Win 10 event battles",
				counter = "EVENT_WINS",
				target = 10,
				reward = tokens(100),
			},
			{
				id = "e_chase_60",
				text = "Trigger 60 chases",
				counter = "CHASES_TRIGGERED",
				target = 60,
				reward = tokens(100),
			},
			{
				id = "e_level_8",
				text = "Level up units 8 times",
				counter = "UNITS_LEVELED",
				target = 8,
				reward = tokens(100),
			},
		},
		shop = {
			cosmetic("skin_tidebreaker_kite", "Kite Breaker", 800),
			cosmetic("trail_kite_ribbon", "Kite Ribbon", 350),
			cosmetic("frame_kite_tail", "Kite Tail", 200),
			cosmetic("title_kite_captain", "Kite Captain", 100),
			pet("paper_crane", "Paper Crane", 400),
			pack("GOLD", "Race winnings", 500, 25, 10),
			pack("UNIT_XP", "Flying lessons", 250, 25, 10),
			pack("GEAR_ORE", "Spare string", 25, 30, 6),
		},
	},

	-- Slow and soft: a fort full of tanks and healers that won't come out. Here it
	-- counts who is still standing at the end.
	{
		id = "pillow_fort_2027",
		name = "The Pillow Fort Siege",
		blurb = "They built a fort, and they are not coming out. Get in without anyone getting hurt.",
		tint = { 175, 150, 240 },
		startsAt = utc(2027, 5, 26),
		endsAt = utc(2027, 6, 9),
		headliner = "skin_shrine_tyrant_pajama",
		stages = {
			{
				name = "Shoes Off, Please",
				power = 1150,
				enemies = {
					{ unitId = "redwake_guard", level = 3, hp = 1, atk = 2.85 },
					{ unitId = "duskveil_trainee", level = 3, hp = 1, atk = 2.85 },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "Feathers Everywhere",
				power = 1300,
				enemies = {
					{ unitId = "duskveil_boulder", level = 6, hp = 1, atk = 3.9 },
					{ unitId = "duskveil_medic", level = 6, hp = 1, atk = 3.9 },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "The Blanket Wall",
				power = 1450,
				enemies = {
					{ unitId = "redwake_guard", level = 9, hp = 0.8, atk = 3.8 },
					{ unitId = "redwake_surgeon", level = 9, hp = 0.8, atk = 3.8 },
					{ unitId = "redwake_guard", level = 9, hp = 0.8, atk = 3.8 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "Lights Out",
				power = 1700,
				enemies = {
					{ unitId = "duskveil_boulder", level = 12, hp = 0.7, atk = 1.3 },
					{ unitId = "duskveil_thorn", level = 12, hp = 0.7, atk = 1.3 },
					{ unitId = "duskveil_medic", level = 12, hp = 0.7, atk = 1.3 },
					{ unitId = "duskveil_thorn", level = 12, hp = 0.7, atk = 1.3 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "The One Who Snores",
				power = 1950,
				enemies = {
					{ unitId = "duskveil_boulder", level = 15, hp = 0.7, atk = 1.4 },
					{ unitId = "duskveil_umbra", level = 15, hp = 0.9, atk = 1.4, boss = true },
					{ unitId = "duskveil_medic", level = 15, hp = 0.7, atk = 1.4 },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_flawless_5",
				text = "Win 5 battles without losing a teammate",
				counter = "FLAWLESS_WINS",
				target = 5,
				reward = tokens(100),
			},
			{
				id = "e_flawless_15",
				text = "Win 15 battles without losing a teammate",
				counter = "FLAWLESS_WINS",
				target = 15,
				reward = tokens(140),
			},
			{
				id = "e_flawless_40",
				text = "Win 40 battles without losing a teammate",
				counter = "FLAWLESS_WINS",
				target = 40,
				reward = tokens(160),
			},
			{
				id = "e_gear_4",
				text = "Upgrade gear 4 times",
				counter = "GEAR_UPGRADED",
				target = 4,
				reward = tokens(100),
			},
			{
				id = "e_days_4",
				text = "Check in on 4 days",
				counter = "DAYS_PLAYED",
				target = 4,
				reward = tokens(100),
			},
			{
				id = "e_test_3",
				text = "Test your team 3 times",
				counter = "TEAM_TESTED",
				target = 3,
				reward = tokens(80),
			},
		},
		shop = {
			cosmetic("skin_shrine_tyrant_pajama", "Pajama Tyrant", 800),
			cosmetic("aura_counting_sheep", "Counting Sheep", 350),
			cosmetic("frame_pillow_fort", "Pillow Fort", 200),
			cosmetic("title_pillow_general", "Pillow General", 100),
			pet("moon_rabbit", "Moon Rabbit", 600),
			pack("UNIT_XP", "Bedtime stories", 250, 20, 14),
			pack("GOLD", "Tooth fairy money", 500, 25, 8),
			pack("AWAKEN_MAT", "Awakening Shards", 10, 45, 6),
		},
	},

	-- Wet and rising: one enemy, then two, then three. The quests lead up into the
	-- waves for those who have them, and through the event road for those who don't.
	{
		id = "splash_summit_2027",
		name = "Splash Summit",
		blurb = "The tide comes in one enemy at a time. Climb the wave and jump off the top!",
		tint = { 70, 195, 235 },
		startsAt = utc(2027, 6, 23),
		endsAt = utc(2027, 7, 7),
		headliner = "skin_black_wolf_surf",
		stages = {
			{
				name = "Dip a Toe In",
				power = 1150,
				enemies = {
					{ unitId = "redwake_guard", level = 3, hp = 3.2, atk = 4 },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "Up to the Knees",
				power = 1300,
				enemies = {
					{ unitId = "redwake_deckhand", level = 6, hp = 1.7, atk = 2.9 },
					{ unitId = "redwake_deckhand", level = 6, hp = 1.7, atk = 2.9 },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "Belly First",
				power = 1450,
				enemies = {
					{ unitId = "redwake_deckhand", level = 9, hp = 1.2, atk = 3.4 },
					{ unitId = "duskveil_medic", level = 9, hp = 1.2, atk = 3.4 },
					{ unitId = "redwake_guard", level = 9, hp = 1.2, atk = 3.4 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "Hold Your Nose",
				power = 1700,
				enemies = {
					{ unitId = "redwake_deckhand", level = 12, hp = 0.9, atk = 1.74 },
					{ unitId = "redwake_surgeon", level = 12, hp = 0.9, atk = 1.74 },
					{ unitId = "redwake_deckhand", level = 12, hp = 0.9, atk = 1.74 },
					{ unitId = "duskveil_cleaver", level = 12, hp = 0.9, atk = 1.74 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "The Big One",
				power = 1950,
				enemies = {
					{ unitId = "redwake_deckhand", level = 15, hp = 0.8, atk = 2.2 },
					{ unitId = "redwake_guard", level = 15, hp = 1.3, atk = 2.2, boss = true },
					{ unitId = "redwake_marksman", level = 15, hp = 0.8, atk = 2.2 },
					{ unitId = "redwake_surgeon", level = 15, hp = 0.8, atk = 2.2 },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_event_12",
				text = "Win 12 event battles",
				counter = "EVENT_WINS",
				target = 12,
				reward = tokens(100),
			},
			{
				id = "e_waves_15",
				text = "Clear 15 waves",
				counter = "WAVES_CLEARED",
				target = 15,
				reward = tokens(120),
			},
			{
				id = "e_win_35",
				text = "Win 35 battles",
				counter = "BATTLES_WON",
				target = 35,
				reward = tokens(140),
			},
			{
				id = "e_waves_40",
				text = "Clear 40 waves",
				counter = "WAVES_CLEARED",
				target = 40,
				reward = tokens(140),
			},
			{
				id = "e_upgrade_12",
				text = "Upgrade units or gear 12 times",
				counter = "UPGRADES_DONE",
				target = 12,
				reward = tokens(120),
			},
			{
				id = "e_story_10",
				text = "Win 10 story battles",
				counter = "STORY_CLEARED",
				target = 10,
				reward = tokens(100),
			},
		},
		shop = {
			cosmetic("skin_black_wolf_surf", "Surf Wolf", 800),
			cosmetic("aura_bubble_bath", "Bubble Bath", 350),
			cosmetic("frame_big_splash", "Big Splash", 200),
			cosmetic("title_cannonball", "Cannonball!", 100),
			pet("dewdrop", "Dewdrop", 250),
			pack("GEAR_ORE", "Sea shells", 25, 30, 8),
			pack("GOLD", "Sunken coins", 500, 25, 10),
			pack("UNIT_XP", "Swimming lessons", 250, 25, 10),
		},
	},

	-- Quiet and spooky, but silly: every stage is a story that got bigger each time it
	-- was told. The quests send players back over old roads.
	{
		id = "campfire_tales_2027",
		name = "Campfire Tales",
		blurb = "Tell the old stories again. They get bigger every time. It was THIS tall, honest!",
		tint = { 255, 150, 80 },
		startsAt = utc(2027, 7, 21),
		endsAt = utc(2027, 8, 4),
		headliner = "skin_jade_empress_campfire",
		stages = {
			{
				name = "Something in the Bushes",
				power = 1150,
				enemies = {
					{ unitId = "duskveil_trainee", level = 3, hp = 4, atk = 4, boss = true },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "A Twig Snapped",
				power = 1300,
				enemies = {
					{ unitId = "duskveil_smoke", level = 6, hp = 1.5, atk = 1.95 },
					{ unitId = "duskveil_twin", level = 6, hp = 1.5, atk = 1.95 },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "The Cook Who Never Slept",
				power = 1450,
				enemies = {
					{ unitId = "redwake_deckhand", level = 9, hp = 1, atk = 3.15 },
					{ unitId = "redwake_surgeon", level = 9, hp = 4, atk = 3.15, boss = true },
					{ unitId = "redwake_deckhand", level = 9, hp = 1, atk = 3.15 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "Two Shadows, One Marshmallow",
				power = 1700,
				enemies = {
					{ unitId = "redwake_viper", level = 12, hp = 1.8, atk = 1.75 },
					{ unitId = "redwake_brute", level = 12, hp = 1.8, atk = 1.75 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "And It Was RIGHT BEHIND YOU",
				power = 1950,
				enemies = {
					{ unitId = "redwake_headsman", level = 15, hp = 1, atk = 1.25, boss = true },
					{ unitId = "duskveil_cleaver", level = 15, hp = 1, atk = 1.25, boss = true },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_repeat_10",
				text = "Win 10 battles you have won before",
				counter = "REPEAT_WINS",
				target = 10,
				reward = tokens(100),
			},
			{
				id = "e_repeat_30",
				text = "Win 30 battles you have won before",
				counter = "REPEAT_WINS",
				target = 30,
				reward = tokens(160),
			},
			{
				id = "e_story_8",
				text = "Win 8 story battles",
				counter = "STORY_CLEARED",
				target = 8,
				reward = tokens(100),
			},
			{
				id = "e_story_25",
				text = "Win 25 story battles",
				counter = "STORY_CLEARED",
				target = 25,
				reward = tokens(140),
			},
			{
				id = "e_boss_5",
				text = "Beat a boss 5 times",
				counter = "BOSS_WINS",
				target = 5,
				reward = tokens(120),
			},
			{
				id = "e_chase_80",
				text = "Trigger 80 chases",
				counter = "CHASES_TRIGGERED",
				target = 80,
				reward = tokens(100),
			},
		},
		shop = {
			cosmetic("skin_jade_empress_campfire", "Campfire Empress", 800),
			cosmetic("trail_campfire_sparks", "Campfire Sparks", 350),
			cosmetic("frame_campfire", "Campfire", 200),
			cosmetic("title_marshmallow_expert", "Marshmallow Expert", 100),
			pet("pebble_turtle", "Pebble Turtle", 250),
			pack("AWAKEN_MAT", "Awakening Shards", 10, 45, 7),
			pack("GOLD", "Lost pocket money", 500, 25, 8),
			pack("UNIT_XP", "Camp stories", 250, 25, 10),
		},
	},

	-- Bright and beeping: copies of copies, and it's all about the high score. Long
	-- chains matter here more than winning often.
	{
		id = "insert_coin_2027",
		name = "Insert Coin",
		blurb = "The old arcade is awake. Land long combos and put your name on top!",
		tint = { 95, 225, 125 },
		startsAt = utc(2027, 8, 18),
		endsAt = utc(2027, 9, 1),
		headliner = "skin_limitless_frost_arcade",
		stages = {
			{
				name = "Level 1: Press Start",
				power = 1150,
				enemies = {
					{ unitId = "redwake_deckhand", level = 3, hp = 1.2, atk = 2.85 },
					{ unitId = "redwake_deckhand", level = 3, hp = 1.2, atk = 2.85 },
					{ unitId = "redwake_deckhand", level = 3, hp = 1.2, atk = 2.85 },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "Level 2: Same Guy, New Hat",
				power = 1300,
				enemies = {
					{ unitId = "duskveil_trainee", level = 6, hp = 1, atk = 1.6 },
					{ unitId = "redwake_deckhand", level = 6, hp = 1, atk = 1.6 },
					{ unitId = "duskveil_trainee", level = 6, hp = 1, atk = 1.6 },
					{ unitId = "redwake_deckhand", level = 6, hp = 1, atk = 1.6 },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "Bonus Stage",
				power = 1450,
				enemies = {
					{ unitId = "redwake_marksman", level = 9, hp = 0.8, atk = 1.6 },
					{ unitId = "redwake_marksman", level = 9, hp = 0.8, atk = 1.6 },
					{ unitId = "redwake_marksman", level = 9, hp = 0.8, atk = 1.6 },
					{ unitId = "redwake_marksman", level = 9, hp = 0.8, atk = 1.6 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "Level 99: Glitch",
				power = 1700,
				enemies = {
					{ unitId = "duskveil_sealer", level = 12, hp = 0.9, atk = 1.7 },
					{ unitId = "redwake_tempest", level = 12, hp = 0.9, atk = 1.7 },
					{ unitId = "duskveil_sealer", level = 12, hp = 0.9, atk = 1.7 },
					{ unitId = "redwake_tempest", level = 12, hp = 0.9, atk = 1.7 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "Final Boss (There Is No Phase 2)",
				power = 1950,
				enemies = {
					{ unitId = "redwake_guard", level = 15, hp = 0.8, atk = 1.05 },
					{ unitId = "redwake_captain", level = 15, hp = 1, atk = 1.05, boss = true },
					{ unitId = "redwake_marksman", level = 15, hp = 0.8, atk = 1.05 },
					{ unitId = "redwake_marksman", level = 15, hp = 0.8, atk = 1.05 },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_combo_10",
				text = "Land a 10-hit combo",
				counter = "MAX_COMBO_REACHED",
				target = 10,
				reward = tokens(100),
			},
			{
				id = "e_big_5",
				text = "Win 5 battles with a 10-hit combo",
				counter = "BIG_COMBO_WINS",
				target = 5,
				reward = tokens(120),
			},
			{
				id = "e_combo_14",
				text = "Land a 14-hit combo",
				counter = "MAX_COMBO_REACHED",
				target = 14,
				reward = tokens(120),
			},
			{
				id = "e_big_20",
				text = "Win 20 battles with a 10-hit combo",
				counter = "BIG_COMBO_WINS",
				target = 20,
				reward = tokens(140),
			},
			{
				id = "e_chase_150",
				text = "Trigger 150 chases",
				counter = "CHASES_TRIGGERED",
				target = 150,
				reward = tokens(140),
			},
			{
				id = "e_test_4",
				text = "Test your team 4 times",
				counter = "TEAM_TESTED",
				target = 4,
				reward = tokens(80),
			},
		},
		shop = {
			cosmetic("skin_limitless_frost_arcade", "High Score Frost", 800),
			cosmetic("aura_insert_coin", "Insert Coin", 350),
			cosmetic("frame_high_score", "High Score", 200),
			cosmetic("title_one_more_try", "One More Try", 100),
			pet("button_mouse", "Button Mouse", 250),
			pack("GOLD", "Fistful of coins", 500, 20, 14),
			pack("UNIT_XP", "Cheat sheet", 250, 25, 8),
			pack("GEAR_ORE", "Broken buttons", 25, 30, 6),
		},
	},

	-- Neat and varied: seven small jobs, each a different one, so everybody finds
	-- something. The stages play rock, paper, scissors.
	{
		id = "paper_parade_2027",
		name = "The Paper Parade",
		blurb = "A town made of paper needs a hand. A little bit of everything, please, and no scissors!",
		tint = { 245, 120, 110 },
		startsAt = utc(2027, 9, 29),
		endsAt = utc(2027, 10, 13),
		headliner = "skin_tidebreaker_paper",
		stages = {
			{
				name = "Fold in Half",
				power = 1150,
				enemies = {
					{ unitId = "duskveil_twin", level = 3, hp = 1.26, atk = 2.2 },
					{ unitId = "duskveil_twin", level = 3, hp = 1.26, atk = 2.2 },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "Paper Beats Rock",
				power = 1300,
				enemies = {
					{ unitId = "duskveil_twin", level = 6, hp = 1, atk = 1.5 },
					{ unitId = "duskveil_boulder", level = 6, hp = 1, atk = 1.5 },
					{ unitId = "duskveil_twin", level = 6, hp = 1, atk = 1.5 },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "Scissors Beat Paper",
				power = 1450,
				enemies = {
					{ unitId = "redwake_viper", level = 9, hp = 1, atk = 1.7 },
					{ unitId = "duskveil_thorn", level = 9, hp = 1, atk = 1.7 },
					{ unitId = "redwake_corsair", level = 9, hp = 1, atk = 1.7 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "Rock Beats Everything, Actually",
				power = 1700,
				enemies = {
					{ unitId = "duskveil_boulder", level = 12, hp = 0.7, atk = 1.3 },
					{ unitId = "duskveil_sealer", level = 12, hp = 0.7, atk = 1.3 },
					{ unitId = "duskveil_boulder", level = 12, hp = 0.7, atk = 1.3 },
					{ unitId = "duskveil_sealer", level = 12, hp = 0.7, atk = 1.3 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "The Grand Unfolding",
				power = 1950,
				enemies = {
					{ unitId = "duskveil_twin", level = 15, hp = 0.8, atk = 0.95 },
					{ unitId = "duskveil_umbra", level = 15, hp = 0.9, atk = 0.95, boss = true },
					{ unitId = "duskveil_twin", level = 15, hp = 0.8, atk = 0.95 },
					{ unitId = "duskveil_sealer", level = 15, hp = 0.8, atk = 0.95 },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_win_15",
				text = "Win 15 battles",
				counter = "BATTLES_WON",
				target = 15,
				reward = tokens(100),
			},
			{
				id = "e_upgrade_6",
				text = "Upgrade units or gear 6 times",
				counter = "UPGRADES_DONE",
				target = 6,
				reward = tokens(100),
			},
			{
				id = "e_story_6",
				text = "Win 6 story battles",
				counter = "STORY_CLEARED",
				target = 6,
				reward = tokens(100),
			},
			{
				id = "e_test_1",
				text = "Test your team once",
				counter = "TEAM_TESTED",
				target = 1,
				reward = tokens(50),
			},
			{
				id = "e_summon_5",
				text = "Summon 5 times",
				counter = "SUMMONS_PERFORMED",
				target = 5,
				reward = tokens(100),
			},
			{
				id = "e_quick_5",
				text = "Win 5 battles within 5 rounds",
				counter = "QUICK_WINS",
				target = 5,
				reward = tokens(120),
			},
			{
				id = "e_flawless_10",
				text = "Win 10 battles without losing a teammate",
				counter = "FLAWLESS_WINS",
				target = 10,
				reward = tokens(120),
			},
		},
		shop = {
			cosmetic("skin_tidebreaker_paper", "Paper Breaker", 800),
			cosmetic("trail_paper_planes", "Paper Planes", 350),
			cosmetic("frame_folded_paper", "Folded Paper", 200),
			cosmetic("title_origami_ninja", "Origami Ninja", 100),
			pet("paper_crane", "Paper Crane", 400),
			pack("UNIT_XP", "Paper notes", 250, 25, 10),
			pack("GOLD", "Play money", 500, 25, 8),
			pack("AWAKEN_MAT", "Awakening Shards", 10, 45, 7),
		},
	},

	-- Dark and dressed up: a boss behind every door, and the quests are a boss hunt.
	{
		id = "masquerade_2027",
		name = "Midnight Masquerade",
		blurb = "A costume party where every guest is a boss. Bring candy, or bring a good team.",
		tint = { 170, 100, 230 },
		startsAt = utc(2027, 10, 27),
		endsAt = utc(2027, 11, 10),
		headliner = "skin_black_wolf_pumpkin",
		stages = {
			{
				name = "Knock, Knock",
				power = 1150,
				enemies = {
					{ unitId = "redwake_brute", level = 3, hp = 2.88, atk = 2.72, boss = true },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "Guess Who?",
				power = 1300,
				enemies = {
					{ unitId = "duskveil_smoke", level = 6, hp = 1, atk = 1.75 },
					{ unitId = "redwake_viper", level = 6, hp = 2.2, atk = 1.75, boss = true },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "The Butler Did It",
				power = 1450,
				enemies = {
					{ unitId = "duskveil_medic", level = 9, hp = 0.9, atk = 2.65 },
					{ unitId = "duskveil_thorn", level = 9, hp = 2, atk = 2.65, boss = true },
					{ unitId = "duskveil_medic", level = 9, hp = 0.9, atk = 2.65 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "The Costume Contest",
				power = 1700,
				enemies = {
					{ unitId = "duskveil_trainee", level = 12, hp = 0.8, atk = 1.3 },
					{ unitId = "duskveil_cleaver", level = 12, hp = 1, atk = 1.3, boss = true },
					{ unitId = "duskveil_trainee", level = 12, hp = 0.8, atk = 1.3 },
					{ unitId = "redwake_deckhand", level = 12, hp = 0.8, atk = 1.3 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "Masks Off!",
				power = 1950,
				enemies = {
					{ unitId = "duskveil_umbra", level = 15, hp = 0.9, atk = 1.4, boss = true },
					{ unitId = "redwake_captain", level = 15, hp = 0.9, atk = 1.4, boss = true },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_boss_3",
				text = "Beat a boss 3 times",
				counter = "BOSS_WINS",
				target = 3,
				reward = tokens(100),
			},
			{
				id = "e_boss_10",
				text = "Beat a boss 10 times",
				counter = "BOSS_WINS",
				target = 10,
				reward = tokens(140),
			},
			{
				id = "e_boss_25",
				text = "Beat a boss 25 times",
				counter = "BOSS_WINS",
				target = 25,
				reward = tokens(160),
			},
			{
				id = "e_level_10",
				text = "Level up units 10 times",
				counter = "UNITS_LEVELED",
				target = 10,
				reward = tokens(100),
			},
			{
				id = "e_big_8",
				text = "Win 8 battles with a 10-hit combo",
				counter = "BIG_COMBO_WINS",
				target = 8,
				reward = tokens(120),
			},
			{
				id = "e_summon_5",
				text = "Summon 5 times",
				counter = "SUMMONS_PERFORMED",
				target = 5,
				reward = tokens(100),
			},
		},
		shop = {
			cosmetic("skin_black_wolf_pumpkin", "Pumpkin Wolf", 800),
			cosmetic("aura_bat_parade", "Bat Parade", 350),
			cosmetic("frame_pumpkin_patch", "Pumpkin Patch", 200),
			cosmetic("title_boo_crew", "Boo Crew", 100),
			pet("spore_cap", "Spore Cap", 400),
			pack("AWAKEN_MAT", "Awakening Shards", 10, 40, 8),
			pack("GOLD", "Candy money", 500, 25, 8),
			pack("GEAR_ORE", "Dented armor", 25, 30, 6),
		},
	},

	-- Steady and mechanical: long fights against a crew that keeps going. Most quests
	-- count wins on the event road itself, and its shop has gear.
	{
		id = "clockwork_relay_2027",
		name = "The Clockwork Relay",
		blurb = "The town clock has stopped. Run the relay, stage after stage, and wind it up again.",
		tint = { 225, 175, 90 },
		startsAt = utc(2027, 11, 24),
		endsAt = utc(2027, 12, 8),
		headliner = "skin_shrine_tyrant_clockwork",
		stages = {
			{
				name = "Wind It Up",
				power = 1150,
				enemies = {
					{ unitId = "redwake_guard", level = 3, hp = 1.4, atk = 3.65 },
					{ unitId = "redwake_deckhand", level = 3, hp = 1.4, atk = 3.65 },
				},
				tokens = 8,
				firstClear = tokens(50, { GOLD = 300 }),
			},
			{
				name = "Tick",
				power = 1300,
				enemies = {
					{ unitId = "redwake_corsair", level = 6, hp = 1.3, atk = 1.05 },
					{ unitId = "redwake_corsair", level = 6, hp = 1.3, atk = 1.05 },
					{ unitId = "redwake_corsair", level = 6, hp = 1.3, atk = 1.05 },
				},
				tokens = 10,
				firstClear = tokens(60, { UNIT_XP = 200 }),
			},
			{
				name = "Tock",
				power = 1450,
				enemies = {
					{ unitId = "duskveil_thorn", level = 9, hp = 1, atk = 1.15 },
					{ unitId = "duskveil_thorn", level = 9, hp = 1, atk = 1.15 },
					{ unitId = "duskveil_thorn", level = 9, hp = 1, atk = 1.15 },
				},
				tokens = 12,
				firstClear = tokens(80, { GEAR_ORE = 30 }),
			},
			{
				name = "Overtime",
				power = 1700,
				enemies = {
					{ unitId = "redwake_brute", level = 12, hp = 1, atk = 1.7 },
					{ unitId = "redwake_surgeon", level = 12, hp = 1, atk = 1.7 },
					{ unitId = "redwake_guard", level = 12, hp = 1, atk = 1.7 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "Twelve O'Clock",
				power = 1950,
				enemies = {
					{ unitId = "duskveil_boulder", level = 15, hp = 0.8, atk = 1 },
					{ unitId = "redwake_headsman", level = 15, hp = 1, atk = 1, boss = true },
					{ unitId = "duskveil_medic", level = 15, hp = 0.8, atk = 1 },
					{ unitId = "redwake_marksman", level = 15, hp = 0.8, atk = 1 },
				},
				tokens = 18,
				firstClear = tokens(150, { AWAKEN_MAT = 25 }),
			},
		},
		quests = {
			{
				id = "e_event_5",
				text = "Win 5 event battles",
				counter = "EVENT_WINS",
				target = 5,
				reward = tokens(80),
			},
			{
				id = "e_event_15",
				text = "Win 15 event battles",
				counter = "EVENT_WINS",
				target = 15,
				reward = tokens(120),
			},
			{
				id = "e_event_30",
				text = "Win 30 event battles",
				counter = "EVENT_WINS",
				target = 30,
				reward = tokens(140),
			},
			{
				id = "e_event_50",
				text = "Win 50 event battles",
				counter = "EVENT_WINS",
				target = 50,
				reward = tokens(160),
			},
			{
				id = "e_gear_6",
				text = "Upgrade gear 6 times",
				counter = "GEAR_UPGRADED",
				target = 6,
				reward = tokens(120),
			},
			{
				id = "e_gold_5000",
				text = "Spend 5,000 gold",
				counter = "GOLD_SPENT",
				target = 5000,
				reward = tokens(100),
			},
		},
		shop = {
			cosmetic("skin_shrine_tyrant_clockwork", "Clockwork Tyrant", 800),
			cosmetic("trail_loose_gears", "Loose Gears", 350),
			cosmetic("frame_clockwork", "Clockwork", 200),
			cosmetic("title_wound_up", "All Wound Up", 100),
			gear("weapon_refined", "Rare Weapon", "CRIT_DMG", 150),
			gear("charm_def_refined", "Rare Charm", "HP", 150),
			pack("GEAR_ORE", "Spare parts", 25, 25, 12),
			pack("GOLD", "Lost time, in coins", 500, 25, 8),
		},
	},

	-- Calm and cozy: come back when you like, warm up, light a lantern.
	{
		id = "snow_lanterns_2027",
		name = "Snow Lantern Festival",
		blurb = "The town went dark in the snow. Win battles to light the lanterns again.",
		tint = { 150, 185, 255 },
		startsAt = utc(2027, 12, 22),
		endsAt = utc(2028, 1, 5),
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
					{ unitId = "duskveil_trainee", level = 6, hp = 1.4, atk = 1.57 },
					{ unitId = "duskveil_smoke", level = 6, hp = 1.4, atk = 1.57 },
					{ unitId = "duskveil_trainee", level = 6, hp = 1.4, atk = 1.57 },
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
					{ unitId = "duskveil_twin", level = 12, hp = 0.8, atk = 1.28 },
					{ unitId = "duskveil_smoke", level = 12, hp = 0.8, atk = 1.28 },
					{ unitId = "duskveil_twin", level = 12, hp = 0.8, atk = 1.28 },
					{ unitId = "duskveil_medic", level = 12, hp = 0.8, atk = 1.28 },
				},
				tokens = 15,
				firstClear = tokens(100, { GOLD = 800 }),
			},
			{
				name = "A Hundred Lights",
				power = 1950,
				enemies = {
					{ unitId = "duskveil_boulder", level = 15, hp = 1, atk = 1.01 },
					{ unitId = "duskveil_cleaver", level = 15, hp = 1, atk = 1.01, boss = true },
					{ unitId = "duskveil_sealer", level = 15, hp = 1, atk = 1.01 },
					{ unitId = "duskveil_medic", level = 15, hp = 1, atk = 1.01 },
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
}

return table.freeze({
	list = list, -- in start order; each starts after the last one's shop closed
	GRACE = 7 * 86400,
})
