--!strict
-- Server entry point. Services will be booted from here (M3).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)

print(`[Server] Anime Combo Quest booted (rules v{BattleSim.RULES_VERSION})`)
