--!strict
-- How strong an ordinary free player is, as one number: a step. Up to 30 it is
-- the level of a team, with the gear and awakenings such a player has by then;
-- from 31 to 40 levels wait at 30 while gear and the third awakening go on; from
-- 41 the story has raised the level cap, and the level is the step less ten: 80
-- is level 70, where chapter 10 begins. Grade is always 0, because nothing may
-- need duplicates (PRD D-05).
-- Tools and balance tests measure content against it.

local BattleSim = require("../../src/shared/BattleSim")
local Gear = require("../../src/shared/Data/Gear")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Stages = require("../../src/shared/Meta/Domains/Stages")

local Ladder = {}

Ladder.TOP = 90

-- The team all stages are tuned against: a tank, a healer, and chains of 9 hits. The
-- starters were this team until they became Profile.STARTERS of today.
Ladder.CREW = { "iron_monk", "gale_ronin", "venom_shade", "lotus_sage" }

-- From a step on: gear quality, its level, awakening.
local STAGES = {
	{ step = 9, quality = "common", plus = 0, awakening = 0 },
	{ step = 12, quality = "common", plus = 2, awakening = 1 },
	{ step = 16, quality = "refined", plus = 2, awakening = 1 },
	{ step = 20, quality = "refined", plus = 4, awakening = 2 },
	{ step = 26, quality = "refined", plus = 6, awakening = 2 },
	{ step = 31, quality = "refined", plus = 8, awakening = 2 },
	{ step = 33, quality = "masterwork", plus = 4, awakening = 3 },
	{ step = 36, quality = "masterwork", plus = 7, awakening = 3 },
	{ step = 40, quality = "masterwork", plus = 10, awakening = 3 },
	{ step = 55, quality = "masterwork", plus = 10, awakening = 4 },
	{ step = 60, quality = "astral", plus = 4, awakening = 4 },
	{ step = 64, quality = "astral", plus = 6, awakening = 4 },
	{ step = 70, quality = "astral", plus = 6, awakening = 5 },
	{ step = 75, quality = "astral", plus = 8, awakening = 5 },
	{ step = 80, quality = "astral", plus = 10, awakening = 5 },
}

function Ladder.options(step: number): Snapshot.UnitOptions
	local out: Snapshot.UnitOptions = { level = math.max(math.min(step, 30), step - 10), awakening = 0, gear = {} }
	for _, stage in STAGES do
		if step >= stage.step then
			local gear: any = {}
			for _, item in { { id = "weapon", second = "CRIT_RATE" }, { id = "charm_hp", second = "DEF" } } do
				local bonuses = Gear.bonuses(`{item.id}_{stage.quality}`, stage.plus, item.second :: any)
				for stat, amount in bonuses do
					gear[stat] = (gear[stat] or 0) + amount
				end
			end
			out.gear, out.awakening = gear, stage.awakening
		end
	end
	return out
end

-- The gear of a step by quality and level, for teams kept as text (Content/ArenaTeam).
function Ladder.gear(step: number): { quality: string, plus: number }?
	local out = nil
	for _, stage in STAGES do
		out = if step >= stage.step then { quality = stage.quality, plus = stage.plus } else out
	end
	return out
end

function Ladder.team(units: { string }, step: number): any
	return Snapshot.team(units, Ladder.options(step))
end

function Ladder.power(units: { string }, step: number): number
	local total = 0
	for _, unit in Ladder.team(units, step) do
		total += math.floor(Snapshot.power(unit.stats) + 0.5)
	end
	return total
end

-- The first step with at least this much power.
function Ladder.stepFor(units: { string }, power: number): number
	for step = 1, Ladder.TOP do
		if Ladder.power(units, step) >= power then
			return step
		end
	end
	return Ladder.TOP
end

-- A team of exactly this much power: the ladder has whole levels, so the step above
-- it gets a little less HP and ATK. Use it to compare teams.
function Ladder.exact(units: { string }, power: number): any
	local step = Ladder.stepFor(units, power)
	local team, share = Ladder.team(units, step), math.min(1, power / Ladder.power(units, step))
	for _, unit in team do
		for _, stat in { "hp", "atk" } do
			unit.stats[stat] *= share
		end
	end
	return team
end

-- Averages over a few battles on Auto. Everything but `rounds` and `hp` is a share
-- of all battles: won, won without losing anyone, won with the third star's goal.
export type Outcome = { win: number, flawless: number, goal: number, rounds: number, hp: number }

function Ladder.play(team: any, stage: any, battles: number): Outcome
	local enemies = Snapshot.enemies(stage)
	local shield = if stage.modifier then stage.modifier.shield else nil
	local out: Outcome = { win = 0, flawless = 0, goal = 0, rounds = 0, hp = 0 }
	for seed = 1, battles do
		local state, log =
			BattleSim.run(team, enemies, seed * 7919, { opener = "A", secondSideShield = shield, field = stage.field })
		out.rounds += state.round / battles
		if state.winner == "A" then
			local lost, left = 0, 0
			for _, id in state.sides.A do
				lost += if state.units[id].alive then 0 else 1
				left += state.units[id].hp / state.units[id].maxHp / #state.sides.A
			end
			out.win += 1 / battles
			out.flawless += if lost == 0 then 1 / battles else 0
			out.hp += left
			if stage.star then
				local result = { maxCombo = 0, chases = 0, rounds = state.round }
				for _, e in log do
					if e.type == "TEAM_FINISH" and string.sub(e.unit, 1, 1) == "A" then
						result.maxCombo = math.max(result.maxCombo, e.comboCount)
					elseif e.type == "CHASE_TRIGGERED" and string.sub(e.chaser, 1, 1) == "A" then
						result.chases += 1
						result.maxCombo = math.max(result.maxCombo, e.comboCount)
					end
				end
				out.goal += if Stages.goalMet(stage.star, result) then 1 / battles else 0
			end
		end
	end
	out.hp /= math.max(1, out.win * battles)
	return out
end

-- How strong a team has to be to win a stage half the time, as a share of the
-- stats it has now. Lower is a better team, or a better order.
function Ladder.needs(team: any, stage: any, battles: number): number
	local low, high = 0.4, 2
	for _ = 1, 8 do
		local middle = (low + high) / 2
		local scaled = table.clone(team)
		for i, unit in team do
			scaled[i] = table.clone(unit)
			scaled[i].stats = table.clone(unit.stats)
			for _, stat in { "hp", "atk", "def" } do
				scaled[i].stats[stat] *= middle
			end
		end
		if Ladder.play(scaled, stage, battles).win >= 0.5 then
			high = middle
		else
			low = middle
		end
	end
	return high
end

return table.freeze(Ladder)
