--!strict
-- Why a battle was lost, in one or two short sentences that are always true: who did the
-- most damage, and whether its element is strong against a hero it knocked out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleStats = require("../../Battle/BattleStats")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Query = require(ReplicatedStorage.Shared.BattleSim.Query)

export type Reason = { unitId: string, text: string } -- who did it

local Beaten = {}

-- Nil if no enemy did any damage.
function Beaten.why(stats: BattleStats.BattleStats, state: BattleSim.BattleState): Reason?
	local total = 0
	local worst: BattleStats.Line? = nil
	for _, line in stats:side("B") do
		total += line.damage
		if line.damage > (if worst then worst.damage else 0) then
			worst = line
		end
	end
	local foe = if worst then state.units[worst.id] else nil
	if not worst or not foe then
		return nil
	end
	local share = math.clamp(math.floor(worst.damage / total * 100 + 0.5), 1, 99)
	local text = `{foe.name} did {if worst.damage >= total then "all" else `{share}%`} of the damage to your team.`
	for _, line in stats:side("A") do
		local hero = state.units[line.id]
		if
			hero
			and not hero.alive
			and stats.lastHitBy[line.id] == foe.id
			and Query.elementRelation(foe.element, hero.element) == 1
		then
			local element = string.upper(string.sub(foe.element, 1, 1)) .. string.lower(string.sub(foe.element, 2))
			text ..= ` {element} is strong against {hero.name}!`
			break
		end
	end
	return { unitId = foe.defId, text = text }
end

return Beaten
