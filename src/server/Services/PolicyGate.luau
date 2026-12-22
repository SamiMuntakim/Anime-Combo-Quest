--!strict
-- What Roblox allows for each player's age and region. Until Roblox answers,
-- everything restricted stays off; the free game never waits for this.

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

local SessionService = require("./SessionService")

type Policy = SessionService.Policy

local MAX_WAIT = 60 -- seconds between tries once Roblox keeps failing

local DENIED: Policy = { ready = false, paidRandomRestricted = true, paidTrading = false, ads = false }

local PolicyGate = {}

local policies: { [Player]: Policy } = {}

local function fetch(player: Player)
	local attempt = 0
	while true do
		attempt += 1
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if player.Parent ~= Players then
			return
		elseif ok and type(info) == "table" then
			local policy: Policy = {
				ready = true,
				paidRandomRestricted = info.ArePaidRandomItemsRestricted ~= false,
				paidTrading = info.IsPaidItemTradingAllowed == true,
				ads = info.AreAdsAllowed == true,
			}
			policies[player] = policy
			SessionService.setPolicy(player, policy) -- no effect before the save loads; onReady covers that
			return
		end
		if attempt == 5 then
			warn(`[PolicyGate] still no answer for {player.UserId}, keeping restricted features off`)
		end
		task.wait(math.min(2 ^ attempt, MAX_WAIT))
	end
end

function PolicyGate.get(player: Player): Policy
	return policies[player] or DENIED
end

-- Yields until Roblox has answered for this player. False if they left first.
function PolicyGate.wait(player: Player): boolean
	while not policies[player] do
		if player.Parent ~= Players then
			return false
		end
		task.wait(0.2)
	end
	return true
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
