--!strict
-- The Margins on the server: a BattleService mode without anything of its own, like
-- HeroStoryService. The run lives in the profile; the rules are in Meta/Domains/Margins.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Meta.Types)

local BattleService = require("./BattleService")
local SessionService = require("./SessionService")

type Result = Types.Result

local MarginService = {}

function MarginService.start()
	BattleService.addMode("margin", {
		begin = function(player: Player, stageId: string, battleId: string, seed: number): Result
			local args = { stageId = stageId, battleId = battleId, seed = seed }
			local result = SessionService.run(player, "Margins.begin", args)
			if not result.ok and result.err == "MARGIN_SPENT" then
				SessionService.run(player, "Margins.forfeit", {})
			end
			return result
		end,
		settle = function(player: Player, ticket: any, outcome: any): Result
			return SessionService.run(player, "Margins.settle", {
				battleId = ticket.battleId,
				won = outcome.won,
				chases = outcome.chases,
				rounds = outcome.rounds,
				hp = outcome.hp,
			})
		end,
		leave = function(player: Player, ticket: any)
			SessionService.run(player, "Margins.leave", { battleId = ticket.battleId })
		end,
	})
end

return MarginService
