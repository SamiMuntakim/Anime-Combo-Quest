--!strict
-- First session: prologue rewards, the starter team, guided steps, skipping,
-- and which features are open. The guide only points: steps about real progress
-- are worked out from the profile, so rejoining or playing ahead just works.

local Counters = require("../Counters")
local Economy = require("../../Data/Economy")
local Ledger = require("../Ledger")
local ProfileModule = require("../Profile")
local StageData = require("../../Data/Stages")
local Trials = require("../../Data/Trials")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx

export type StepView = {
	step: string, -- "DONE" when there is nothing left to show
	text: string,
	target: string, -- UI anchor to point at: "Home.<screen>", or "" for none
	look: boolean, -- finished by opening the target; then call Ftue.advance
}

type Step = {
	id: string,
	text: string,
	target: string,
	stage: string?, -- done once this story stage is won
	done: ((p: Profile) -> boolean)?,
}

local Ftue = {}

local function won(p: Profile, stageId: string): boolean
	return (p.story.stars[stageId] or 0) > 0
end

local function counted(id: Counters.CounterId): (p: Profile) -> boolean
	return function(p)
		return Counters.get(p, "life", id) > 0
	end
end

-- As many pulls as the prologue's gems pay for.
local function usedGems(p: Profile): boolean
	return Counters.get(p, "life", "SUMMONS_PERFORMED") >= Economy.PROLOGUE_GEMS // Economy.PULL_COST
end

local function wearsGear(p: Profile): boolean
	for _, unit in p.roster do
		if unit.weapon or unit.charm then
			return true
		end
	end
	return false
end

local function cantAwakenYet(p: Profile): boolean
	local first = Economy.AWAKEN[1]
	return Counters.get(p, "life", "UNITS_AWAKENED") > 0
		or not (Ledger.has(p, "AWAKEN_MAT", first.shards) and Ledger.has(p, "GOLD", first.gold))
end

local STEPS: { Step } = {
	{ id = "PROLOGUE", text = "Win your first battle!", target = "" },
	{
		id = "SUMMON",
		text = "Use your gems to summon new teammates!",
		target = "Home.Summon",
		done = usedGems,
	},
	{ id = "STAGE_1", text = "Try your team in Stage 1-1.", target = "Home.Stages", stage = "s1-01" },
	{
		id = "LEVEL_UP",
		text = "Use your Training XP to level up a unit.",
		target = "Home.Units",
		done = counted("UNITS_LEVELED"),
	},
	{ id = "STAGE_2", text = "Now clear Stage 1-2.", target = "Home.Stages", stage = "s1-02" },
	{ id = "QUESTS_FIRST", text = "Quests pay Gems every day. Take a look!", target = "Home.Quests" },
	{
		id = "STAGE_3",
		text = "Stage 1-3: tap an enemy to make your team focus it.",
		target = "Home.Stages",
		stage = "s1-03",
	},
	{
		id = "STAGE_4",
		text = "Stage 1-4: turn Auto off if you want to pick every move.",
		target = "Home.Stages",
		stage = "s1-04",
	},
	{
		id = "TEAM_ORDER",
		text = "Try a new teammate in your team, or a new order for a longer chain!",
		target = "Home.Team",
	},
	{ id = "STAGE_5", text = "Stage 1-5: a mid-boss is waiting.", target = "Home.Stages", stage = "s1-05" },
	{ id = "STAGE_6", text = "Clear Stage 1-6 to get your first gear.", target = "Home.Stages", stage = "s1-06" },
	{ id = "GEAR", text = "Put your new gear on a unit.", target = "Home.Units", done = wearsGear },
	{ id = "STAGE_8", text = "Keep going to Stage 1-8.", target = "Home.Stages", stage = "s1-08" },
	{ id = "AWAKEN", text = "You have enough shards to awaken a unit.", target = "Home.Units", done = cantAwakenYet },
	{ id = "STAGE_10", text = "Beat the Chapter 1 boss in Stage 1-10.", target = "Home.Stages", stage = "s1-10" },
	{ id = "QUESTS", text = "Open your quests and collect your rewards.", target = "Home.Quests" },
	{
		id = "WORLDS",
		text = "A new world is open! Infinite Waves are too: look for the WAVES tab.",
		target = "Home.Stages",
	},
	{ id = "DONE", text = "", target = "" },
}

local indexOf: { [string]: number } = {}
for i, step in STEPS do
	indexOf[step.id] = i
end

-- Steps with nothing to check are finished by opening the screen.
local function isLook(step: Step): boolean
	return not step.stage and not step.done and step.id ~= "PROLOGUE" and step.id ~= "DONE"
end

local function currentIndex(p: Profile): number
	local at = indexOf[p.ftue.step] or #STEPS
	if at == 1 or at == #STEPS then
		return at
	end
	-- Never point back at something from before a stage the player has beaten.
	for i = #STEPS, at, -1 do
		local stage = STEPS[i].stage
		if stage and won(p, stage) then
			at = i + 1
			break
		end
	end
	while STEPS[at].done and (STEPS[at].done :: any)(p) do
		at += 1
	end
	return at
end

function Ftue.view(p: Profile, _ctx: Ctx): StepView
	local step = STEPS[currentIndex(p)]
	return { step = step.id, text = step.text, target = step.target, look = isLook(step) }
end

-- The battle that opens each feature. Spread so that something new comes every few
-- stages and never two big things at once; the table for people is in
-- docs/01-gameplay/quests-and-onboarding.md §3.2.
local UNLOCKS: { [string]: string } = {
	HUB = "", -- always open
	STAGES = "prologue",
	SUMMON = "prologue",
	TEAM = "prologue",
	UNITS = "prologue",
	SHOP = "prologue",
	CHECK_IN = "prologue",
	CODES = "prologue",
	LEADERS = "prologue",
	LEVELING = "s1-01",
	QUESTS = "s1-01",
	EVENTS = "s1-05",
	GEAR = "s1-06",
	GEAR_UPGRADE = "s1-08",
	AWAKEN = "s1-08",
	WAVES = StageData.WAVES_AFTER,
	TRIALS = Trials.sets[1].after,
	HARD_MODE = StageData.HARD_AFTER,
	HERO_STORIES = "s2-06",
	PETS = "s2-08",
	GUILDS = "s2-10",
	CODEX = "s3-01",
	SEASON = "s3-02",
	ARENA = "s3-04",
	RAIDS = "s3-08",
	MARGINS = "s4-02",
	AUCTION = "s4-04",
	CRESTS = "s5-10",
}
for _, set in Trials.sets do
	UNLOCKS[`TRIALS_{set.id}`] = set.after
end

-- The battle before each story stage.
local before: { [string]: string } = {}
do
	local last = "prologue"
	for _, chapter in StageData.chapters do
		for _, stageId in chapter.stages do
			before[stageId] = last
			last = stageId
		end
	end
end

local function reached(p: Profile, at: string): boolean
	return at == "" or p.ftue.step ~= "PROLOGUE" and (at == "prologue" or won(p, at))
end

-- What the player may meet once they get there, in story order. These are shown as
-- new until they are visited; the guide takes care of the ones before them.
local NEWS = {
	"EVENTS",
	"WAVES",
	"TRIALS",
	"HARD_MODE",
	"HERO_STORIES",
	"PETS",
	"GUILDS",
	"CODEX",
	"SEASON",
	"ARENA",
	"TRIALS_2",
	"RAIDS",
	"MARGINS",
	"AUCTION",
	"TRIALS_3",
	"TRIALS_4",
	"CRESTS",
	"TRIALS_5",
}
Ftue.NEWS = NEWS

-- The battle that opens a feature; nil if there is no such feature.
function Ftue.opensAt(featureId: string): string?
	return UNLOCKS[featureId]
end

-- False for a feature that doesn't exist. Flags are checked separately. What a player
-- has been to stays open when a later release moves it further back in the story
-- (`visit` needs it open, and Meta/Profile adds what older saves had used).
function Ftue.unlocked(p: Profile, featureId: string): boolean
	local at = UNLOCKS[featureId]
	return at ~= nil and (reached(p, at) or p.ftue.seen[featureId] == true)
end

-- Locked features stay hidden until one stage before they open.
function Ftue.teased(p: Profile, featureId: string): boolean
	local at = UNLOCKS[featureId]
	return at ~= nil and not Ftue.unlocked(p, featureId) and before[at] ~= nil and reached(p, before[at])
end

Ftue.actions = {
	-- The prologue was won: hand over the starters, once.
	finishPrologue = {
		args = {},
		internal = true,
		run = function(p: Profile, ctx: Ctx): Types.Result
			if p.ftue.step ~= "PROLOGUE" then
				return { ok = false, err = "ALREADY_DONE" }
			end
			local granted = Ledger.grant(p, ctx, {
				units = table.clone(ProfileModule.STARTERS),
				resources = { FREE_GEMS = Economy.PROLOGUE_GEMS },
			}, "prologue")
			p.teams.presets[1].slots = table.clone(ProfileModule.STARTERS)
			p.teams.active = 1
			p.teams.showcase = ProfileModule.STARTERS[1]
			p.ftue.step = "SUMMON"
			return { ok = true, data = { granted = granted } }
		end,
	},
	advance = {
		args = { step = "string" },
		run = function(p: Profile, ctx: Ctx, args: any): Types.Result
			local at = currentIndex(p)
			if STEPS[at].id ~= args.step then
				return { ok = false, err = "WRONG_STEP" }
			elseif not isLook(STEPS[at]) then
				return { ok = false, err = "NOT_FINISHED" }
			end
			p.ftue.step = STEPS[at + 1].id
			return { ok = true, data = Ftue.view(p, ctx) }
		end,
	},
	-- The player went to something that was new. Pays nothing.
	visit = {
		args = { feature = "string" },
		run = function(p: Profile, _ctx: Ctx, args: any): Types.Result
			if not table.find(NEWS, args.feature) then
				return { ok = false, err = "UNKNOWN_FEATURE" }
			elseif not Ftue.unlocked(p, args.feature) then
				return { ok = false, err = "STAGE_LOCKED" }
			end
			p.ftue.seen[args.feature] = true
			return { ok = true, data = {} }
		end,
	},
	-- Shows the guide again after `skip`, from what the player hasn't done yet.
	resume = {
		args = {},
		run = function(p: Profile, ctx: Ctx): Types.Result
			if not p.ftue.skipped then
				return { ok = false, err = "ALREADY_DONE" }
			end
			p.ftue.skipped = false
			p.ftue.step = "SUMMON"
			return { ok = true, data = Ftue.view(p, ctx) }
		end,
	},
	-- Hides the guide. Rewards and unlocks stay the same.
	skip = {
		args = {},
		run = function(p: Profile, ctx: Ctx): Types.Result
			if p.ftue.step == "PROLOGUE" then
				return { ok = false, err = "PROLOGUE_FIRST" }
			end
			if currentIndex(p) < #STEPS then
				p.ftue.skipped = true
			end
			p.ftue.step = "DONE"
			return { ok = true, data = Ftue.view(p, ctx) }
		end,
	},
} :: { [string]: Types.Action }

return Ftue
