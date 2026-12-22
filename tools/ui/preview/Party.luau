--!strict
-- The raids of the preview's server. They use the server's own rules
-- (Lib/RaidRoom, Domains/Raid) with friends who join, get ready, fight and cheer
-- by themselves. Set `quiet` to keep them still.

local Crowd = require("./Crowd")
local PlazaData = require("../../../src/shared/Data/Plaza")
local Raid = require("../../../src/shared/Meta/Domains/Raid")
local RaidRoom = require("../../../src/server/Lib/RaidRoom")
local Raids = require("../../../src/shared/Data/Raids")
local Snapshot = require("../../../src/shared/Content/Snapshot")
local Table = require("../../../src/shared/Meta/Table")
local Types = require("../../../src/shared/Meta/Types")
local Units = require("../../../src/shared/Data/Units")

type Result = Types.Result

local Party = {}
Party.__index = Party

Party.ME = 1
local TICK = 0.5

export type Party = typeof(setmetatable(
	{} :: {
		server: any, -- Server.Server
		state: RaidRoom.State,
		sent: any,
		quiet: boolean,
		started: boolean,
		beat: number,
		ids: number,
	},
	Party
))

function Party.new(server: any): Party
	return setmetatable({
		server = server,
		state = RaidRoom.new(Raids :: any),
		sent = nil :: any,
		quiet = false,
		started = false,
		beat = 0,
		ids = 0,
	}, Party)
end

-- One of the crowd, always the same for a number.
function Party.friend(i: number): RaidRoom.Who
	return {
		userId = 200 + i,
		name = Crowd.NAMES[(i - 1) % #Crowd.NAMES + 1],
		unitId = Units.roster[(i * 5 + 2) % #Units.roster + 1],
		power = 2100 + i * 173 % 1500,
	}
end

function Party.me(self: Party): RaidRoom.Who
	local p = self.server.state.profile
	return {
		userId = Party.ME,
		name = "PixelHero",
		unitId = p.teams.showcase,
		skin = p.roster[p.teams.showcase].skin,
		power = Snapshot.teamPower(p, p.teams.presets[p.teams.active].slots),
	}
end

function Party.room(self: Party): (RaidRoom.Room?, RaidRoom.Member?)
	return RaidRoom.of(self.state, Party.ME)
end

function Party.newId(self: Party): string
	self.ids += 1
	return `raid{self.ids}`
end

function Party.publish(self: Party, world: any)
	local p, ctx = self.server.state.profile, self.server.ctx
	if not Raid.isOpen(p, ctx) then
		return
	end
	local view = RaidRoom.view(self.state, Party.ME)
	if not Table.equal(view, self.sent) then
		self.sent = view
		world:sync({ raid = Table.clone(view) })
	end
end

-- A friend's battle, decided without playing it.
function Party.hit(self: Party, member: RaidRoom.Member, damage: number, combo: number, now: number)
	RaidRoom.begin(member, { battleId = "friend" }, {})
	member.left = math.max(0, member.left - 4)
	RaidRoom.finish(self.state, member.who.userId, "friend", { damage = damage, maxCombo = combo }, now)
end

-- What the others do on their own, about twice a second.
local function live(self: Party, now: number)
	self.beat += 1
	local room = self:room()
	if not room then
		return
	end
	if room.phase == "LOBBY" and self.beat % 4 == 0 then
		for _, member in room.members do
			if member.who.userId ~= Party.ME and not member.ready then
				member.ready = true
				return
			end
		end
		if #room.members < 3 then
			RaidRoom.join(self.state, room.id, Party.friend(#room.members + 3))
		end
	elseif room.phase == "FIGHT" then
		local member = room.members[self.beat % #room.members + 1]
		if member.who.userId ~= Party.ME and self.beat % 9 == 0 and member.left > 0 then
			self:hit(member, room.max // 14 + self.beat * 37 % 900, 6 + self.beat % 12, now)
		elseif member.who.userId ~= Party.ME and self.beat % 11 == 0 then
			RaidRoom.cheer(self.state, member.who.userId, PlazaData.EMOTES[self.beat % #PlazaData.EMOTES + 1])
		end
	end
end

local function pay(self: Party, world: any)
	for _, due in RaidRoom.tick(self.state, world:now()) do
		due.member.paid = true
		if due.member.who.userId == Party.ME then
			due.member.reward = self.server:run(world, "Raid.settle", {
				raidId = due.room.id,
				boss = due.room.boss,
				difficulty = due.room.difficulty,
				tier = Raid.tier(due.member.damage, due.room.fair).id,
				won = due.room.won,
				party = due.room.party,
			}, false).data
		end
	end
end

function Party.start(self: Party, world: any)
	if self.started then
		return
	end
	self.started = true
	if not self.quiet then
		local boss = Raids.boss(world:now())
		RaidRoom.create(self.state, self:newId(), boss.id, "HARD", Party.friend(1))
		RaidRoom.join(self.state, "raid1", Party.friend(2))
		RaidRoom.create(self.state, self:newId(), boss.id, "NORMAL", Party.friend(6))
	end
	self:publish(world)
	world.environment.task.spawn(function()
		while true do
			world.environment.task.wait(TICK)
			if not self.quiet then
				live(self, world:now())
			end
			pay(self, world)
			self:publish(world)
		end
	end)
end

local function answer(code: string?): Result
	return if code then { ok = false, err = code } else { ok = true, data = {} }
end

local REQUESTS: { [string]: (self: Party, world: any, args: any) -> string? } = {
	["Raid.create"] = function(self, world, args)
		return RaidRoom.create(self.state, self:newId(), Raids.boss(world:now()).id, args.difficulty, self:me())
	end,
	["Raid.join"] = function(self, _, args)
		return RaidRoom.join(self.state, args.raidId, self:me())
	end,
	["Raid.leave"] = function(self)
		RaidRoom.leave(self.state, Party.ME)
		return nil
	end,
	["Raid.ready"] = function(self)
		return RaidRoom.ready(self.state, Party.ME)
	end,
	["Raid.kick"] = function(self, _, args)
		return RaidRoom.kick(self.state, Party.ME, args.userId)
	end,
	["Raid.start"] = function(self, world)
		return (
			RaidRoom.start(self.state, Party.ME, function(userId)
				return if userId == Party.ME then Raid.unitsLeft(self.server.state.profile, {}) else 8
			end, world:now())
		)
	end,
	["Raid.done"] = function(self, world)
		return RaidRoom.done(self.state, Party.ME, world:now())
	end,
	["Raid.cheer"] = function(self, _, args)
		return RaidRoom.cheer(self.state, Party.ME, args.emote)
	end,
}

function Party.answer(self: Party, world: any, name: string, args: any): Result
	local code = REQUESTS[name](self, world, args)
	self:publish(world)
	return answer(code)
end

-- The rest is what RaidService does as a mode of BattleService.
function Party.begin(self: Party, world: any, stageId: string, battleId: string, seed: number): Result
	local room, member = self:room()
	if not room or not member then
		return answer("RAID_GONE")
	elseif member.battle then
		return { ok = true, data = member.battle.ticket }
	elseif not RaidRoom.canBegin(room, world:now()) then
		return answer("RAID_OVER")
	end
	local result = self.server:run(world, "Raid.begin", {
		stageId = stageId,
		battleId = battleId,
		seed = seed,
		raidId = room.id,
		boss = room.boss,
		difficulty = room.difficulty,
		hp = room.hp,
		max = room.max,
		spent = member.spent,
	}, false)
	if result.ok then
		local units = {}
		for i, unit in result.data.teamA do
			units[i] = unit.defId
		end
		RaidRoom.begin(member, result.data, units)
		self:publish(world)
	end
	return result
end

function Party.settle(self: Party, world: any, ticket: any, outcome: any): Result
	local damage, room = RaidRoom.finish(self.state, Party.ME, ticket.battleId, outcome, world:now())
	self:publish(world)
	return {
		ok = true,
		data = {
			stageId = ticket.stageId,
			damage = damage or 0,
			counted = damage ~= nil,
			hp = if room then room.hp else 0,
			max = ticket.mode.max,
		},
	}
end

function Party.abandon(self: Party, world: any, battleId: string)
	RaidRoom.abandon(self.state, Party.ME, battleId, world:now())
	self:publish(world)
end

return Party
