--!strict
-- What Roblox allows for each player's age and region. Until Roblox answers,
-- everything restricted stays off; the free game never waits for this.

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

local SessionService = require("./SessionService")

export type Policy = { ready: boolean, paidRandomRestricted: boolean, ads: boolean }

local ATTEMPTS = 5

local DENIED: Policy = { ready = false, paidRandomRestricted = true, ads = false }

local PolicyGate = {}

local policies: { [Player]: Policy } = {}

local function fetch(player: Player)
	for attempt = 1, ATTEMPTS do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if player.Parent ~= Players then
			return
		elseif ok and type(info) == "table" then
			local policy: Policy = {
				ready = true,
				paidRandomRestricted = info.ArePaidRandomItemsRestricted ~= false,
				ads = info.AreAdsAllowed == true,
			}
			policies[player] = policy
			SessionService.setPolicy(player, policy) -- no effect before the save loads; onReady covers that
			return
		end
		task.wait(2 ^ attempt)
	end
	warn(`[PolicyGate] no answer for {player.UserId}, keeping restricted features off`)
end

function PolicyGate.get(player: Player): Policy
	return policies[player] or DENIED
end

function PolicyGate.start()
	SessionService.onReady(function(player)
		SessionService.setPolicy(player, PolicyGate.get(player))
	end)
	Players.PlayerRemoving:Connect(function(player)
		policies[player] = nil
	end)
	Players.PlayerAdded:Connect(fetch)
	for _, player in Players:GetPlayers() do
		task.spawn(fetch, player)
	end
end

return PolicyGate
