--!strict
-- What a pet does, in plain words. Built from its numbers (Data/Pets), so the
-- words can never disagree with the battle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pets = require(ReplicatedStorage.Shared.Data.Pets)

local PetText = {}

local STATS: { { string } } =
	{ { "hp", "HP" }, { "atk", "ATK" }, { "def", "DEF" }, { "critRate", "CRIT" }, { "healing", "HEAL" } }

local WHO: { [string]: string } = {
	ALLIES = "your whole team",
	FRONT_ALLIES = "your front row",
	FRONT_ENEMY = "the first enemy in front",
	FRONT_ENEMIES = "the enemy front row",
	ENEMIES = "every enemy",
}

local function percent(share: number): string
	local tenths = math.floor(share * 1000 + 0.5) / 10
	return if tenths == math.floor(tenths) then string.format("%d%%", tenths) else string.format("%.1f%%", tenths)
end

-- The bonus the team keeps for the whole battle: { "HP +3%", "DEF +2%" }.
function PetText.team(petId: string, level: number): { string }
	local team, out = Pets.team(petId, level), {}
	for _, stat in STATS do
		local amount = (team :: any)[stat[1]]
		if amount then
			table.insert(out, `{stat[2]} +{percent(amount)}`)
		end
	end
	return out
end

local STATUS: { [string]: (who: string, amount: string) -> string } = {
	ATTACK_UP = function(who, amount)
		return `Gives {who} {amount} more Attack`
	end,
	DEFENSE_UP = function(who, amount)
		return `Gives {who} {amount} more Defense`
	end,
	ATTACK_DOWN = function(who, amount)
		return `Takes {amount} Attack from {who}`
	end,
	DEFENSE_DOWN = function(who, amount)
		return `Takes {amount} Defense from {who}`
	end,
	REGEN = function(who, amount)
		return `Heals {who} by {amount} of their HP every turn`
	end,
	POISON = function(who)
		return `Poisons {who}`
	end,
	BURN = function(who)
		return `Burns {who}`
	end,
	COUNTERATTACK = function(who)
		return `Lets {who} hit back`
	end,
	MARK = function(who, amount)
		return `Marks {who}: the next chase hits {amount} harder`
	end,
}
-- These have no turns to count.
local LOST_TURN: { [string]: string } = { FREEZE = "freeze", SLEEP = "put to sleep" }

-- What comes on top for the same ones, kept short: there is room for two lines.
local EXTRA: { [string]: (effect: any) -> string } = {
	SHIELD = function(effect)
		return `Shield: {percent(effect.mult)} of HP.`
	end,
	ATTACK_UP = function(effect)
		return `{percent(effect.amount)} more Attack for {effect.duration} turns.`
	end,
}

local function sentence(effect: any, who: string): string
	local op, status = effect.op, effect.status or ""
	if op == "SHIELD" then
		return `Gives {who} a shield worth {percent(effect.mult or 0)} of their HP.`
	elseif op == "DAMAGE" then
		return `Hits {who} with {percent(effect.mult or 0)} of your team's Attack.`
	elseif op == "CLEANSE" then
		return `Takes {effect.count} bad {if effect.count == 1 then "effect" else "effects"} off {who}.`
	elseif op == "ULT_CHARGE" then
		return `Ults are ready {effect.count} turn sooner.`
	elseif op == "SKILL_CHARGE" then
		return "So are Skills."
	elseif LOST_TURN[status] then
		return `{percent(effect.chance or 1)} chance to {LOST_TURN[status]} {who}.`
	end
	local turns = effect.duration or 1
	local text = STATUS[status](who, percent(effect.amount or 0))
	return `{text} for {turns} {if turns == 1 then "turn" else "turns"}.`
end

-- When it does its thing: as the battle starts, or a round of it.
function PetText.moment(petId: string): string
	local round = Pets.byId[petId].start.round
	return if round then `AS ROUND {round} STARTS` else "AS THE BATTLE STARTS"
end

-- What it does then, in a sentence or three.
function PetText.start(petId: string, level: number): string
	local start = Pets.byId[petId].start
	local who = WHO[start.on]
	local parts = {}
	for i, effect in Pets.effects(petId, level) do
		local extra = if i > 1 then EXTRA[(effect.status or effect.op) :: string] else nil
		table.insert(parts, if extra then extra(effect) else sentence(effect, who))
	end
	return table.concat(parts, " ")
end

return PetText
