--!strict
-- New things to do, one at a time: what a story stage opens, what the player
-- hasn't looked at yet (the NEW tags) and what comes next. When something opens is
-- decided in Meta/Domains/Ftue; this gives it a name, a picture and one sentence.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require("./Net")
local Router = require("./Router")
local Screens = require("../Screens")
local Store = require("./Store")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local Trials = require(ReplicatedStorage.Shared.Data.Trials)

export type Item = {
	id: string, -- feature, see Ftue.NEWS
	name: string,
	text: string, -- the only introduction there is: one short sentence
	icon: string,
	tone: string,
	flag: string?,
	screen: string,
	params: (() -> { [string]: any })?, -- what to open the screen with
}

local Unlocks = {}

local RETRY_AFTER = 1 -- seconds
local REPORT_TRIES = 4

-- The first unfinished Hard stage that is open, or the end of the last open chapter.
function Unlocks.hardStage(): string
	local at = StageData.hard[1].stages[1]
	for _, chapter in StageData.hard do
		local first = StageData.get(chapter.stages[1]) :: StageData.StageDef
		if Stages.unlocked(Store.profile, first) then
			at = Stages.nextIn(Store.profile, chapter) or chapter.stages[#chapter.stages]
			if Stages.stars(Store.profile, at) == 0 then
				break
			end
		end
	end
	return at
end

local ITEMS: { [string]: Item } = {
	EVENTS = {
		id = "EVENTS",
		name = "Events",
		text = "Special fights and prizes, only for a while!",
		icon = "EVENT",
		tone = "pink",
		flag = "EVENTS",
		screen = "Event",
	},
	WAVES = {
		id = "WAVES",
		name = "Infinite Waves",
		text = "Fight wave after wave. How far can you get?",
		icon = "WAVES",
		tone = "teal",
		screen = "Stages",
		params = function()
			local starts = Stages.waveStarts(Store.profile)
			return { stageId = `wave-{starts[#starts]}` }
		end,
	},
	TRIALS = {
		id = "TRIALS",
		name = "Combo Trials",
		text = "Puzzle fights. The heroes are lent to you!",
		icon = "TRIALS",
		tone = "green",
		flag = "COMBO_TRIALS",
		screen = "Trials",
	},
	HARD_MODE = {
		id = "HARD_MODE",
		name = "Hard Mode",
		text = "Old chapters, tougher enemies, new stars.",
		icon = "HARD",
		tone = "red",
		flag = "HARD_MODE",
		screen = "Stages",
		params = function()
			return { stageId = Unlocks.hardStage() }
		end,
	},
	HERO_STORIES = {
		id = "HERO_STORIES",
		name = "Hero Stories",
		text = "Every hero has a story. Pick one!",
		icon = "HERO_STORIES",
		tone = "violet",
		flag = "HERO_STORIES",
		screen = "HeroStories",
	},
	CODEX = {
		id = "CODEX",
		name = "Codex",
		text = "Crease's book. Everybody you meet gets a page!",
		icon = "CODEX",
		tone = "teal",
		flag = "CODEX",
		screen = "Codex",
	},
	PETS = {
		id = "PETS",
		name = "Pets",
		text = "Your wins leave tracks. Tracks hatch pets!",
		icon = "PETS",
		tone = "pink",
		flag = "PETS",
		screen = "Pets",
		params = function()
			return { tab = "den" }
		end,
	},
	GUILDS = {
		id = "GUILDS",
		name = "Guilds",
		text = "Fill a chest together and beat a boss every week!",
		icon = "GUILD",
		tone = "blue",
		flag = "GUILDS",
		screen = "Guild",
	},
	SEASON = {
		id = "SEASON",
		name = "Season",
		text = "Play as always and collect a prize every tier.",
		icon = "SEASON",
		tone = "violet",
		flag = "SEASON_PASS",
		screen = "Season",
	},
	ARENA = {
		id = "ARENA",
		name = "Arena",
		text = "Beat other players' teams and climb the ranks.",
		icon = "ARENA",
		tone = "blue",
		flag = "ARENA",
		screen = "Arena",
	},
	RAIDS = {
		id = "RAIDS",
		name = "Raids",
		text = "Three brutal bosses, up to four players together.",
		icon = "RAID",
		tone = "red",
		flag = "RAIDS",
		screen = "Raid",
	},
	MARGINS = {
		id = "MARGINS",
		name = "The Margins",
		text = "One run, ten steps, new tricks every time.",
		icon = "MARGINS",
		tone = "pink",
		flag = "MARGINS",
		screen = "Margins",
	},
	AUCTION = {
		id = "AUCTION",
		name = "Auction House",
		text = "Sell what you don't need. Buy what you do.",
		icon = "AUCTION",
		tone = "teal",
		flag = "AUCTION",
		screen = "Auction",
	},
	CRESTS = {
		id = "CRESTS",
		name = "Crests",
		text = "A crest for every hero. Raise it with Forge Ore!",
		icon = "GEAR_ORE",
		tone = "gold",
		screen = "Units",
		params = function()
			return { tab = "crest" }
		end,
	},
}
for _, set in Trials.sets do
	if set.id > 1 then
		ITEMS[`TRIALS_{set.id}`] = {
			id = `TRIALS_{set.id}`,
			name = `Trials: {set.name}`,
			text = set.text,
			icon = "TRIALS",
			tone = "green",
			flag = "COMBO_TRIALS",
			screen = "Trials",
			params = function(): { [string]: any }
				return { trial = set.trials[1] }
			end,
		}
	end
end

function Unlocks.get(id: string): Item
	return ITEMS[id]
end

-- Whether this server has it at all.
local function exists(item: Item): boolean
	return item.flag == nil or Store.flag(item.flag)
end

-- What winning this stage opens, if this server has it. An event is there or not;
-- a stage can't promise one.
function Unlocks.at(stageId: string): Item?
	for _, id in Ftue.NEWS do
		local had = Store.ready and Store.profile.ftue.seen[id] -- from before it moved here
		if id ~= "EVENTS" and Ftue.opensAt(id) == stageId and exists(ITEMS[id]) and not had then
			return ITEMS[id]
		end
	end
	return nil
end

function Unlocks.isOpen(id: string): boolean
	local item = ITEMS[id]
	return exists(item) and Ftue.unlocked(Store.profile, id) and Screens.canOpen(item.screen)
end

-- The stage that will open it; nil if it is open, or not on this server.
function Unlocks.opensAt(id: string): StageData.StageDef?
	if id == "EVENTS" or not exists(ITEMS[id]) or Ftue.unlocked(Store.profile, id) then
		return nil
	end
	return StageData.get(Ftue.opensAt(id) :: string)
end

-- The first thing that is open and was never visited. One at a time, also for
-- someone who comes back to five of them.
function Unlocks.news(): Item?
	if not Store.ready then
		return nil
	end
	for _, id in Ftue.NEWS do
		if not Store.profile.ftue.seen[id] and Unlocks.isOpen(id) then
			return ITEMS[id]
		end
	end
	return nil
end

-- The next thing to look forward to, and the stage that opens it.
function Unlocks.next(): (Item?, StageData.StageDef?)
	for _, id in Ftue.NEWS do
		local stage = Unlocks.opensAt(id)
		if stage then
			return ITEMS[id], stage
		end
	end
	return nil, nil
end

function Unlocks.open(item: Item): boolean
	return Router.open(item.screen, if item.params then item.params() else nil)
end

-- The player has seen this: no NEW tag any more. The server hears of it at once, or
-- somebody who leaves the game right away would see the tag again.
local asked: { [string]: boolean } = {}
function Unlocks.visit(id: string)
	if asked[id] or Store.profile.ftue.seen[id] or not Unlocks.isOpen(id) then
		return
	end
	asked[id] = true
	task.spawn(function()
		for try = 1, REPORT_TRIES do
			if try > 1 then
				task.wait(RETRY_AFTER)
			end
			local result = Net.request("Ftue.visit", { feature = id })
			if result.ok or not (result.err == "BUSY" or result.err == "RATE_LIMITED") then
				return
			end
		end
		asked[id] = nil
	end)
end

-- Going to a screen counts for everything on it, except on Stages, which tells
-- its tabs apart itself.
function Unlocks.start()
	Router.changed:connect(function(screen: string)
		if screen == "Stages" then
			return
		end
		for _, id in Ftue.NEWS do
			if ITEMS[id].screen == screen then
				Unlocks.visit(id)
			end
		end
	end)
end

return Unlocks
