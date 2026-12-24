--!strict
-- Combo Trials: what is open, starting one, and paying once for each that is
-- solved. The puzzles are in Data/Trials, the battle and its judge in
-- Content/TrialFight. `begin` and `settle` are called by TrialService with the
-- server's own replay, never with what the client says.
--
-- The heroes are borrowed and a trial can be tried as often as one likes, so its
-- battles count for nothing else: no wins, chases or combo records.

local Counters = require("../Counters")
local Data = require("../../Data/Trials")
local Ftue = require("./Ftue")
local Ledger = require("../Ledger")
local Tasks = require("../Tasks")
local TrialFight = require("../../Content/TrialFight")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

-- What the Battle screen may want to show next to the fight.
export type Mode = {
	kind: "TRIAL",
	trial: string,
	order: string, -- see TrialFight.team
	skins: { [string]: string }, -- battle unit id -> skin; borrowed heroes wear none
}

local Trials = {}

local function fail(code: string): Result
	return { ok = false, err = code }
end

function Trials.isOpen(p: Profile, ctx: Ctx): boolean
	return ctx.flags.COMBO_TRIALS == true and Ftue.unlocked(p, "TRIALS")
end

-- Every trial of an open set can be played, in any order: nobody gets stuck on one.
function Trials.setOpen(p: Profile, setId: number): boolean
	return Ftue.unlocked(p, `TRIALS_{setId}`)
end

function Trials.isSolved(p: Profile, trialId: string): boolean
	return p.trials.solved[trialId] == true
end

-- How many are solved, of one set or of all.
function Trials.count(p: Profile, setId: number?): number
	local n = 0
	for _, id in if setId then Data.sets[setId].trials else Data.order do
		n += if p.trials.solved[id] then 1 else 0
	end
	return n
end

-- The first unsolved one that is open, looking from after `trialId` on and then
-- from the start.
function Trials.next(p: Profile, trialId: string?): string?
	local from = if trialId then table.find(Data.order, trialId) or 0 else 0
	for step = 1, #Data.order do
		local id = Data.order[(from + step - 1) % #Data.order + 1]
		if id ~= trialId and not p.trials.solved[id] and Trials.setOpen(p, Data.byId[id].set) then
			return id
		end
	end
	return nil
end

-- "trial-t1-01-21": trial t1-01 with its second unit standing first. The order is
-- a part of the stage id, so a battle needs no other request than any other mode.
function Trials.stageId(trialId: string, order: string): string
	return `trial-{trialId}-{order}`
end

local function parse(stageId: string): (Data.Trial?, string)
	local id, order = string.match(stageId, "^trial%-(t%d+%-%d+)%-(%d+)$")
	return if id then Data.byId[id] else nil, order or ""
end

local function begin(p: Profile, ctx: Ctx, args: any): Result
	if not ctx.flags.COMBO_TRIALS then
		return fail("FEATURE_OFF")
	end
	local trial, order = parse(args.stageId)
	if not trial then
		return fail("BAD_ARGS")
	elseif not Trials.setOpen(p, trial.set) then
		return fail("TRIAL_LOCKED")
	end
	local ticket = TrialFight.ticket(trial, order)
	if not ticket then
		return fail("BAD_ARGS")
	end
	ticket.battleId = args.battleId
	ticket.stageId = args.stageId
	ticket.mode = { kind = "TRIAL", trial = trial.id, order = order, skins = {} } :: Mode
	table.insert(ctx.log, { name = "trial_start", fields = { trial = trial.id } })
	return { ok = true, data = ticket }
end

-- A battle that was started is paid even if the mode was switched off since.
local function settle(p: Profile, ctx: Ctx, args: any): Result
	local trial, order = parse(args.stageId)
	if not trial then
		return fail("BAD_ARGS")
	end
	local verdict: any = TrialFight.verdict(trial, order, args.inputs)
	if not verdict.ok then
		return verdict
	end
	local solved: boolean = verdict.solved
	local first = solved and not p.trials.solved[trial.id]
	local granted = nil
	local setDone = false
	if solved then
		Counters.add(p, "TRIAL_WINS")
	end
	if first then
		p.trials.solved[trial.id] = true
		Counters.add(p, "TRIALS_SOLVED")
		local set = Data.sets[trial.set]
		local rewards = { set.each }
		if Trials.count(p, set.id) == #set.trials then
			setDone = true
			table.insert(rewards, set.all)
		end
		granted = Ledger.grant(p, ctx, Tasks.merge(rewards), "trials")
	end
	table.insert(ctx.log, {
		name = "trial_result",
		fields = { trial = trial.id, solved = solved, first = first },
	})
	return {
		ok = true,
		data = {
			stageId = args.stageId,
			trial = trial.id,
			solved = solved,
			first = first,
			setDone = setDone,
			granted = granted,
		},
	}
end

local actions: { [string]: Types.Action } = {
	begin = {
		args = { stageId = "string", battleId = "string" },
		internal = true,
		run = begin,
	},
	settle = {
		args = { stageId = "string", inputs = "data" },
		internal = true,
		run = settle,
	},
}

Trials.actions = actions

return Trials
