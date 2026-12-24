--!strict
-- Looks up the moves a passive's phases switch to. Content names moves by id; a battle
-- needs the moves themselves, and never reads content (Content/Snapshot does this).

local Types = require("./Types")

local Phases = {}

-- The passive itself if there is nothing to look up, else a copy.
function Phases.resolve(passive: Types.PassiveDef?, moves: { [string]: Types.MoveDef }): Types.PassiveDef?
	if not passive or not passive.phases then
		return passive
	end
	local phases: { Types.PhaseDef } = {}
	for i, phase in passive.phases do
		local copy = table.clone(phase)
		if phase.moves then
			local kit: Types.Kit = {}
			for slot, id in phase.moves do
				local move = moves[id]
				assert(move, `{passive.id}: phase "{phase.name}" uses unknown move {id}`)
				kit[slot] = move
			end
			copy.kit = kit
		end
		phases[i] = copy
	end
	local out = table.clone(passive)
	out.phases = phases
	return out
end

return Phases
