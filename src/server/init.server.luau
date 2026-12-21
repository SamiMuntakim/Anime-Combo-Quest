--!strict
-- Server entry point. Services will be booted from here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)

-- Smoke check: the same engine and content the Lune tests use runs inside Roblox.
local teamA = Snapshot.team({ "gale_ronin", "flame_fist", "iron_monk", "venom_shade" })
local teamB = Snapshot.team({ "lotus_sage", "iron_monk", "venom_shade", "flame_fist" })
local state, log = BattleSim.run(teamA, teamB, 42)
local bestCombo = 0
for _, event in log do
	if event.type == "CHAIN_END" then
		bestCombo = math.max(bestCombo, event.comboCount)
	end
end
print(
	`[Server] BattleSim v{BattleSim.RULES_VERSION} smoke battle: winner {state.winner}, {state.round} rounds, best combo {bestCombo} hits, {#log} events`
)
