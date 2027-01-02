--!strict
-- The record of one guild, which every server writes to: who is in it, what each of
-- them did this week and last, and who may change what. Pure; GuildService saves it.
--
-- A player's own numbers are in their profile and only ever grow within a week, so a
-- record takes the bigger of the two. Writing the same thing twice, late, or from two
-- servers at once never counts anything double.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local Data = require(ReplicatedStorage.Shared.Data.Guilds)
local GuildRules = require(ReplicatedStorage.Shared.Meta.Domains.Guild)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local State = require(ReplicatedStorage.Shared.Meta.State.Guild)

export type Who = { name: string, unit: string, skin: string? }
export type Member = { who: Who, officer: boolean, since: number, seenAt: number }
export type Door = "OPEN" | "ASK"
export type Record = {
	id: string,
	name: string,
	emblem: string,
	door: Door,
	leader: string, -- a key of `members`, which are user ids
	members: { [string]: Member }, -- empty: the guild is gone
	requests: { [string]: { who: Who, at: number } },
	weeks: { [string]: { [string]: State.Work } }, -- week -> user id; also of those who left
	total: number, -- points ever earned
}

local GuildBook = {}

local function count(list: { [string]: any }): number
	local n = 0
	for _ in list do
		n += 1
	end
	return n
end

local function member(now: number, who: Who): Member
	return { who = who, officer = false, since = now, seenAt = now }
end

function GuildBook.new(
	id: string,
	name: string,
	emblem: string,
	door: Door,
	userId: number,
	who: Who,
	now: number
): Record
	local key = tostring(userId)
	return {
		id = id,
		name = name,
		emblem = emblem,
		door = door,
		leader = key,
		members = { [key] = member(now, who) },
		requests = {},
		weeks = {},
		total = 0,
	}
end

function GuildBook.size(record: Record): number
	return count(record.members)
end

local function pointsOf(record: Record, key: string): number
	local points = 0
	for _, rows in record.weeks do
		points += if rows[key] then rows[key].points else 0
	end
	return points
end

-- Officers before members, then whoever did the most, then whoever was here last.
local function heir(record: Record, seenAfter: number): string?
	local best: string? = nil
	local function better(a: string, b: string): boolean
		local one, two = record.members[a], record.members[b]
		if one.officer ~= two.officer then
			return one.officer
		end
		local points = pointsOf(record, a) - pointsOf(record, b)
		if points ~= 0 then
			return points > 0
		end
		return if one.seenAt ~= two.seenAt then one.seenAt > two.seenAt else a < b
	end
	for key, other in record.members do
		if key ~= record.leader and other.seenAt > seenAfter and (not best or better(key, best)) then
			best = key
		end
	end
	return best
end

local function crown(record: Record, key: string)
	record.leader = key
	record.members[key].officer = false
end

-- Before every change: old weeks go, and a leader who is long away is replaced.
function GuildBook.roll(record: Record, now: number)
	local week = Calendar.week(now)
	for key in table.clone(record.weeks) do
		if (tonumber(key) :: number) < week - 1 then
			record.weeks[key] = nil
		end
	end
	local leader, cutoff = record.members[record.leader], now - Data.LEADER_AWAY
	if leader and leader.seenAt < cutoff then
		local key = heir(record, cutoff)
		if key then
			crown(record, key)
		end
	end
end

-- What a member did, from their profile.
function GuildBook.work(record: Record, userId: number, who: Who, weeks: { [string]: State.Work }, now: number)
	local key = tostring(userId)
	local this = record.members[key]
	if not this then
		return
	end
	this.who, this.seenAt = who, math.max(this.seenAt, now)
	for week, work in weeks do
		if (tonumber(week) :: number) < Calendar.week(now) - 1 then
			continue
		end
		local rows = record.weeks[week] or {}
		record.weeks[week] = rows
		local had = rows[key] or { points = 0, damage = 0, attacks = 0 }
		record.total += math.max(0, work.points - had.points)
		rows[key] = {
			points = math.max(had.points, work.points),
			damage = math.max(had.damage, work.damage),
			attacks = math.max(had.attacks, work.attacks),
		}
	end
end

-- What a player has done here before, for when they come back.
function GuildBook.weeksOf(record: Record, userId: number): { [string]: State.Work }
	local out = {}
	for week, rows in record.weeks do
		local work = rows[tostring(userId)]
		if work then
			out[week] = table.clone(work)
		end
	end
	return out
end

function GuildBook.progress(record: Record): GuildRules.Progress
	local weeks: { { week: number, points: number, damage: number } } = {}
	for week, rows in record.weeks do
		local points, damage = 0, 0
		for _, work in rows do
			points += work.points
			damage += work.damage
		end
		table.insert(weeks, { week = tonumber(week) :: number, points = points, damage = damage })
	end
	table.sort(weeks, function(a: { week: number }, b: { week: number }): boolean
		return a.week > b.week
	end)
	return { weeks = weeks, total = record.total }
end

---------------------------------------------------------------------------
-- Changes. Each returns an error code, or nil if it was done.
---------------------------------------------------------------------------

-- Lets them in, or puts them on the list if the leader wants to be asked.
function GuildBook.join(record: Record, userId: number, who: Who, now: number): string?
	local key, size = tostring(userId), GuildBook.size(record)
	if size == 0 then
		return "GUILD_GONE"
	elseif record.members[key] then
		return nil
	elseif size >= Data.SIZE then
		return "GUILD_FULL"
	elseif record.door == "OPEN" then
		record.members[key] = member(now, who)
		record.requests[key] = nil
		return nil
	elseif not record.requests[key] and count(record.requests) >= Data.REQUESTS then
		return "GUILD_BUSY"
	end
	record.requests[key] = { who = who, at = now }
	return nil
end

-- Goes, whether they were in it or had only asked. Nobody left: the guild is gone.
function GuildBook.leave(record: Record, userId: number): string?
	local key = tostring(userId)
	record.requests[key] = nil
	if not record.members[key] then
		return nil
	end
	if record.leader == key then
		local next = heir(record, 0)
		if next then
			crown(record, next)
		end
	end
	record.members[key] = nil
	return nil
end

local function runs(record: Record, key: string): boolean
	local this = record.members[key]
	return this ~= nil and (this.officer or record.leader == key)
end

function GuildBook.answer(record: Record, by: number, userId: number, yes: boolean, now: number): string?
	local key = tostring(userId)
	local request = record.requests[key]
	if not runs(record, tostring(by)) then
		return "NOT_ALLOWED"
	elseif not request then
		return "REQUEST_GONE"
	elseif yes and GuildBook.size(record) >= Data.SIZE then
		return "GUILD_FULL"
	end
	record.requests[key] = nil
	if yes then
		record.members[key] = member(now, request.who)
	end
	return nil
end

function GuildBook.remove(record: Record, by: number, userId: number): string?
	local boss, key = tostring(by), tostring(userId)
	local this = record.members[key]
	if not this then
		return "MEMBER_GONE"
	elseif not runs(record, boss) or key == boss or key == record.leader then
		return "NOT_ALLOWED"
	elseif this.officer and record.leader ~= boss then
		return "NOT_ALLOWED"
	end
	record.members[key] = nil
	return nil
end

-- Makes a member an officer, or an officer a member again.
function GuildBook.officer(record: Record, by: number, userId: number): string?
	local key = tostring(userId)
	local this = record.members[key]
	if not this then
		return "MEMBER_GONE"
	elseif record.leader ~= tostring(by) or key == record.leader then
		return "NOT_ALLOWED"
	end
	local officers = 0
	for _, other in record.members do
		officers += if other.officer then 1 else 0
	end
	if not this.officer and officers >= Data.OFFICERS then
		return "OFFICERS_FULL"
	end
	this.officer = not this.officer
	return nil
end

function GuildBook.lead(record: Record, by: number, userId: number): string?
	local key = tostring(userId)
	if not record.members[key] then
		return "MEMBER_GONE"
	elseif record.leader ~= tostring(by) or key == record.leader then
		return "NOT_ALLOWED"
	end
	local old = record.members[record.leader]
	old.officer = record.members[key].officer -- they trade places, so there are never too many
	crown(record, key)
	return nil
end

function GuildBook.edit(record: Record, by: number, emblem: string, door: string): string?
	local def = Data.emblems[emblem]
	if record.leader ~= tostring(by) then
		return "NOT_ALLOWED"
	elseif not def or door ~= "OPEN" and door ~= "ASK" then
		return "BAD_ARGS"
	elseif def.level > Data.level(record.total) then
		return "EMBLEM_LOCKED"
	end
	record.emblem, record.door = emblem, door :: Door
	return nil
end

---------------------------------------------------------------------------
-- What players see
---------------------------------------------------------------------------

function GuildBook.card(record: Record, now: number): Protocol.GuildCard
	local points, week = 0, Calendar.week(now)
	for _, of in GuildBook.progress(record).weeks do
		points = if of.week == week then of.points else points
	end
	return {
		id = record.id,
		name = record.name,
		emblem = record.emblem,
		door = record.door,
		members = GuildBook.size(record),
		level = Data.level(record.total),
		points = points,
	}
end

function GuildBook.view(record: Record, userId: number, name: string, now: number): Protocol.GuildView
	local rows = record.weeks[tostring(Calendar.week(now))] or {}
	local members: { Protocol.GuildMember } = {}
	for key, this in record.members do
		local work: State.Work = rows[key] or { points = 0, damage = 0, attacks = 0 }
		local row: Protocol.GuildMember = {
			userId = tonumber(key) :: number,
			name = this.who.name,
			unitId = this.who.unit,
			skin = this.who.skin,
			role = if key == record.leader then "LEADER" elseif this.officer then "OFFICER" else "MEMBER",
			points = work.points,
			damage = work.damage,
			attacks = work.attacks,
			seenAt = this.seenAt // 3600 * 3600,
		}
		table.insert(members, row)
	end
	local rank: { [string]: number } = { LEADER = 1, OFFICER = 2, MEMBER = 3 }
	table.sort(members, function(a: Protocol.GuildMember, b: Protocol.GuildMember): boolean
		if a.role ~= b.role then
			return rank[a.role] < rank[b.role]
		end
		return if a.points ~= b.points then a.points > b.points else a.userId < b.userId
	end)
	local requests: { Protocol.GuildRequest } = {}
	if runs(record, tostring(userId)) then
		for key, request in record.requests do
			table.insert(requests, {
				userId = tonumber(key) :: number,
				name = request.who.name,
				unitId = request.who.unit,
				skin = request.who.skin,
				at = request.at,
			})
		end
		table.sort(requests, function(a: Protocol.GuildRequest, b: Protocol.GuildRequest): boolean
			return if a.at ~= b.at then a.at < b.at else a.userId < b.userId
		end)
	end
	return {
		id = record.id,
		name = name,
		emblem = record.emblem,
		door = record.door,
		members = members,
		requests = requests,
		progress = GuildBook.progress(record),
	}
end

return table.freeze(GuildBook)
