--!strict
-- Plays a battle ticket the way the client does on Auto and returns the inputs
-- it would send.

local BattleSim = require("../../src/shared/BattleSim")

return function(ticket: any): { any }
	local state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, ticket.options)
	local inputs = {}
	local _, awaiting = BattleSim.step(state)
	while state.phase ~= "ENDED" do
		local input = if awaiting then BattleSim.suggest(state, awaiting.unitId) else nil
		if input then
			table.insert(inputs, input)
		end
		_, awaiting = BattleSim.step(state, input)
	end
	return inputs
end
