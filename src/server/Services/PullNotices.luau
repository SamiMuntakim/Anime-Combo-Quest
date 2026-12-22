--!strict
-- Tells everyone in the server when someone pulls a Mythic. Lower tiers never
-- count, not even while no Mythic exists. The notice has its own kind, so a
-- client can leave these out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Units = require(ReplicatedStorage.Shared.Data.Units)

local SessionService = require("./SessionService")

local COOLDOWN = 20 -- seconds, for the whole server

local PullNotices = {}

local lastAt = -math.huge

-- `pulls` is what Summon.pull returned.
function PullNotices.announce(player: Player, pulls: { { unitId: string, rarity: string } })
	if os.clock() - lastAt < COOLDOWN then
		return
	end
	for _, pull in pulls do
		if pull.rarity == "MYTHIC" then
			lastAt = os.clock()
			SessionService.notify(nil, {
				kind = "MYTHIC_PULL",
				text = `{player.DisplayName} pulled {Units.byId[pull.unitId].name}!`,
			})
			return
		end
	end
end

return PullNotices
