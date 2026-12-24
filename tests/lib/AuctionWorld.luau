--!strict
-- A tiny world to break the auction house in: players with saves, one DataStore
-- of listings, and calls that fail, work without saying so or arrive late. All
-- of it takes turns in an order drawn from a seed, so every run can be repeated.

local AuctionData = require("../../src/shared/Data/Auction")
local FakeServer = require("./FakeServer")
local Fixtures = require("./MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Table = require("../../src/shared/Meta/Table")
local Types = require("../../src/shared/Meta/Types")

local libs = FakeServer.new(FakeServer.cloud())
local Flow = libs.require("Lib/AuctionFlow")

local World = {}
World.__index = World

-- One visit to one server. `alive` ends when another server takes the save; the
-- code of the old visit may still be running then.
export type Session = {
	userId: number,
	profile: Types.Profile,
	lastSaved: any,
	alive: boolean,
	busy: boolean,
	io: any,
}
type Job = { thread: thread, session: Session? }

export type World = {
	now: number,
	records: { [string]: any },
	saves: { [number]: any },
	sessions: { [number]: Session },
	jobs: { Job },
	late: { () -> () }, -- writes still on their way
	trouble: number, -- share of calls that go wrong
	calls: number, -- how many have been made
	cutAt: number?, -- crash the caller at this call...
	cutAfter: boolean, -- ...once it has worked, instead of before
	seen: { [string]: number }, -- audit steps, to know what a run covered
	random: () -> number,
	ids: number,
	idle: Session?, -- whose turn it is
} & any

function World.new(seed: number): World
	local state = seed * 7919 + 13
	local function random(): number
		state = (state * 1103515245 + 12345) % 2147483648
		return (state // 8) / (2147483648 // 8)
	end
	for _ = 1, 5 do
		random()
	end
	return setmetatable({
		now = Fixtures.NOW,
		records = {},
		saves = {},
		sessions = {},
		jobs = {},
		late = {},
		trouble = 0,
		calls = 0,
		cutAfter = false,
		seen = {},
		random = random,
		ids = 0,
	}, World) :: any
end

function World.ctx(self: World): Types.Ctx
	return Fixtures.ctx({
		now = self.now,
		roll = self.random,
		newId = function(): string
			self.ids += 1
			return `id{self.ids}`
		end,
	})
end

function World.pick(self: World, list: { any }): any
	return list[math.floor(self.random() * #list) + 1]
end

-- A new player who may trade, with some gear and spare copies.
function World.player(self: World, userId: number, gold: number, gear: number, copies: number)
	local ctx = self:ctx()
	local p = Fixtures.profile(ctx, { GOLD = gold })
	p.ftue.step = "DONE"
	p.story.stars[Ftue.opensAt("AUCTION") :: string] = 3
	p.counters.life.values.DAYS_PLAYED = AuctionData.MIN_DAYS
	for i = 1, gear do
		local defId = if i % 2 == 0 then "weapon_refined" else "charm_hp_common"
		Ledger.grant(p, ctx, { gear = { { defId = defId } } }, "waves")
	end
	for _ = 1, if copies > 0 then 5 + copies else 0 do
		Ledger.addUnit(p, ctx, "yellow_flash", "summon")
	end
	Meta.refresh(p, ctx)
	self.saves[userId] = p
end

---------------------------------------------------------------------------
-- Taking turns
---------------------------------------------------------------------------

function World.start(self: World, session: Session?, fn: () -> ())
	table.insert(self.jobs, { thread = coroutine.create(fn), session = session })
end

-- Runs one job up to its next call.
function World.turn(self: World, index: number)
	local job = self.jobs[index]
	local ok, message = coroutine.resume(job.thread)
	assert(ok, `{message}\n{debug.traceback(job.thread)}`)
	if coroutine.status(job.thread) == "dead" then
		local at = table.find(self.jobs, job)
		if at then
			table.remove(self.jobs, at)
		end
	end
end

function World.drain(self: World)
	while #self.jobs > 0 do
		self:turn(1)
	end
end

function World.arrive(self: World)
	for _, write in table.clone(self.late) do
		write()
	end
	table.clear(self.late)
end

---------------------------------------------------------------------------
-- What a server does
---------------------------------------------------------------------------

-- The server stops, or loses the save to another one and doesn't know yet.
function World.crash(self: World, userId: number, zombie: boolean?)
	local session = self.sessions[userId]
	if not session then
		return
	end
	session.alive = false
	self.sessions[userId] = nil
	if not zombie then
		for i = #self.jobs, 1, -1 do
			if self.jobs[i].session == session then
				table.remove(self.jobs, i)
			end
		end
	end
end

-- Before each call: the place to stop a run. Never returns when it is cut here.
function World.step(self: World, session: Session)
	coroutine.yield()
	self.calls += 1
	if self.cutAt == self.calls and not self.cutAfter then
		self:crash(session.userId)
		coroutine.yield()
	end
end

function World.done(self: World, session: Session)
	if self.cutAt == self.calls and self.cutAfter then
		self:crash(session.userId)
		coroutine.yield()
	end
	coroutine.yield()
end

function World.goesWrong(self: World): boolean
	return self.trouble > 0 and self.random() < self.trouble
end

function World.save(self: World, session: Session)
	if session.alive then
		self.saves[session.userId] = Table.clone(session.profile)
		session.lastSaved = Table.clone(session.profile)
	end
end

local function ioFor(self: World, session: Session): any
	local function apply(listingId: string, change: (any) -> any): any
		local old = Table.clone(self.records[listingId])
		local before = Table.clone(old)
		local new = change(old)
		assert(Table.equal(old, before), "a change must not touch the old record")
		if new ~= nil then
			self.records[listingId] = Table.clone(new)
		end
		return Table.clone(self.records[listingId])
	end
	return {
		userId = session.userId,
		name = `Player {session.userId}`,
		now = function()
			return self.now
		end,
		auction = function()
			return if session.alive then session.profile.auction else nil
		end,
		run = function(action: string, args: any)
			if not session.alive then
				return { ok = false, err = "NOT_READY" }
			end
			local result = Meta.run(session.profile, self:ctx(), action, args)
			assert(result.ok or (result :: any).err ~= "INTERNAL", `{action} broke`)
			return result
		end,
		saved = function(check: (any) -> boolean): boolean
			self:step(session)
			if not check(session.lastSaved.auction) then
				if self:goesWrong() then
					if self.random() < 0.5 and session.alive then
						self.saves[session.userId] = Table.clone(session.profile) -- and nobody told us
					end
				else
					self:save(session)
				end
			end
			local ok = check(session.lastSaved.auction)
			self:done(session)
			return ok
		end,
		read = function(listingId: string)
			self:step(session)
			if self:goesWrong() then
				return false, nil
			end
			local record = Table.clone(self.records[listingId])
			self:done(session)
			return true, record
		end,
		update = function(listingId: string, change: (any) -> any)
			self:step(session)
			if self:goesWrong() then
				local how = self.random()
				if how < 0.4 then
					apply(listingId, change)
				elseif how < 0.8 then
					table.insert(self.late, function()
						apply(listingId, change)
					end)
				end
				coroutine.yield()
				return false, nil
			end
			local record = apply(listingId, change)
			self:done(session)
			return true, record
		end,
		mayStart = function()
			return true
		end,
		shelve = function() end,
		unshelve = function() end,
		sold = function(record: any)
			self:step(session)
			local seller = self.sessions[record.sellerId]
			if seller and not self:goesWrong() then
				seller.io.run("Auction.mark", { listingId = record.id, state = "SOLD" })
			end
		end,
		audit = function(step: string)
			self.seen[step] = (self.seen[step] or 0) + 1
		end,
		later = function(fn: () -> ())
			self:start(session, fn)
		end,
	}
end

-- Joins, on whatever server, and finishes what was left open.
function World.join(self: World, userId: number): Session
	assert(not self.sessions[userId], "already here")
	local profile = Table.clone(self.saves[userId])
	local session: Session = {
		userId = userId,
		profile = profile,
		lastSaved = Table.clone(profile),
		alive = true,
		busy = false,
		io = nil,
	}
	session.io = ioFor(self, session)
	self.sessions[userId] = session
	self:act(userId, "sweep")
	return session
end

-- Starts one of the flow's functions for a player, one at a time for each.
-- `answer` gets the result.
function World.act(self: World, userId: number, name: string, a: any?, b: any?, answer: ((any) -> ())?): boolean
	local session = self.sessions[userId]
	if not session or session.busy then
		return false
	end
	session.busy = true
	self:start(session, function()
		local result = Flow[name](session.io, a, b)
		session.busy = false
		if answer then
			answer(result)
		end
	end)
	return true
end

-- The same, and lets everything finish. nil if it was cut short.
function World.go(self: World, userId: number, name: string, a: any?, b: any?): any
	local result: any = nil
	assert(self:act(userId, name, a, b, function(value)
		result = value
	end))
	self:drain()
	return result
end

---------------------------------------------------------------------------
-- Counting
---------------------------------------------------------------------------

-- Everything there is, from the saves: where each piece of gear is, how many of
-- each unit went in, and the Gold with what fees and taxes took. Two worlds with
-- the same players must always agree on all of it.
function World.count(self: World): { [string]: number }
	local out: { [string]: number } = { GOLD = 0 }
	local function add(key: string, n: number)
		out[key] = (out[key] or 0) + n
	end
	local function addItem(item: any)
		add(if item.kind == "GEAR" then `gear {item.uid}` else `unit {item.id}`, 1)
	end
	for _, p in self.saves do
		add("GOLD", p.wallet.GOLD + (p.counters.life.values.GOLD_SPENT or 0)) -- only fees are "spent" here
		for uid in p.gear do
			add(`gear {uid}`, 1)
		end
		for _, copy in p.copies do
			add(`unit {copy.unitId}`, 1)
		end
		for unitId, unit in p.roster do
			add(`unit {unitId}`, 1 + unit.grade)
		end
		for listingId, listing in p.auction.escrow do
			if self.records[listingId] == nil or self.records[listingId].state ~= "SOLD" then
				addItem(listing.item)
			else
				add("GOLD", listing.payout)
			end
		end
		local order = p.auction.order
		if order then
			local record = self.records[order.listingId]
			if record.state == "SOLD" and record.orderId == order.id then
				addItem(order.item)
			else
				add("GOLD", order.price)
			end
		end
	end
	for _, record in self.records do
		if record.state == "SOLD" then
			add("GOLD", record.price - AuctionData.payout(record.price))
		end
	end
	return out
end

-- Lets everything end well: calls work again, listings run out, everybody comes
-- back and collects.
function World.finish(self: World)
	self.trouble, self.cutAt = 0, nil
	self:drain()
	self:arrive()
	for userId in table.clone(self.saves) do
		if not self.sessions[userId] then
			self:join(userId)
		end
	end
	self:drain()
	self.now += AuctionData.HOURS * 3600
	for userId, session in self.sessions do
		self:go(userId, "sweep")
		assert(session.profile.auction.order == nil, "an order is stuck")
		for listingId, listing in table.clone(session.profile.auction.escrow) do
			assert(listing.state ~= "NEW" and listing.state ~= "LIVE", `a listing is stuck as {listing.state}`)
			assert(self:go(userId, "collect", listingId).ok, "nothing to collect")
		end
		self:save(session)
	end
end

return World
