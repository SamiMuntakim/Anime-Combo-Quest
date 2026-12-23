--!strict
-- Combo Trials on the server: a BattleService mode without anything of its own.
-- The rules, the judge and the rewards are in Meta/Domains/Trials.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Meta.Types)

local BattleService = require("./BattleService")
local SessionService = require("./SessionService")

type Result = Types.Result

local TrialService = {}

function TrialService.start()
	BattleService.addMode("trial", {
		-- The seed is not used: a trial is the same every time.
		begin = function(player: Player, stageId: string, battleId: string, _seed: number): Result
			return SessionService.run(player, "Trials.begin", { stageId = stageId, battleId = battleId })
		end,
		settle = function(player: Player, ticket: any, _outcome: any, inputs: { any }): Result
			return SessionService.run(player, "Trials.settle", { stageId = ticket.stageId, inputs = inputs })
		end,
	})
end

return TrialService
