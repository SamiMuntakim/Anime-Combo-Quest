--!strict
-- The Codex: the book Crease keeps about everybody the player meets. A page for every
-- story enemy and raid boss, in the order of the worlds, and what reading on pays.
--
-- Nothing has to be listed here for a new enemy: it gets a page as soon as it stands in
-- a story stage. Its words go into `Pages`; tests/content/codex fails until they do.
-- What a player has found is worked out in Meta/Domains/Codex.

local Mobs = require("./Mobs")
local Pages = require("@self/Pages")
local Raids = require("./Raids")
local StageData = require("./Stages")
local Tales = require("@self/Tales")
local Types = require("../Meta/Types")

export type Entry = {
	id: string, -- mob or raid boss
	world: number, -- chapter; Codex.RAIDS for the raids
	boss: boolean,
	page: Pages.Page,
	stages: { string }, -- where it stands, story first, then Hard Mode; none for raids
	facts: number, -- battles won against it until its numbers show
	secret: number, -- and until its secret does
}

-- `world`: only pages of that world count; without one, those of all chapters.
export type Goal = {
	id: string, -- saved: never rename
	kind: "PAGES" | "SECRETS",
	world: number?,
	count: number,
	reward: Types.Reward,
	flag: string?,
}

local RAIDS = #StageData.chapters + 1

-- Wins until the numbers and the secret open. Small enemies come in every other stage,
-- a boss takes replays, and a raid boss stays for only a week.
local NEEDS = {
	NORMAL = { facts = 2, secret = 5 },
	ELITE = { facts = 2, secret = 3 },
	RAID = { facts = 1, secret = 2 },
}

local EMPTY: Pages.Page = { text = "", secret = "" } -- a page nobody has written yet

local byId: { [string]: Entry } = {}
local worlds: { { string } } = {}
for i = 1, RAIDS do
	worlds[i] = {}
end

local function add(
	id: string,
	world: number,
	boss: boolean,
	stages: { string },
	needs: { facts: number, secret: number }
)
	byId[id] = {
		id = id,
		world = world,
		boss = boss,
		page = Pages[id] or EMPTY,
		stages = stages,
		facts = needs.facts,
		secret = needs.secret,
	}
	table.insert(worlds[world], id)
end

local found: { [string]: { stages: { string }, boss: boolean, world: number } } = {}
for _, book in { StageData.chapters, StageData.hard } do
	for _, chapter in book do
		for _, stageId in chapter.stages do
			for _, enemy in (StageData.get(stageId) :: StageData.StageDef).enemies do
				local at = found[enemy.unitId]
				if not at then
					at = { stages = {}, boss = false, world = chapter.id }
					found[enemy.unitId] = at
				end
				at.boss = at.boss or enemy.boss == true
				if not table.find(at.stages, stageId) then
					table.insert(at.stages, stageId)
				end
			end
		end
	end
end
-- Playable units that stand in as rivals have a page of their own in Units.
for _, id in Mobs.order do
	local at = found[id]
	if at then
		add(id, at.world, at.boss, at.stages, if Mobs.byId[id].tier == "ELITE" then NEEDS.ELITE else NEEDS.NORMAL)
	end
end
for _, boss in Raids.ROTATION do
	add(boss.id, RAIDS, true, {}, NEEDS.RAID)
	if boss.helper then
		add(boss.helper.id, RAIDS, false, {}, NEEDS.RAID)
	end
end

-- Pages of the story, without the raids: those can be switched off.
local total = 0
for world = 1, RAIDS - 1 do
	total += #worlds[world]
end

local goals: { Goal } = {}
local goalById: { [string]: Goal } = {}
local function goal(def: Goal)
	assert(goalById[def.id] == nil, `duplicate goal {def.id}`)
	goalById[def.id] = def
	table.insert(goals, def)
end

-- Gold, once each: all of it together is what an evening of the last chapter's stages
-- pays. No gems, they are at the top of their budget.
for world = 1, RAIDS - 1 do
	local pages = #worlds[world]
	goal({
		id = `pages_{world}`,
		kind = "PAGES",
		world = world,
		count = pages,
		reward = { resources = { GOLD = 200 + 50 * world } },
	})
	goal({
		id = `secrets_{world}`,
		kind = "SECRETS",
		world = world,
		count = pages,
		reward = { resources = { GOLD = 500 + 100 * world } },
	})
end
goal({ id = "pages_all_1", kind = "PAGES", count = 40, reward = { cosmetics = { "title_page_turner" } } })
goal({ id = "pages_all_2", kind = "PAGES", count = total, reward = { cosmetics = { "frame_open_book" } } })
goal({ id = "secrets_all_1", kind = "SECRETS", count = 30, reward = { cosmetics = { "title_nosy_reader" } } })
goal({ id = "secrets_all_2", kind = "SECRETS", count = total, reward = { cosmetics = { "title_no_blank_pages" } } })
goal({
	id = "pages_raids",
	kind = "PAGES",
	world = RAIDS,
	count = #worlds[RAIDS],
	flag = "RAIDS",
	reward = { resources = { GOLD = 1000 }, cosmetics = { "title_giant_spotter" } },
})

return table.freeze({
	RAIDS = RAIDS,
	byId = table.freeze(byId),
	worlds = table.freeze(worlds), -- ids by world, the raids last
	total = total,
	goals = table.freeze(goals),
	goalById = table.freeze(goalById),
	tales = Tales,
})
