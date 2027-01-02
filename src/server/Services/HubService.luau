--!strict
-- The plaza: tells everyone in the server where the others walk, what they look
-- like, what they say and how hard they hit the training dummy. Looks come from
-- the profile, never from a client. The rules are in Lib/HubState.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Flags = require(ReplicatedStorage.Shared.Meta.Flags)
local Pets = require(ReplicatedStorage.Shared.Meta.Domains.Pets)
local Plaza = require(ReplicatedStorage.Shared.Data.Plaza)
local PlazaCodec = require(ReplicatedStorage.Shared.Net.PlazaCodec)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Table = require(ReplicatedStorage.Shared.Meta.Table)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local GuildService = require("./GuildService")
local HubState = require("../Lib/HubState")
local LeaderboardService = require("./LeaderboardService")
local LiveConfig = require("./LiveConfig")
local Remotes = require("../Lib/Remotes")
local SessionService = require("./SessionService")

local TICK = 1 / 6 -- seconds between messages about moves
local LOOKS_EVERY = 6 -- ticks between checks for changed looks

local HubService = {}

local state = HubState.new(Plaza :: any)
local listening: { [Player]: boolean } = {} -- asked for the plaza at least once
local random = Random.new()

local function flags(): { [string]: boolean }
	return Flags.resolve(RunService:IsStudio(), LiveConfig.flags())
end

local function tell(message: Protocol.PlazaMessage, except: Player?)
	for player in listening do
		if player ~= except then
			Remotes.plaza:FireClient(player, message)
		end
	end
end

-- A cosmetic id the client can draw, or nil.
local function worn(id: string?): string?
	return if id and Cosmetics.byId[id] then id else nil
end

-- nil while the player has no unit to walk around as.
local function lookOf(player: Player): Protocol.PlazaLook?
	local session = SessionService.get(player)
	if not session then
		return nil
	end
	local p = session.profile
	local unitId = p.teams.showcase
	local unit = p.roster[unitId]
	if not unit or not Units.byId[unitId] then
		return nil
	end
	local stars = 0
	for _, count in p.story.stars do
		stars += count
	end
	return {
		userId = player.UserId,
		name = player.DisplayName,
		unit = unitId,
		skin = worn(unit.skin),
		title = worn(p.equipped.TITLE),
		aura = worn(p.equipped.AURA),
		trail = worn(p.equipped.TRAIL),
		pet = if flags().PETS then Pets.active(p) else nil,
		vip = session.passes.PASS_VIP == true or p.commerce.perks.PASS_VIP ~= nil,
		stars = stars,
		best = p.waves.best,
		gifts = not p.settings.refuseGifts,
		guild = GuildService.tag(player),
	}
end

local function leave(player: Player)
	local member = HubState.leave(state, player.UserId)
	if member then
		tell({ kind = "LEAVE", slot = member.slot })
	end
end

-- Compared once a second, so nothing else on the server has to tell us.
local function refresh(player: Player)
	local look = lookOf(player)
	if not look then
		leave(player)
		return
	end
	LeaderboardService.submit(player, "waves", look.best)
	LeaderboardService.submit(player, "stars", look.stars)
	local member = state.members[player.UserId]
	if not member then
		local now = os.clock()
		local new = HubState.join(state, player.UserId, look, random:NextNumber(), now)
		if new then
			tell({ kind = "JOIN", person = HubState.describe(state, new, now) })
		end
	elseif not Table.equal(member.look, look) then
		member.look = look
		tell({ kind = "LOOK", slot = member.slot, look = look })
	end
end

local function enter(player: Player)
	refresh(player)
	local now = os.clock()
	if not HubState.enter(state, player.UserId, now) then
		return
	end
	local member = state.members[player.UserId]
	listening[player] = true
	Remotes.plaza:FireClient(
		player,
		{
			kind = "ENTER",
			you = member.slot,
			people = HubState.everyone(state, now),
		} :: Protocol.PlazaMessage
	)
	tell({ kind = "AWAY", slot = member.slot }, player)
end

-- What the dummy says a hit was worth. Only for show.
local function damageOf(player: Player): number
	local session = SessionService.get(player)
	local unitId = if session then session.profile.teams.showcase else ""
	local unit = if session then session.profile.roster[unitId] else nil
	if not unit then
		return 1
	end
	local stats = Snapshot.stats(unitId, unit.level, { awakening = unit.awakening, grade = unit.grade })
	return math.max(1, math.round(stats.atk * random:NextNumber(0.9, 1.1)))
end

local ACTIONS: { [string]: (player: Player, value: any) -> () } = {
	HERE = enter,
	AWAY = function(player, why)
		if HubState.away(state, player.UserId, why, os.clock()) then
			tell({ kind = "AWAY", slot = state.members[player.UserId].slot, away = why }, player)
		end
	end,
	EMOTE = function(player, emote)
		HubState.emote(state, player.UserId, emote, os.clock())
	end,
	HIT = function(player)
		HubState.hit(state, player.UserId, damageOf(player), os.clock())
	end,
}

local function step()
	local effects = HubState.step(state)
	local now = os.clock()
	for player in listening do
		local member = state.members[player.UserId]
		if member and member.here then
			local moves = HubState.movesFor(state, player.UserId, now)
			if #moves > 0 then
				Remotes.plazaMoves:FireClient(player, PlazaCodec.pack(moves))
			end
			if #effects > 0 then
				Remotes.plaza:FireClient(player, { kind = "EFFECTS", effects = effects } :: Protocol.PlazaMessage)
			end
		end
	end
	if state.tick % LOOKS_EVERY == 0 then
		local open = flags().HUB
		for _, player in Players:GetPlayers() do
			if open then
				refresh(player)
			else
				leave(player)
			end
		end
	end
end

function HubService.start()
	Remotes.plaza.OnServerEvent:Connect(function(player, what: any, value: any)
		local act = if type(what) == "string" then ACTIONS[what] else nil
		if act and flags().HUB then
			act(player, value)
		end
	end)
	Remotes.plazaMoves.OnServerEvent:Connect(function(player, x: any, lane: any)
		HubState.go(state, player.UserId, x, lane, os.clock())
	end)
	Players.PlayerRemoving:Connect(function(player)
		listening[player] = nil
		leave(player)
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			local ok, problem = pcall(step)
			if not ok then
				warn(`[HubService] {problem}`)
			end
		end
	end)
end

return HubService
