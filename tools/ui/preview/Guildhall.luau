--!strict
-- The guilds of the preview's server. They use the server's own rules (Lib/GuildBook,
-- Domains/Guild) on records kept in memory, with members made of the crowd.

local Calendar = require("../../../src/shared/Meta/Calendar")
local Data = require("../../../src/shared/Data/Guilds")
local FakeServer = require("../../../tests/lib/FakeServer")
local Guild = require("../../../src/shared/Meta/Domains/Guild")
local Party = require("./Party")
local Table = require("../../../src/shared/Meta/Table")
local Types = require("../../../src/shared/Meta/Types")

type Result = Types.Result
type Record = any -- GuildBook.Record

local GuildBook: any = FakeServer.new(FakeServer.cloud()).require("Lib/GuildBook")

local Guildhall = {}
Guildhall.__index = Guildhall

local ME = Party.ME
local OWN = "guild1" -- the one the "rich" player is in

export type Guildhall = typeof(setmetatable(
	{} :: {
		server: any, -- Server.Server
		records: { [string]: Record },
		made: number,
	},
	Guildhall
))

local function who(i: number): any
	local friend = Party.friend(i)
	return { name = friend.name, unit = friend.unitId, skin = friend.skin }
end

local LIST = {
	{
		name = "Paper Cranes",
		emblem = "star",
		door = "OPEN",
		members = 13,
		total = 23400,
		points = 312,
		damage = 52000,
	},
	{
		name = "Lantern Street",
		emblem = "flame",
		door = "OPEN",
		members = 7,
		total = 6100,
		points = 190,
		damage = 21000,
	},
	{ name = "Moon Rabbits", emblem = "paw", door = "ASK", members = 16, total = 41000, points = 410, damage = 61000 },
	{ name = "The Last Panel", emblem = "book", door = "OPEN", members = 2, total = 300, points = 90, damage = 9000 },
}

function Guildhall.new(server: any): Guildhall
	local self = setmetatable({ server = server, records = {}, made = 0 }, Guildhall)
	local p, now = server.state.profile, server.state.now
	local week = tostring(Calendar.week(now))
	for i, def in LIST do
		local id = `guild{i}`
		local record = GuildBook.new(id, def.name, def.emblem, def.door :: any, 200 + i * 40, who(i * 40), now - 9e6)
		record.members[record.leader].seenAt = now - 7200 * i
		for n = 2, def.members do
			local key = tostring(200 + i * 40 + n)
			record.members[key] =
				{ who = who(i * 40 + n), officer = n == 2, since = now - 8e6, seenAt = now - n * n * 2400 }
		end
		local rows, n = {}, 0
		for key in record.members do
			n += 1
			rows[key] =
				{ points = def.points * n // def.members, damage = def.damage * n // def.members, attacks = n % 3 + 1 }
		end
		record.weeks[week] = rows
		record.total = def.total
		self.records[id] = record
	end
	if p.guild.id == OWN then
		local record = self.records[OWN]
		record.members[record.leader].officer = false
		record.leader = tostring(ME)
		record.members[record.leader] = { who = self:me(), officer = false, since = now - 9e6, seenAt = now }
		record.requests["900"] = { who = who(9), at = now - 600 }
	end
	return self
end

function Guildhall.me(self: Guildhall): any
	local p = self.server.state.profile
	return { name = "PixelHero", unit = p.teams.showcase, skin = p.roster[p.teams.showcase].skin }
end

function Guildhall.publish(self: Guildhall, world: any)
	local p, now = self.server.state.profile, math.floor(world:now())
	local record = self.records[p.guild.id]
	if record then
		GuildBook.work(record, ME, self:me(), p.guild.weeks, now)
	end
	world:sync({ guild = { guild = if record then GuildBook.view(record, ME, record.name, now) else nil } })
end

local function cards(self: Guildhall, now: number, query: string?): { any }
	local out = {}
	for i = 1, #LIST + self.made do
		local record = self.records[`guild{i}`]
		if record and (not query or query == "" or string.lower(query) == string.lower(record.name)) then
			table.insert(out, GuildBook.card(record, now))
		end
	end
	if not query then
		table.sort(out, function(a, b)
			return a.points > b.points
		end)
	end
	return out
end

function Guildhall.answer(self: Guildhall, world: any, name: string, args: any): Result
	local p, ctx, now = self.server.state.profile, self.server.ctx, math.floor(world:now())
	ctx.now = now
	local function run(action: string, with: any): Result
		return self.server:run(world, action, with, false)
	end
	local function fail(code: string): Result
		return { ok = false, err = code }
	end
	local request = string.sub(name, 7)
	local result: Result = { ok = true, data = {} }
	if request == "browse" or request == "top" then
		return { ok = true, data = { cards = cards(self, now, args.query) } }
	elseif request == "sync" then
		self:publish(world)
		return result
	elseif request == "create" then
		local title = Data.cleanName(args.name)
		if not title then
			return fail("NAME_BAD")
		end
		local id = `guild{#LIST + self.made + 1}`
		result = run("Guild.create", { guildId = id })
		if result.ok then
			self.made += 1
			self.records[id] = GuildBook.new(id, title, args.emblem, args.door, ME, self:me(), now)
		end
	elseif request == "join" then
		local code = Guild.cantJoin(p, ctx) or GuildBook.join(self.records[args.guildId], ME, self:me(), now)
		if code then
			return fail(code)
		end
		local joined = self.records[args.guildId].members[tostring(ME)] ~= nil
		result = run(if joined then "Guild.join" else "Guild.ask", {
			guildId = args.guildId,
			weeks = if joined then {} else nil,
		})
		if result.ok then
			result.data.joined = joined
		end
	elseif request == "cancel" then
		GuildBook.leave(self.records[p.guild.asked], ME)
		result = run("Guild.ask", { guildId = "" })
	elseif request == "collect" or request == "leave" then
		local record = self.records[p.guild.id]
		if not record then
			return fail("NO_GUILD")
		end
		local progress = GuildBook.progress(record)
		if request == "leave" then
			GuildBook.leave(record, ME)
			result = run("Guild.leave", { progress = progress, sent = false })
		else
			result = run("Guild.collect", { progress = progress })
		end
	else
		local record: any = self.records[p.guild.id]
		local code: string?
		if request == "answer" then
			code = GuildBook.answer(record, ME, args.userId, args.answer == "YES", now)
		elseif request == "edit" then
			code = GuildBook.edit(record, ME, args.emblem, args.door)
		else
			code = (GuildBook :: any)[request](record, ME, args.userId)
		end
		if code then
			return fail(code)
		end
	end
	self:publish(world)
	return result
end

-- The attack of the day. `damage` is made up, like every preview battle.
function Guildhall.settle(self: Guildhall, world: any, ticket: any, damage: number, outcome: any): Result
	local function total(): number
		return GuildBook.progress(self.records[self.server.state.profile.guild.id]).weeks[1].damage
	end
	local before = total()
	local result = self.server:run(world, "Guild.settle", {
		battleId = ticket.battleId,
		damage = damage,
		maxCombo = outcome.maxCombo,
		chases = outcome.chases,
	}, false)
	if result.ok then
		self:publish(world)
		result.data = Table.clone(result.data)
		result.data.stageId, result.data.before, result.data.after = ticket.stageId, before, total()
	end
	return result
end

return Guildhall
