--!strict
-- Optional integration helpers. Bars are percentage points from 0 through 100.
local Rules = {}
export type Ally = { id: string, slot: number, bar: number, alive: boolean }
export type Grant = { id: string, amount: number }
export type Passive = { lastRound: number? }

function Rules.onCleanse(memory: Passive, round: number, caster: string, source: string?, status: string, enemyCleanse: boolean): number
	if not enemyCleanse or source ~= caster or memory.lastRound == round then
		return 0
	end
	if status ~= "CHARM" and status ~= "SILENCE" then
		return 0
	end
	memory.lastRound = round
	return 1
end

-- Future path only. Snapshot after the caster's bar resets. Apply the plan atomically.
function Rules.planTransfer(caster: string, allies: { Ally }, enemyBar: number, immune: boolean): (number, { Grant })
	local pool = if immune then 0 else math.clamp(enemyBar, 0, 50)
	local targets: { Ally } = {}
	local own: Ally? = nil
	for _, ally in allies do
		if ally.alive then
			if ally.id == caster then
				own = ally
			else
				table.insert(targets, ally)
			end
		end
	end
	if #targets == 0 and own then
		table.insert(targets, own)
	end
	table.sort(targets, function(a: Ally, b: Ally)
		if a.bar == b.bar then
			return a.slot < b.slot
		end
		return a.bar > b.bar
	end)
	local grants: { Grant } = {}
	local drained = 0
	for _, ally in targets do
		local amount = math.min(pool - drained, 100 - ally.bar)
		if amount > 0 then
			table.insert(grants, { id = ally.id, amount = amount })
			drained += amount
		end
	end
	return drained, grants
end

return table.freeze(Rules)

