--!strict
-- Every battle against the game: story chapters (one world each, in Data/Story;
-- a mid-boss at stage 5 and the boss at 10; enemies are the world's mobs, in slot
-- order), the same chapters in Hard Mode, Infinite Waves, the training dummy and
-- the prologue. Waves are worked out from their number, so there is no last one:
-- the first sixty from the line-ups below, later ones from Data/WaveCrews.
-- Tune with tools/stage_check; tests/meta/stages holds the numbers in place.
--
-- Stage ids: "s1-01", "h1-01" (Hard Mode), "wave-17", "dummy", "prologue". Event
-- stages ("event-1") are in Data/Events and reach battles through Domains/Stages.

local BattleTypes = require("../BattleSim/Types")
local BlankPage = require("./Story/BlankPage")
local CapelineCity = require("./Story/CapelineCity")
local CloudpeakTournament = require("./Story/CloudpeakTournament")
local CurseboundAcademy = require("./Story/CurseboundAcademy")
local DuskveilVillage = require("./Story/DuskveilVillage")
local EclipseKeep = require("./Story/EclipseKeep")
local Economy = require("./Economy")
local Gear = require("./Gear")
local LastRampart = require("./Story/LastRampart")
local MidnightRailway = require("./Story/MidnightRailway")
local PalebellCourt = require("./Story/PalebellCourt")
local RedwakeHarbor = require("./Story/RedwakeHarbor")
local Scenes = require("./Scenes")
local Types = require("../Meta/Types")
local Units = require("./Units")
local WaveCrews = require("./WaveCrews")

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

-- How often is in Data/Drops; `odds` names how good it is there.
export type Drop = { item: string, odds: string }

export type Modifier = {
	id: string,
	name: string,
	text: string,
	hp: number?, -- enemy multipliers
	atk: number?,
	def: number?,
	shield: number?, -- enemies start with a shield of this share of max HP
	crit: number?, -- added to their crit chance
	immune: { BattleTypes.StatusId }?, -- statuses that do nothing to them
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
	drop: Drop?, -- a story boss's unique item, for winning again
	chapter: number?,
	world: number?, -- the chapter whose place, crew and song a deep wave has
	index: number?, -- stage in the chapter, or wave number
	hard: boolean?, -- a Hard Mode stage: same chapter and index, its own id and stars
	star: StarGoal?,
	modifier: Modifier?,
	field: BattleTypes.FieldDef?, -- the battlefield's own rule (docs/01-gameplay/enemy-toolbox.md)
	maxRounds: number?,
	team: { string }?, -- fixed player team at level 1
	opens: string?, -- who of `team` has the first turn, however slow
	scenes: Scenes.StageScenes?, -- story scenes; none in Hard Mode
}

export type Chest = { stars: number, reward: Reward }
export type Chapter = {
	id: number,
	name: string,
	hard: boolean,
	stages: { string },
	chests: { Chest },
	intro: Scenes.Scene?, -- shown when the chapter is first opened; none in Hard Mode
}

local GOAL_TEXT = { COMBO = "Land a %d-hit combo", CHASES = "Chase %d times", ROUNDS = "Win within %d rounds" }

local byId: { [string]: StageDef } = {}

-- One at a time, ten waves each, in turn; waves 1-10 have none. Hard Mode stages
-- take turns through them too.
local MODIFIERS: { Modifier } = {
	{ id = "STURDY", name = "Sturdy", text = "Enemies have 15% more HP.", hp = 1.15 },
	{ id = "FIERCE", name = "Fierce", text = "Enemies have 10% more ATK.", atk = 1.1 },
	{ id = "SHIELDED", name = "Shielded", text = "Enemies start with a Shield.", shield = 0.15 },
	{ id = "ARMORED", name = "Armored", text = "Enemies have 25% more DEF.", def = 1.25 },
}

---------------------------------------------------------------------------
-- Story: one file per world. A new chapter is a new line here.
---------------------------------------------------------------------------

local WORLDS: { any } = {
	RedwakeHarbor,
	DuskveilVillage,
	PalebellCourt,
	MidnightRailway,
	CurseboundAcademy,
	LastRampart,
	CapelineCity,
	CloudpeakTournament,
	EclipseKeep,
	BlankPage,
}

-- The enemies of a story stage. `row` has their level and the multipliers that
-- make the stage as hard as it should be; `stage` says who they are.
local function lineup(stage: any, row: any): { Enemy }
	local out: { Enemy } = {}
	for i, entry in stage.enemies do
		local who: any = if type(entry) == "string" then { id = entry, hp = 1 } else entry
		out[i] = {
			unitId = who.id,
			level = row.level,
			hp = who.hp * row.hp,
			atk = row.atk,
			boss = stage.boss == i,
		}
	end
	return out
end

local function goal(star: any): StarGoal
	return { kind = star.kind, value = star.value, text = string.format((GOAL_TEXT :: any)[star.kind], star.value) }
end

local chapters: { Chapter }, hard: { Chapter } = {}, {}
for id, world in WORLDS do
	local normal: Chapter =
		{ id = id, name = world.name, hard = false, stages = {}, chests = world.chests, intro = world.intro }
	local tough: Chapter = { id = id, name = world.name, hard = true, stages = {}, chests = world.hard.chests }
	for i, stage in world.stages do
		local base: StageDef = {
			id = string.format("s%d-%02d", id, i),
			kind = "STORY",
			name = stage.name,
			text = stage.text,
			tint = stage.tint,
			enemies = lineup(stage, stage),
			power = stage.power,
			reward = { resources = world.repeats },
			firstClear = stage.firstClear,
			boss = stage.boss ~= nil,
			drop = if stage.drop then { item = stage.drop, odds = "STORY" } else nil,
			chapter = id,
			index = i,
			star = goal(stage.star),
			field = (stage :: any).field,
			scenes = stage.scenes,
		}
		byId[base.id] = base
		table.insert(normal.stages, base.id)

		local row = world.hard.stages[i]
		local again = table.clone(base)
		again.id = string.format("h%d-%02d", id, i)
		again.hard = true
		again.scenes = nil
		again.enemies = lineup(stage, row)
		again.power = row.power
		again.reward = { resources = world.hard.repeats }
		again.drop = if stage.drop then { item = stage.drop, odds = "HARD" } else nil
		again.firstClear = {
			resources = if stage.boss then world.hard.boss else world.hard.first,
			pets = (row :: any).pets,
			gear = if stage.drop then { { defId = Gear.itemId(stage.drop, "EPIC") } } else (row :: any).gear,
		} :: any
		again.star = goal(row.star)
		again.modifier = MODIFIERS[(i - 1) % #MODIFIERS + 1]
		byId[again.id] = again
		table.insert(tough.stages, again.id)
	end
	chapters[id], hard[id] = normal, tough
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
	enemies = { -- tough enough to still stand when the whole team has chased them
		{ unitId = "redwake_deckhand", level = 1, hp = 2, atk = 0.4 },
		{ unitId = "redwake_deckhand", level = 1, hp = 2, atk = 0.4 },
		{ unitId = "redwake_deckhand", level = 1, hp = 2, atk = 0.4 },
	},
	power = 0,
	reward = {},
	boss = false,
	team = { "orange_fox_ninja", "crimson_crow", "tidebreaker", "lightning_avenger" }, -- Profile.STARTERS
	opens = "tidebreaker", -- all four chase after each of his moves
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

-- Who stands where. Mostly crews; now and then a playable unit joins as a rival.
-- `strength` multiplies HP and ATK and evens the line-ups out, so a team of the
-- wave's own power wins about as often whichever one comes up. WAVE_HP and
-- WAVE_ATK keep the fights short.
local WAVE_TEAMS = {
	{ strength = 1.1, units = { "redwake_corsair", "redwake_viper", "redwake_deckhand", "redwake_marksman" } },
	{ strength = 1.1, units = { "duskveil_trainee", "duskveil_smoke", "duskveil_trainee", "duskveil_sealer" } },
	{ strength = 1, units = { "redwake_guard", "redwake_tempest", "redwake_brute", "redwake_surgeon" } },
	{ strength = 0.78, units = { "redwake_brute", "gale_ronin", "redwake_corsair", "redwake_marksman" } },
	{ strength = 0.81, units = { "duskveil_twin", "duskveil_thorn", "duskveil_twin", "duskveil_smoke" } },
	{ strength = 0.92, units = { "redwake_guard", "redwake_marksman", "redwake_corsair", "redwake_tempest" } },
	{ strength = 1, units = { "duskveil_boulder", "duskveil_medic", "duskveil_thorn", "duskveil_sealer" } },
	{ strength = 0.85, units = { "duskveil_twin", "venom_shade", "duskveil_boulder", "duskveil_medic" } },
	{ strength = 0.93, units = { "redwake_brute", "redwake_viper", "redwake_brute", "redwake_surgeon" } },
}
local WAVE_BOSSES = { -- the boss stands in the middle, with extra HP
	{ strength = 1.05, units = { "redwake_deckhand", "redwake_headsman", "redwake_corsair" } },
	{ strength = 1.05, units = { "redwake_guard", "redwake_captain", "redwake_marksman" } },
	{ strength = 0.7, units = { "duskveil_twin", "lightning_avenger", "duskveil_thorn" } },
	{ strength = 0.77, units = { "duskveil_smoke", "duskveil_cleaver", "duskveil_twin" } },
	{ strength = 0.76, units = { "duskveil_boulder", "duskveil_umbra", "duskveil_twin" } },
	{ strength = 0.76, units = { "redwake_viper", "shrine_tyrant", "redwake_brute" } },
}
-- Units hit many times a turn and mobs once, so a rival needs less ATK and more HP
-- than the crew around them to be worth the name.
local RIVAL = { hp = 1.6, atk = 1.5 }
local WAVE_HP, WAVE_ATK, WAVE_BOSS_HP = 0.75, 1.3, 1.7
-- Crews with tricks take longer to beat, so in deep waves they have less HP and hit
-- harder.
local DEEP_HP, DEEP_ATK, DEEP_BOSS_HP = 0.5, 1.6, 1.5
local WAVE_TINTS = {
	{ 255, 214, 160 },
	{ 170, 210, 235 },
	{ 165, 225, 160 },
	{ 175, 150, 215 },
	{ 255, 170, 150 },
}

-- Boss gear takes turns through these; deeper waves give better quality.
local WAVE_GEAR = {
	{ item = "weapon", secondary = "CRIT_RATE" },
	{ item = "charm_hp", secondary = "DEF" },
	{ item = "weapon", secondary = "CRIT_DMG" },
	{ item = "charm_def", secondary = "HP" },
}

-- From wave 61 on there is more to a wave: these modifiers, some with a rule for
-- the battlefield, and line-ups from Data/WaveCrews. A hundred waves go once
-- around. Change something here, and `lune run tools/wave_tune` has to run again.
local DEEP_MODIFIERS: { Modifier } = {
	{ id = "GLASSY", name = "Glassy", text = "Enemies have 20% more ATK, but 20% less HP.", hp = 0.8, atk = 1.2 },
	{ id = "BULKY", name = "Bulky", text = "Enemies have 30% more HP, but 15% less ATK.", hp = 1.3, atk = 0.85 },
	{
		id = "WIDE_AWAKE",
		name = "Wide Awake",
		text = "Enemies had too much cocoa. Stun, Freeze, Sleep and Charm don't work.",
		immune = { "STUN", "FREEZE", "SLEEP", "CHARM" },
	},
	{ id = "LUCKY", name = "Lucky", text = "Enemies land 20% more critical hits.", crit = 0.2 },
	MODIFIERS[1],
	MODIFIERS[2],
	MODIFIERS[3],
	MODIFIERS[4],
	{
		id = "SPARKLY",
		name = "Sparkly",
		text = "Enemies have 10% more crits and start with a small Shield.",
		crit = 0.1,
		shield = 0.08,
	},
	{
		id = "GRUMPY",
		name = "Grumpy",
		text = "Poison and Burn just make them grumpy. They don't work.",
		immune = { "POISON", "BURN" },
	},
}
-- By ten waves; every second ten has one. Both sides play by it.
local DEEP_FIELDS: { [number]: BattleTypes.FieldDef } = {
	[2] = {
		id = "wave_paint",
		name = "Wet Paint",
		text = "Every 2nd round, one fighter on each side gets paint on them: a Mark.",
		pulses = {
			{ every = 2, on = "RANDOM_EACH", name = "Splat!", effects = { { op = "STATUS", status = "MARK" } } },
		},
	},
	[4] = {
		id = "wave_wind",
		name = "Second Wind",
		text = "Everyone may chase twice in one chain. Yes, them too.",
		chases = 2,
	},
	[6] = {
		id = "wave_echo",
		name = "Long Echo",
		text = "From the 3rd chase of a chain on, chases hit 30% harder.",
		longChain = { from = 3, bonus = 0.3 },
	},
	[8] = {
		id = "wave_ceiling",
		name = "Low Ceiling",
		text = "Mind your head! Chains stop after 2 chases here.",
		chainLimit = 2,
	},
	[10] = {
		id = "wave_snack",
		name = "Snack Break",
		text = "Every 3rd round, the most tired fighter on each side gets a snack.",
		pulses = {
			{
				every = 3,
				on = "LOWEST_EACH",
				name = "Snack!",
				effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.12 } },
			},
		},
	},
}

local LONG_ROAD = WaveCrews.FIRST - 1 -- waves up to here are what a player's first month looks like
local GEM_WAVES = 25 -- a first clear pays gems once every this many waves
local WAVE_GEMS = 50
local LEGENDARY_WAVE = 110 -- as strong as chapter 7
local PRIZE_TENS = 14 -- the prizes of the tens grow up to wave 200
-- First clears that bring a pet (Data/Pets).
local WAVE_PETS: { [number]: { string } } = {
	[20] = { "pebble_turtle" },
	[40] = { "spore_cap" },
	[70] = { "ink_octopus" },
	[80] = { "ticket_crab" },
	[90] = { "umbrella_frog" },
	[100] = { "loaf_cat" },
	[110] = { "spark_hedgehog" },
	[130] = { "candle_fox" },
	[150] = { "drum_tanuki" },
	[170] = { "comma_dragon" },
	[200] = { "sun_lion" },
}
local WAVE_TITLES: { [number]: { string } } = { [100] = { "title_wave_hundred" }, [200] = { "title_wave_two_hundred" } }

local function waveGear(n: number, quality: number): any
	local pick = WAVE_GEAR[(n // Economy.WAVE_BOSS_EVERY - 1) % #WAVE_GEAR + 1]
	local names = { "common", "refined", "masterwork", "astral" }
	return { defId = `{pick.item}_{names[math.min(quality, #names)]}`, secondary = pick.secondary }
end

-- Every tenth deep wave has a unique item, once: another way to them than their homes.
local function uniqueGear(n: number): any
	local tens = (n - LONG_ROAD) // Economy.WAVE_CHECKPOINT_EVERY - 1
	local item = Gear.itemOrder[tens % #Gear.itemOrder + 1]
	return { defId = Gear.itemId(item, if n < LEGENDARY_WAVE then "EPIC" else "LEGENDARY") }
end

local function deepEnemies(n: number, level: number): ({ Enemy }, number)
	local lineup = WaveCrews.of(n)
	local enemies: { Enemy } = {}
	for i, entry in lineup.entries do
		enemies[i] = {
			unitId = entry.unitId,
			level = level,
			hp = DEEP_HP * lineup.trim * entry.scale * (if entry.boss then DEEP_BOSS_HP else 1),
			atk = DEEP_ATK * lineup.trim,
			boss = entry.boss,
		}
	end
	return enemies, lineup.world
end

local Stages = {}

function Stages.wave(n: number): StageDef
	local boss = n % Economy.WAVE_BOSS_EVERY == 0
	local checkpoint = n % Economy.WAVE_CHECKPOINT_EVERY == 0
	local block = (n - 1) // Economy.WAVE_CHECKPOINT_EVERY
	local deep = n > LONG_ROAD
	local tens = block - LONG_ROAD // Economy.WAVE_CHECKPOINT_EVERY -- of the deep waves, from 0
	local modifier = if deep
		then DEEP_MODIFIERS[tens % #DEEP_MODIFIERS + 1]
		elseif block > 0 then MODIFIERS[(block - 1) % #MODIFIERS + 1]
		else nil
	-- Past LONG_ROAD the levels climb slower: a team's own levels, awakenings and
	-- gear don't grow as fast anymore, and the power asked keeps its pace.
	local level = 13 + math.min(n, LONG_ROAD) * 3 // 4 + math.max(0, n - LONG_ROAD) * 3 // 5

	local enemies: { Enemy }, world: number? = {}, nil
	if deep then
		enemies, world = deepEnemies(n, level)
	else
		local lineup = if boss
			then WAVE_BOSSES[(n // Economy.WAVE_BOSS_EVERY - 1) % #WAVE_BOSSES + 1]
			else WAVE_TEAMS[(n - 1) % #WAVE_TEAMS + 1]
		for i, unitId in lineup.units do
			local isBoss = boss and i == 2
			local rival = Units.byId[unitId] ~= nil
			table.insert(enemies, {
				unitId = unitId,
				level = level,
				hp = WAVE_HP * lineup.strength * (if isBoss then WAVE_BOSS_HP else 1) * (if rival then RIVAL.hp else 1),
				atk = WAVE_ATK * lineup.strength * (if rival then RIVAL.atk else 1),
				boss = isBoss,
			})
		end
	end

	-- Past LONG_ROAD every ten waves pay a quarter more, up to five times as much.
	local far = math.clamp(tens, 0, 16)
	local mult = (if boss then Economy.WAVE_BOSS_MULT else 1) * (1 + far / 4)
	local reward: Reward = {
		resources = {
			GOLD = Economy.WAVE_REPEAT.GOLD * mult,
			UNIT_XP = Economy.WAVE_REPEAT.UNIT_XP * mult,
			GEAR_ORE = if boss then Economy.WAVE_BOSS_ORE else nil,
			AWAKEN_MAT = if boss then Economy.WAVE_BOSS_SHARDS else nil,
		} :: any,
	}
	local quality = if n < 25 then 1 elseif n < 50 then 2 elseif n < LEGENDARY_WAVE then 3 else 4
	if boss then
		reward.gear = { waveGear(n, quality) }
	end
	local first: { [string]: number } = {}
	if checkpoint then
		local more = math.clamp(tens + 1, 0, PRIZE_TENS)
		first.AWAKEN_MAT = 10 + 2 * more
		first.GEAR_ORE = 30 + 10 * more
	end
	if n % GEM_WAVES == 0 then
		first.FREE_GEMS = WAVE_GEMS
	end

	return {
		id = `wave-{n}`,
		kind = "WAVE",
		name = if boss then `Boss Wave {n}` else `Wave {n}`,
		text = if modifier then modifier.text else "They keep coming. Keep going!",
		-- A deep wave has the light of the same stage in its world.
		tint = if world
			then (byId[chapters[world].stages[(n - 1) % #chapters[world].stages + 1]] :: StageDef).tint
			else WAVE_TINTS[block % #WAVE_TINTS + 1],
		enemies = enemies,
		power = 1650 + 40 * n,
		reward = reward,
		firstClear = if next(first)
			then {
				resources = first,
				gear = if not checkpoint
					then nil
					elseif deep then { uniqueGear(n) }
					else { waveGear(n, if n < 50 then quality + 1 else quality) },
				pets = WAVE_PETS[n],
				cosmetics = WAVE_TITLES[n],
			}
			else nil,
		boss = boss,
		index = n,
		world = world,
		modifier = modifier,
		field = if deep then DEEP_FIELDS[tens % #DEEP_MODIFIERS + 1] else nil,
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

-- The chapter a story stage belongs to; Hard Mode stages have their own.
function Stages.chapterOf(stage: StageDef): Chapter
	return (if stage.hard then hard else chapters)[stage.chapter :: number]
end

Stages.WAVES_AFTER = "s1-10" -- Infinite Waves open once this stage is won
Stages.HARD_AFTER = "s2-04" -- the first Hard Mode; the later ones wait for their own chapter's boss
Stages.chapters = table.freeze(chapters) :: { Chapter }
Stages.hard = table.freeze(hard) :: { Chapter } -- the same chapters in Hard Mode
Stages.modifiers = table.freeze(MODIFIERS)
Stages.deepModifiers = table.freeze(DEEP_MODIFIERS)

return table.freeze(Stages)
