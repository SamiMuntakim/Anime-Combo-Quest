--!strict
-- First session: prologue rewards, the starter team, guided steps, skipping,
-- and which features are open. The guide only points: steps about real progress
-- are worked out from the profile, so rejoining or playing ahead just works.

local Counters = require("../Counters")
local Economy = require("../../Data/Economy")
local Ledger = require("../Ledger")
local ProfileModule = require("../Profile")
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
	stage: number?, -- done once this Chapter 1 stage is cleared
	done: ((p: Profile) -> boolean)?,
}

local PROLOGUE_GEMS = 300

local Ftue = {}

-- Chapter 1 stage n.
local function cleared(p: Profile, n: number): boolean
	return (p.story.stars[string.format("s1-%02d", n)] or 0) > 0
end

local function counted(id: Counters.CounterId): (p: Profile) -> boolean
	return function(p)
		return Counters.get(p, "life", id) > 0
	end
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
		text = "You have 300 gems. Summon a new teammate!",
		target = "Home.Summon",
		done = counted("SUMMONS_PERFORMED"),
	},
	{ id = "STAGE_1", text = "Try your team in Stage 1-1.", target = "Home.Stages", stage = 1 },
	{
		id = "LEVEL_UP",
		text = "Use your Training XP to level up a unit.",
		target = "Home.Units",
		done = counted("UNITS_LEVELED"),
	},
	{ id = "STAGE_2", text = "Now clear Stage 1-2.", target = "Home.Stages", stage = 2 },
	{
		id = "STAGE_3",
		text = "Stage 1-3: tap an enemy to make your team focus it.",
		target = "Home.Stages",
		stage = 3,
	},
	{
		id = "STAGE_4",
		text = "Stage 1-4: turn Auto off if you want to pick every move.",
		target = "Home.Stages",
		stage = 4,
	},
	{
		id = "TEAM_ORDER",
		text = "Open your team. A new order can make a longer chain!",
		target = "Home.Team",
	},
	{ id = "STAGE_5", text = "Stage 1-5: a mid-boss is waiting.", target = "Home.Stages", stage = 5 },
	{ id = "STAGE_6", text = "Clear Stage 1-6 to get your first gear.", target = "Home.Stages", stage = 6 },
	{ id = "GEAR", text = "Put your new gear on a unit.", target = "Home.Units", done = wearsGear },
	{ id = "STAGE_8", text = "Keep going to Stage 1-8.", target = "Home.Stages", stage = 8 },
	{ id = "AWAKEN", text = "You have enough shards to awaken a unit.", target = "Home.Units", done = cantAwakenYet },
	{ id = "STAGE_10", text = "Beat the Chapter 1 boss in Stage 1-10.", target = "Home.Stages", stage = 10 },
	{ id = "QUESTS", text = "Open your quests and collect your rewards.", target = "Home.Quests" },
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
		if stage and cleared(p, stage) then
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

-- Where each feature opens: after a Chapter 1 stage, or after a wave.
-- `stage = 0` is right after the prologue.
local UNLOCKS: { [string]: { stage: number, wave: number? } } = {
	STAGES = { stage = 0 },
	SUMMON = { stage = 0 },
	TEAM = { stage = 0 },
	UNITS = { stage = 0 },
	SHOP = { stage = 0 },
	CHECK_IN = { stage = 0 },
	CODES = { stage = 0 },
	LEVELING = { stage = 1 },
	QUESTS = { stage = 1 },
	EVENTS = { stage = 5 },
	SEASON = { stage = 5 },
	GEAR = { stage = 6 },
	GEAR_UPGRADE = { stage = 8 },
	AWAKEN = { stage = 8 },
	WAVES = { stage = 10 },
	REFORGE = { stage = 10, wave = 10 },
}

local function reached(p: Profile, stage: number): boolean
	return p.ftue.step ~= "PROLOGUE" and (stage <= 0 or cleared(p, stage))
end

-- False for a feature that doesn't exist. Flags are checked separately.
function Ftue.unlocked(p: Profile, featureId: string): boolean
	local at = UNLOCKS[featureId]
	return at ~= nil and reached(p, at.stage) and p.waves.best >= (at.wave or 0)
end

-- Locked features stay hidden until one stage before they open.
function Ftue.teased(p: Profile, featureId: string): boolean
	local at = UNLOCKS[featureId]
	return at ~= nil and not Ftue.unlocked(p, featureId) and reached(p, at.stage - 1)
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
				resources = { FREE_GEMS = PROLOGUE_GEMS },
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
