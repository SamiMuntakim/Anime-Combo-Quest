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
}

-- What it does as the battle starts, in one sentence.
function PetText.start(petId: string, level: number): string
	local who = WHO[Pets.byId[petId].start.on]
	local parts = {}
	for _, effect in Pets.effects(petId, level) do
		if effect.op == "SHIELD" then
			table.insert(parts, `Gives {who} a shield worth {percent(effect.mult or 0)} of their HP.`)
		elseif effect.op == "DAMAGE" then
			table.insert(parts, `Hits {who} with {percent(effect.mult or 0)} of your team's Attack.`)
		else
			local turns = effect.duration or 1
			local text = STATUS[effect.status :: string](who, percent(effect.amount or 0))
			table.insert(parts, `{text} for {turns} {if turns == 1 then "turn" else "turns"}.`)
		end
	end
	return table.concat(parts, " ")
end

return PetText
