--!strict
-- Every battle against the game: story chapters (one world each, a mid-boss at
-- stage 5 and the boss at 10; enemies are the world's mobs, in slot order), Infinite Waves, the training
-- dummy and the prologue. Waves are worked out from their number, so there is no
-- last one. Numbers are checked by tools/economy_sim and tests/meta/stages.
--
-- Stage ids: "s1-01", "wave-17", "dummy", "prologue". Event stages ("event-1")
-- are in Data/Events and reach battles through Domains/Stages.

local Economy = require("./Economy")
local Types = require("../Meta/Types")

type Reward = Types.Reward

export type Enemy = {
	unitId: string, -- a mob or a playable unit
	level: number,
	hp: number?, -- multipliers on top of the level
	atk: number?,
	boss: boolean?,
}

-- What the third star asks for.
export type StarGoal = { kind: "COMBO" | "CHASES" | "ROUNDS", value: number, text: string }

export type Modifier = {
	id: string,
	name: string,
	text: string,
	hp: number?, -- enemy multipliers
	atk: number?,
	def: number?,
	shield: number?, -- enemies start with a shield of this share of max HP
}

export type StageDef = {
	id: string,
	kind: "STORY" | "WAVE" | "EVENT" | "DUMMY" | "PROLOGUE",
	name: string,
	text: string, -- one line of flavor
	tint: { number }, -- backdrop color, 0-255
	enemies: { Enemy },
	power: number, -- recommended team power
	reward: Reward, -- every win
	firstClear: Reward?, -- on top of `reward`, once
	boss: boolean,
	chapter: number?,
	index: number?, -- stage in the chapter, or wave number
	star: StarGoal?,
	modifier: Modifier?,
	maxRounds: number?,
	team: { string }?, -- fixed player team at level 1
}

export type Chest = { stars: number, reward: Reward }
export type Chapter = { id: number, name: string, stages: { string }, chests: { Chest } }

local function combo(hits: number): StarGoal
	return { kind = "COMBO", value = hits, text = `Land a {hits}-hit combo` }
end
local function chases(count: number): StarGoal
	return { kind = "CHASES", value = count, text = `Chase {count} times` }
end
local function rounds(count: number): StarGoal
	return { kind = "ROUNDS", value = count, text = `Win within {count} rounds` }
end

local byId: { [string]: StageDef } = {}

---------------------------------------------------------------------------
-- Chapter 1
---------------------------------------------------------------------------

local CHAPTER_1: { any } = {
	{
		name = "Low Tide",
		text = "The harbor crew's new recruits. Go easy on them!",
		tint = { 255, 255, 255 },
		enemies = { { unitId = "redwake_deckhand", level = 1 }, { unitId = "redwake_deckhand", level = 1 } },
		power = 900,
		star = combo(5),
		firstClear = { resources = { GOLD = 100, UNIT_XP = 50 } },
	},
	{
		name = "Crossed Blades",
		text = "A duelist has been waiting all night for someone good.",
		tint = { 255, 255, 255 },
		enemies = {
			{ unitId = "redwake_corsair", level = 1 },
			{ unitId = "redwake_deckhand", level = 1 },
			{ unitId = "redwake_deckhand", level = 1 },
		},
		power = 950,
		star = rounds(5),
		firstClear = { resources = { GOLD = 100, UNIT_XP = 50 } },
	},
	{
		name = "Green Water",
		text = "Something under the pier smells like poison.",
		tint = { 225, 255, 225 },
		enemies = {
			{ unitId = "redwake_deckhand", level = 2 },
			{ unitId = "redwake_viper", level = 2 },
			{ unitId = "redwake_corsair", level = 2 },
		},
		power = 1050,
		star = chases(4),
		firstClear = { resources = { GOLD = 150, UNIT_XP = 75 } },
	},
	{
		name = "Powder Deck",
		text = "Dredge blocks the way while the gunners reload. Wear the shield down!",
		tint = { 255, 235, 215 },
		enemies = {
			{ unitId = "redwake_guard", level = 3 },
			{ unitId = "redwake_marksman", level = 3 },
			{ unitId = "redwake_deckhand", level = 3 },
			{ unitId = "redwake_marksman", level = 3 },
		},
		power = 1150,
		star = combo(12),
		firstClear = { resources = { GOLD = 150, UNIT_XP = 75 } },
	},
	{
		name = "The Executioner",
		text = "Cinder has never needed a second swing.",
		tint = { 255, 205, 195 },
		enemies = {
			{ unitId = "redwake_headsman", level = 4, boss = true },
			{ unitId = "redwake_deckhand", level = 4 },
			{ unitId = "redwake_corsair", level = 4 },
		},
		power = 1250,
		boss = true,
		star = chases(6),
		firstClear = { resources = { GOLD = 250, UNIT_XP = 125, FREE_GEMS = 100 } },
	},
	{
		name = "Storm Warning",
		text = "The wind is on their side tonight.",
		tint = { 205, 215, 255 },
		enemies = {
			{ unitId = "redwake_corsair", level = 5 },
			{ unitId = "redwake_tempest", level = 5 },
			{ unitId = "redwake_brute", level = 5 },
			{ unitId = "redwake_viper", level = 5 },
		},
		power = 1300,
		star = combo(15),
		firstClear = {
			resources = { GOLD = 200, UNIT_XP = 100, GEAR_ORE = 20 },
			gear = {
				{ defId = "weapon_common", secondary = "CRIT_RATE" },
				{ defId = "charm_hp_common", secondary = "DEF" },
			},
		},
	},
	{
		name = "Doctor's Orders",
		text = "Doc Brine patches them up as fast as you knock them down.",
		tint = { 255, 255, 255 },
		enemies = {
			{ unitId = "redwake_guard", level = 5 },
			{ unitId = "redwake_surgeon", level = 5 },
			{ unitId = "redwake_brute", level = 5 },
			{ unitId = "redwake_marksman", level = 5 },
		},
		power = 1400,
		star = rounds(7),
		firstClear = {
			resources = { GOLD = 200, UNIT_XP = 100, GEAR_ORE = 20 },
			gear = { { defId = "weapon_common", secondary = "CRIT_DMG" } },
		},
	},
	{
		name = "Broadside",
		text = "All cannons, all at once.",
		tint = { 255, 220, 205 },
		enemies = {
			{ unitId = "redwake_brute", level = 6 },
			{ unitId = "redwake_marksman", level = 6 },
			{ unitId = "redwake_corsair", level = 6 },
			{ unitId = "redwake_tempest", level = 6 },
		},
		power = 1450,
		star = chases(7),
		firstClear = { resources = { GOLD = 200, UNIT_XP = 100, AWAKEN_MAT = 25 } },
	},
	{
		name = "Last Watch",
		text = "Get past Cinder one more time, and the captain is next.",
		tint = { 215, 205, 245 },
		enemies = {
			{ unitId = "redwake_headsman", level = 6 },
			{ unitId = "redwake_surgeon", level = 6 },
			{ unitId = "redwake_guard", level = 6 },
			{ unitId = "redwake_viper", level = 6 },
		},
		power = 1500,
		star = rounds(8),
		firstClear = {
			resources = { GOLD = 200, UNIT_XP = 100, GEAR_ORE = 20 },
			gear = { { defId = "charm_def_common", secondary = "HP" } },
		},
	},
	{
		name = "Captain Rosa",
		text = "The whole harbor answers to her. Bring everything you have!",
		tint = { 255, 200, 215 },
		enemies = {
			{ unitId = "redwake_guard", level = 6 },
			{ unitId = "redwake_captain", level = 6, boss = true },
			{ unitId = "redwake_headsman", level = 6 },
			{ unitId = "redwake_surgeon", level = 6 },
		},
		power = 1600,
		boss = true,
		star = combo(15),
		firstClear = {
			resources = { GOLD = 300, UNIT_XP = 150, FREE_GEMS = 500, GEAR_ORE = 40 },
			gear = { { defId = "weapon_refined", secondary = "CRIT_RATE" } },
		},
	},
}

local chapter1: Chapter = {
	id = 1,
	name = "Redwake Harbor",
	stages = {},
	chests = {
		{ stars = 10, reward = { resources = { GOLD = 200, UNIT_XP = 100, GEAR_ORE = 30 } } },
		{ stars = 20, reward = { resources = { GOLD = 300, UNIT_XP = 150, GEAR_ORE = 60 } } },
		{
			stars = 27,
			reward = {
				resources = { GOLD = 500, UNIT_XP = 250, GEAR_ORE = 100 },
				cosmetics = { "title_road_master" },
			},
		},
	},
}
for i, stage in CHAPTER_1 do
	stage.id = string.format("s1-%02d", i)
	stage.kind = "STORY"
	stage.chapter = 1
	stage.index = i
	stage.boss = stage.boss == true
	stage.reward = { resources = Economy.STORY_REPEAT }
	byId[stage.id] = stage
	table.insert(chapter1.stages, stage.id)
end

---------------------------------------------------------------------------
-- Prologue and training dummy
---------------------------------------------------------------------------

byId.prologue = {
	id = "prologue",
	kind = "PROLOGUE",
	name = "First Fight",
	text = "Show them what your team can do!",
	tint = { 255, 200, 150 },
	enemies = {
		{ unitId = "iron_monk", level = 1, atk = 0.5 },
		{ unitId = "gale_ronin", level = 1, atk = 0.5 },
	},
	power = 0,
	reward = {},
	boss = false,
	team = { "yellow_flash", "crimson_crow", "lightning_avenger", "orange_fox_ninja" },
}

byId.dummy = {
	id = "dummy",
	kind = "DUMMY",
	name = "Training Dummy",
	text = "It can't lose, and it doesn't mind.",
	tint = { 215, 205, 190 },
	enemies = {},
	power = 0,
	reward = {},
	boss = false,
	maxRounds = 4,
}

---------------------------------------------------------------------------
-- Infinite Waves
---------------------------------------------------------------------------

local MAX_WAVE = 9999

-- `strength` multiplies HP and ATK. It evens the line-ups out, so that a team of
-- the wave's own level wins about half the time whichever one comes up.
local WAVE_TEAMS = {
	{ strength = 1.18, units = { "gale_ronin", "flame_fist", "iron_monk", "venom_shade" } },
	{ strength = 1.08, units = { "venom_shade", "gale_ronin", "lotus_sage", "flame_fist" } },
	{ strength = 1.27, units = { "iron_monk", "orange_fox_ninja", "gale_ronin", "lotus_sage" } },
	{ strength = 1.3, units = { "flame_fist", "crimson_crow", "venom_shade", "iron_monk" } },
	{ strength = 0.97, units = { "gale_ronin", "lightning_avenger", "flame_fist", "venom_shade" } },
	{ strength = 0.92, units = { "yellow_flash", "iron_monk", "venom_shade", "gale_ronin" } },
	{ strength = 0.95, units = { "lotus_sage", "flame_fist", "limitless_frost", "gale_ronin" } },
}
local WAVE_BOSSES = { -- the boss stands in the middle, with double HP
	{ strength = 1.3, units = { "venom_shade", "lightning_avenger", "gale_ronin" } },
	{ strength = 1.75, units = { "gale_ronin", "crimson_crow", "lotus_sage" } },
	{ strength = 1.1, units = { "iron_monk", "yellow_flash", "flame_fist" } },
	{ strength = 1.35, units = { "flame_fist", "orange_fox_ninja", "venom_shade" } },
	{ strength = 1.23, units = { "lotus_sage", "limitless_frost", "gale_ronin" } },
}
local WAVE_TINTS = {
	{ 255, 214, 160 },
	{ 170, 210, 235 },
	{ 165, 225, 160 },
	{ 175, 150, 215 },
	{ 255, 170, 150 },
}

-- One at a time, ten waves each, in turn. Waves 1-10 have none.
local MODIFIERS: { Modifier } = {
	{ id = "STURDY", name = "Sturdy", text = "Enemies have 15% more HP.", hp = 1.15 },
	{ id = "FIERCE", name = "Fierce", text = "Enemies have 10% more ATK.", atk = 1.1 },
	{ id = "SHIELDED", name = "Shielded", text = "Enemies start with a Shield.", shield = 0.15 },
	{ id = "ARMORED", name = "Armored", text = "Enemies have 25% more DEF.", def = 1.25 },
}

-- Boss gear takes turns through these; deeper waves give better quality.
local WAVE_GEAR = {
	{ item = "weapon", secondary = "CRIT_RATE" },
	{ item = "charm_hp", secondary = "DEF" },
	{ item = "weapon", secondary = "CRIT_DMG" },
	{ item = "charm_def", secondary = "HP" },
}

local GEM_WAVES = 25 -- a first clear pays gems once every this many waves
local WAVE_GEMS = 50

local function waveGear(n: number, quality: number): any
	local pick = WAVE_GEAR[(n // Economy.WAVE_BOSS_EVERY - 1) % #WAVE_GEAR + 1]
	local names = { "common", "refined", "masterwork" }
	return { defId = `{pick.item}_{names[math.min(quality, #names)]}`, secondary = pick.secondary }
end

local Stages = {}

function Stages.wave(n: number): StageDef
	local boss = n % Economy.WAVE_BOSS_EVERY == 0
	local checkpoint = n % Economy.WAVE_CHECKPOINT_EVERY == 0
	local block = (n - 1) // Economy.WAVE_CHECKPOINT_EVERY
	local modifier = if block > 0 then MODIFIERS[(block - 1) % #MODIFIERS + 1] else nil
	local level = 8 + n // 2

	local lineup = if boss
		then WAVE_BOSSES[(n // Economy.WAVE_BOSS_EVERY - 1) % #WAVE_BOSSES + 1]
		else WAVE_TEAMS[(n - 1) % #WAVE_TEAMS + 1]
	local enemies: { Enemy } = {}
	for i, unitId in lineup.units do
		local isBoss = boss and i == 2
		table.insert(enemies, {
			unitId = unitId,
			level = level,
			hp = lineup.strength * (if isBoss then 2 else 1),
			atk = lineup.strength,
			boss = isBoss,
		})
	end

	local mult = if boss then Economy.WAVE_BOSS_MULT else 1
	local reward: Reward = {
		resources = {
			GOLD = Economy.WAVE_REPEAT.GOLD * mult,
			UNIT_XP = Economy.WAVE_REPEAT.UNIT_XP * mult,
			GEAR_ORE = if boss then Economy.WAVE_BOSS_ORE else nil,
		} :: any,
	}
	local quality = if n < 25 then 1 elseif n < 50 then 2 else 3
	if boss then
		reward.gear = { waveGear(n, quality) }
	end
	local first: { [string]: number } = {}
	if checkpoint then
		first.AWAKEN_MAT = 10
		first.GEAR_ORE = 30
	end
	if n % GEM_WAVES == 0 then
		first.FREE_GEMS = WAVE_GEMS
	end

	return {
		id = `wave-{n}`,
		kind = "WAVE",
		name = if boss then `Boss Wave {n}` else `Wave {n}`,
		text = if modifier then modifier.text else "They keep coming. Keep going!",
		tint = WAVE_TINTS[block % #WAVE_TINTS + 1],
		enemies = enemies,
		power = 1600 + 30 * n,
		reward = reward,
		firstClear = if next(first)
			then { resources = first, gear = if checkpoint then { waveGear(n, quality + 1) } else nil }
			else nil,
		boss = boss,
		index = n,
		modifier = modifier,
	}
end

-- nil for anything that isn't a stage.
function Stages.get(stageId: string): StageDef?
	local digits = string.match(stageId, "^wave%-([1-9]%d*)$")
	if digits then
		local n = tonumber(digits) :: number
		return if n <= MAX_WAVE then Stages.wave(n) else nil
	end
	return byId[stageId]
end

Stages.chapters = table.freeze({ chapter1 }) :: { Chapter }
Stages.modifiers = table.freeze(MODIFIERS)

return table.freeze(Stages)
