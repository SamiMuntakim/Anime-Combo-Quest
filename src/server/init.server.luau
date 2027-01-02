--!strict
-- Server entry point. Order matters: requests are answered from the first
-- moment (NOT_READY until a save loads), and sessions start last, once
-- everything that listens to them has registered.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)

local AnalyticsService = require(script.Services.AnalyticsService)
local ArenaService = require(script.Services.ArenaService)
local AuctionService = require(script.Services.AuctionService)
local BattleService = require(script.Services.BattleService)
local CommerceService = require(script.Services.CommerceService)
local GuildService = require(script.Services.GuildService)
local HeroStoryService = require(script.Services.HeroStoryService)
local HubService = require(script.Services.HubService)
local LeaderboardService = require(script.Services.LeaderboardService)
local LiveConfig = require(script.Services.LiveConfig)
local MarginService = require(script.Services.MarginService)
local PolicyGate = require(script.Services.PolicyGate)
local RaidService = require(script.Services.RaidService)
local RequestService = require(script.Services.RequestService)
local SessionService = require(script.Services.SessionService)
local TrialService = require(script.Services.TrialService)

-- ProfileStore saves and releases every profile on close by itself.
game:BindToClose(AnalyticsService.flush)
game:BindToClose(GuildService.flush)
game:BindToClose(LeaderboardService.flush)

RequestService.start()
BattleService.start()
ArenaService.start()
RaidService.start()
GuildService.start()
TrialService.start()
HeroStoryService.start()
MarginService.start()
AuctionService.start()
-- On its own thread: a shop problem must not keep anyone from playing.
task.spawn(CommerceService.start)
PolicyGate.start()
LiveConfig.start()
LeaderboardService.start()
HubService.start()
SessionService.start()

print(`[Server] Anime Combo Quest booted (rules v{BattleSim.RULES_VERSION})`)
