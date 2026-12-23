--!strict
-- Hero Stories: a small story of three episodes for every unit, one file each. This
-- module adds what is the same for all: levels, rewards and who stands where.
-- The rules are in Meta/Domains/HeroStories, the battle in Content/StoryFight.
--
-- A new hero: write <unit id>.luau and add its line to FILES. The story of a unit that
-- isn't in Units.roster yet stays hidden and shows up with the unit.

local BattleTypes = require("../BattleSim/Types")
local MetaTypes = require("../Meta/Types")
local Scenes = require("./Scenes")
local StoryTypes = require("@self/Types")
local Units = require("./Units")

export type Place = StoryTypes.Place
export type Enemy = { unitId: string, level: number, hp: number, atk: number, passive: BattleTypes.PassiveDef? }

export type Episode = {
	hero: string,
	index: number, -- 1 to 3
	name: string,
	text: string,
	place: Place,
	tint: { number },
	team: { string },
	hurt: { [string]: number },
	level: number, -- of both sides
	enemies: { Enemy },
	field: BattleTypes.FieldDef?,
	before: Scenes.Scene,
	after: Scenes.Scene,
	epilogue: Scenes.Scene?,
	music: Scenes.Music?,
	reward: MetaTypes.Reward, -- once
}

export type Story = {
	hero: string,
	name: string,
	bio: string,
	title: { id: string, name: string, text: string, color: { number } },
	episodes: { Episode },
}

local FILES: { [string]: StoryTypes.Draft } = {
	gale_ronin = require("@self/gale_ronin"),
	iron_monk = require("@self/iron_monk"),
	venom_shade = require("@self/venom_shade"),
	lotus_sage = require("@self/lotus_sage"),
	yellow_flash = require("@self/yellow_flash"),
	lightning_avenger = require("@self/lightning_avenger"),
	orange_fox_ninja = require("@self/orange_fox_ninja"),
	crimson_crow = require("@self/crimson_crow"),
	limitless_frost = require("@self/limitless_frost"),
	shrine_tyrant = require("@self/shrine_tyrant"),
	tidebreaker = require("@self/tidebreaker"),
	jade_empress = require("@self/jade_empress"),
	cherry_blossom_medic = require("@self/cherry_blossom_medic"),
	black_wolf = require("@self/black_wolf"),
}

local LEVELS = { 10, 15, 20 }
-- The title comes with the third.
local REWARDS: { { [string]: number } } = {
	{ GOLD = 300, UNIT_XP = 150 },
	{ GOLD = 400, GEAR_ORE = 15 },
	{ GOLD = 600, AWAKEN_MAT = 5, FREE_GEMS = 20 },
}

local function cast(hero: string, lines: Scenes.Scene): Scenes.Scene
	local out: Scenes.Scene = {}
	for i, line in lines do
		local copy = table.clone(line)
		copy.side = line.side or (if line.who == hero then "LEFT" elseif line.who == "CREASE" then nil else "RIGHT")
		out[i] = copy
	end
	return out
end

local function build(hero: string, draft: StoryTypes.Draft): Story
	local titleId = `title_story_{hero}`
	local episodes: { Episode } = {}
	for i, part in draft.episodes do
		local enemies: { Enemy } = {}
		for n, entry in part.enemies do
			local enemy: StoryTypes.EnemyDraft = if type(entry) == "string" then { id = entry } else entry
			enemies[n] = {
				unitId = enemy.id,
				level = LEVELS[i],
				hp = part.hp * (enemy.hp or 1),
				atk = part.atk * (enemy.atk or 1),
				passive = enemy.passive,
			}
		end
		episodes[i] = {
			hero = hero,
			index = i,
			name = part.name,
			text = part.text,
			place = part.place,
			tint = part.tint or { 255, 255, 255 },
			team = part.team,
			hurt = part.hurt or {},
			level = LEVELS[i],
			enemies = enemies,
			field = part.field,
			before = cast(hero, part.before),
			after = cast(hero, part.after),
			epilogue = if part.epilogue then cast(hero, part.epilogue) else nil,
			music = part.music,
			reward = {
				resources = REWARDS[i],
				cosmetics = if i == #draft.episodes then { titleId } else nil,
			},
		}
	end
	return {
		hero = hero,
		name = draft.name,
		bio = draft.bio,
		title = { id = titleId, name = draft.title.name, text = draft.title.text, color = draft.title.color },
		episodes = episodes,
	}
end

local byId: { [string]: Story } = {}
local order: { string } = {}
for _, unitId in Units.roster do
	local draft = FILES[unitId]
	if draft then
		byId[unitId] = build(unitId, draft)
		table.insert(order, unitId)
	end
end

return table.freeze({
	EPISODES = 3, -- of every story
	byId = table.freeze(byId),
	order = table.freeze(order), -- as in Units.roster
	files = table.freeze(FILES), -- also of units that aren't out yet, for the tests
})
