--!strict
-- Hero Stories on the server: a BattleService mode without anything of its own, like
-- TrialService. The rules and the rewards are in Meta/Domains/HeroStories.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Meta.Types)

local BattleService = require("./BattleService")
local SessionService = require("./SessionService")

type Result = Types.Result

local HeroStoryService = {}

function HeroStoryService.start()
	BattleService.addMode("hero", {
		begin = function(player: Player, stageId: string, battleId: string, seed: number): Result
			local args = { stageId = stageId, battleId = battleId, seed = seed }
			return SessionService.run(player, "HeroStories.begin", args)
		end,
		settle = function(player: Player, ticket: any, outcome: any): Result
			return SessionService.run(player, "HeroStories.settle", { stageId = ticket.stageId, won = outcome.won })
		end,
	})
end

return HeroStoryService
