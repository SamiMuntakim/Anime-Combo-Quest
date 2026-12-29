--!strict
-- A Combo Trial (Data/Trials) as a battle: the two teams, and the judge that
-- reads the event log and says whether the goal is met. The server judges its own
-- replay with it, the client uses it to show progress, and tools/trial_check to
-- look for solutions, so all three always agree.
--
-- There is no luck in a trial. Nobody lands a critical hit unless a move promises
-- one, and an effect with a chance never happens unless something makes it sure
-- (a Stun that always lands on Burning enemies). The same moves always give the
-- same battle.

local BattleSim = require("../BattleSim")
local Replay = require("../Meta/Replay")
local Snapshot = require("./Snapshot")
local Trials = require("../Data/Trials")

type Trial = Trials.Trial
type Goal = Trials.Goal
type Event = BattleSim.Event
type State = BattleSim.BattleState

-- "OPEN" while it can still go either way. The other two are final.
export type Status = "OPEN" | "MET" | "MISSED"

-- One action of the player's team and every chase it set off.
export type Chain = {
	hits: number,
	links: number,
	members: { [string]: boolean }, -- battle unit ids
	states: { [string]: boolean }, -- combo states the target went through
	broken: { [string]: boolean }, -- enemies whose Shield it broke
	defeats: number,
	shattered: boolean, -- it broke a Shield and defeated the one behind it
}

export type Judge = {
	status: Status,
	trial: Trial,
	round: number,
	chain: Chain?, -- the one going on
	best: Chain, -- the one that came closest
	defeated: { string }, -- enemies, in the order they fell
	lastHit: string?, -- the last unit to hit an enemy
	marked: number, -- enemies that have the wanted status now
}

local TrialFight = {}

local LEVEL = 10 -- everyone's, on both sides
local SEED = 1 -- nothing in a trial rolls dice

---------------------------------------------------------------------------
-- The battle
---------------------------------------------------------------------------

-- Takes the luck out of a unit. See the top of this file.
local function steady(unit: BattleSim.UnitSnapshot): BattleSim.UnitSnapshot
	local done: { [any]: any } = {}
	local function move(def: BattleSim.MoveDef): BattleSim.MoveDef
		if not done[def] then
			local copy = table.clone(def)
			copy.effects = {}
			for _, effect in def.effects do
				if (effect.chance or 1) >= 1 then
					table.insert(copy.effects, effect)
				elseif effect.sureVs then
					local sure = table.clone(effect)
					sure.chance = 0
					table.insert(copy.effects, sure)
				end
			end
			done[def] = copy
		end
		return done[def]
	end
	local function kit(moves: any): any
		local copy = {}
		for slot, def in moves do
			copy[slot] = move(def)
		end
		return copy
	end
	unit.kit = kit(unit.kit)
	if unit.form then
		local form = table.clone(unit.form)
		form.kit = kit(form.kit)
		unit.form = form
	end
	unit.stats = table.clone(unit.stats)
	unit.stats.critRate = -1 -- below every bonus there is
	unit.stats.spd = nil -- everybody is as fast, so the order of the turns is plain to see
	return unit
end

-- The team in the order the player picked. `order` has one digit for each place:
-- "2143" puts the second unit of the trial first. Nil if it isn't an order.
function TrialFight.team(trial: Trial, order: string): { string }?
	if #order ~= #trial.team or (trial.pick == "MOVES" and order ~= TrialFight.order(trial)) then
		return nil
	end
	local out, used = {}, {}
	for i = 1, #order do
		local from = tonumber(string.sub(order, i, i)) or 0
		if not trial.team[from] or used[from] then
			return nil
		end
		used[from] = true
		out[i] = trial.team[from]
	end
	return out
end

-- The order a trial starts with.
function TrialFight.order(trial: Trial): string
	return string.sub("1234", 1, #trial.team)
end

-- The parts of a Protocol.BattleTicket that make the battle.
function TrialFight.ticket(trial: Trial, order: string): any?
	local ids = TrialFight.team(trial, order)
	if not ids then
		return nil
	end
	local teamA, teamB = {}, {}
	for i, unitId in ids do
		local unit = steady(Snapshot.unit(unitId, { level = LEVEL }))
		local hurt = if trial.hurt then trial.hurt[unitId] else nil
		if hurt then
			unit.startHp = math.floor(unit.stats.hp * hurt)
		end
		if trial.ults then
			local ult = table.clone(unit.kit.ULT)
			ult.initialCooldown = 0
			unit.kit.ULT = ult
		end
		teamA[i] = unit
	end
	for i, enemy in trial.enemies do
		local unit = steady(Snapshot.unit(enemy.id, { level = LEVEL }))
		unit.stats.hp = math.floor(unit.stats.hp * (enemy.hp or 1))
		unit.stats.atk = math.floor(unit.stats.atk * (enemy.atk or 1))
		teamB[i] = unit
	end
	return {
		teamA = teamA,
		teamB = teamB,
		seed = SEED,
		options = {
			opener = "A",
			manual = { A = true },
			maxRounds = trial.rounds,
			secondSideShield = trial.shield,
		},
	}
end

---------------------------------------------------------------------------
-- The judge
---------------------------------------------------------------------------

local function newChain(): Chain
	return { hits = 0, links = 0, members = {}, states = {}, broken = {}, defeats = 0, shattered = false }
end

function TrialFight.judge(trial: Trial): Judge
	return {
		status = "OPEN" :: Status,
		trial = trial,
		round = 1,
		chain = nil,
		best = newChain(),
		defeated = {},
		lastHit = nil,
		marked = 0,
	}
end

-- For trying things out: watching the copy leaves the original alone.
function TrialFight.copy(judge: Judge): Judge
	local out = table.clone(judge)
	out.defeated = table.clone(judge.defeated)
	local chain = judge.chain
	if chain then
		local twin = table.clone(chain)
		twin.members, twin.states, twin.broken =
			table.clone(chain.members), table.clone(chain.states), table.clone(chain.broken)
		out.chain = twin
	end
	return out
end

local function count(set: { [string]: boolean }): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end

-- How much of the goal's wish for one chain a chain fulfils: value and what is asked.
-- Nil when the goal doesn't ask for a chain.
function TrialFight.reach(goal: Goal, chain: Chain): (number?, number)
	if goal.combo then
		return chain.hits, goal.combo
	elseif goal.links then
		return chain.links, goal.links
	elseif goal.members then
		return count(chain.members), goal.members
	elseif goal.states then
		return count(chain.states), goal.states
	elseif goal.defeats then
		return chain.defeats, goal.defeats
	elseif goal.shatter then
		return if chain.shattered then 1 else 0, 1
	end
	return nil, 0
end

local function isOurs(unitId: string): boolean
	return string.sub(unitId, 1, 1) == "A"
end

local function read(judge: Judge, e: Event)
	local goal = judge.trial.goal
	local chain = judge.chain
	if e.type == "ROUND_START" then
		judge.round = e.round
	elseif e.type == "ACTION_CAST" then
		chain = nil
		if isOurs(e.caster) then
			chain = newChain();
			(chain :: Chain).members[e.caster] = true
			if goal.without == e.slot then
				judge.status = "MISSED"
			end
		end
		judge.chain = chain
	elseif e.type == "CHASE_TRIGGERED" and chain and isOurs(e.chaser) then
		chain.hits = e.comboCount
		chain.links += 1
		chain.members[e.chaser] = true
		if goal.without == "CHASE" then
			judge.status = "MISSED"
		end
	elseif e.type == "TEAM_FINISH" and chain and isOurs(e.unit) then
		chain.hits = e.comboCount
	elseif e.type == "COMBO_STATE_APPLIED" and chain and not isOurs(e.target) then
		chain.states[e.state] = true
	elseif e.type == "HIT_LANDED" and not isOurs(e.target) then
		judge.lastHit = e.attacker
	elseif e.type == "STATUS_TICK" and not isOurs(e.target) then
		judge.lastHit = nil -- Burn or Poison did it, not a unit
	elseif e.type == "SHIELD_BROKEN" and chain and not isOurs(e.target) then
		chain.broken[e.target] = true
	elseif e.type == "UNIT_DEFEATED" then
		if isOurs(e.unit) then
			if goal.safe or goal.hold then
				judge.status = "MISSED"
			end
			return
		end
		table.insert(judge.defeated, e.unit)
		if chain then
			chain.defeats += 1
			chain.shattered = chain.shattered or chain.broken[e.unit] == true
		end
		if goal.first and judge.defeated[1] ~= `B{goal.first}` then
			judge.status = "MISSED"
		end
	end
end

local function meets(judge: Judge, state: State): boolean
	local goal = judge.trial.goal
	if goal.finisher then
		local by = judge.lastHit
		if not by or state.units[by].defId ~= goal.finisher then
			return false
		end
	end
	local value, wanted = TrialFight.reach(goal, judge.best)
	if (value and value < wanted) or (goal.first and #judge.defeated == 0) then
		return false
	end
	return not goal.mark or judge.marked >= goal.mark.enemies
end

-- Reads what one step of the battle did. `state` is the battle after it.
function TrialFight.watch(judge: Judge, events: { Event }, state: State): Status
	local goal = judge.trial.goal
	for _, e in events do
		if judge.status ~= "OPEN" then
			return judge.status
		end
		read(judge, e)
		local chain = judge.chain
		if chain then
			local value = TrialFight.reach(goal, chain)
			local best = TrialFight.reach(goal, judge.best)
			if value and value > (best :: number) then
				judge.best = chain
			end
		end
	end
	if judge.status ~= "OPEN" then
		return judge.status
	end
	local mark = goal.mark
	if mark then
		judge.marked = 0
		for _, id in state.sides.B do
			local status = (state.units[id].statuses :: any)[mark.status]
			judge.marked += if status and status.stacks >= (mark.stacks or 1) then 1 else 0
		end
	end
	local over = state.phase == "ENDED"
	if goal.win or goal.hold then
		if over then
			local good = if goal.win then state.winner == "A" else state.winner ~= "B"
			judge.status = if good and meets(judge, state) then "MET" else "MISSED"
		end
	elseif meets(judge, state) then
		judge.status = "MET"
	elseif over then
		judge.status = "MISSED"
	end
	return judge.status
end

---------------------------------------------------------------------------
-- A finished battle
---------------------------------------------------------------------------

export type Verdict = { ok: true, solved: boolean } | { ok: false, err: string }

-- What Auto would do now. In a trial about the order the team fights by itself.
function TrialFight.auto(state: State, awaiting: BattleSim.Awaiting): Replay.Input
	local pick = BattleSim.suggest(state, awaiting.unitId)
	for _, action in awaiting.actions do
		if action.slot == pick.slot and #action.targets == 0 then
			return { slot = pick.slot }
		end
	end
	return { slot = pick.slot, targetId = pick.targetId }
end

local function sameInput(a: any, b: any): boolean
	return type(a) == "table" and a.slot == b.slot and a.targetId == b.targetId
end

-- Plays the trial with these inputs and judges it. The inputs must be complete: up
-- to the end of the battle, also past the moment the goal was met.
function TrialFight.verdict(trial: Trial, order: string, inputs: any): Verdict
	local ticket = TrialFight.ticket(trial, order)
	if not ticket then
		return { ok = false, err = "BAD_ARGS" }
	end
	local replay = Replay.run(ticket, inputs)
	if not replay.ok then
		return replay
	end
	local judge = TrialFight.judge(trial)
	local state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, ticket.options)
	local used = 0
	local awaiting: BattleSim.Awaiting? = nil
	while state.phase ~= "ENDED" and judge.status == "OPEN" do
		local input = nil
		if awaiting then
			used += 1
			input = inputs[used]
			if trial.pick == "ORDER" and not sameInput(input, TrialFight.auto(state, awaiting)) then
				return { ok = false, err = "ILLEGAL_INPUT" }
			end
		end
		local events
		events, awaiting = BattleSim.step(state, input)
		TrialFight.watch(judge, events, state)
	end
	return { ok = true, solved = judge.status == "MET" }
end

return table.freeze(TrialFight)
