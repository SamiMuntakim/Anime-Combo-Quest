--!strict
-- Server entry point. Order matters: requests are answered from the first
-- moment (NOT_READY until a save loads), and sessions start last, once
-- everything that listens to them has registered.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)

local AnalyticsService = require(script.Services.AnalyticsService)
local BattleService = require(script.Services.BattleService)
local CommerceService = require(script.Services.CommerceService)
local LiveConfig = require(script.Services.LiveConfig)
local PolicyGate = require(script.Services.PolicyGate)
local RequestService = require(script.Services.RequestService)
local SessionService = require(script.Services.SessionService)

-- ProfileStore saves and releases every profile on close by itself.
game:BindToClose(AnalyticsService.flush)

RequestService.start()
BattleService.start()
-- On its own thread: a shop problem must not keep anyone from playing.
task.spawn(CommerceService.start)
PolicyGate.start()
LiveConfig.start()
SessionService.start()

print(`[Server] Anime Combo Quest booted (rules v{BattleSim.RULES_VERSION})`)
