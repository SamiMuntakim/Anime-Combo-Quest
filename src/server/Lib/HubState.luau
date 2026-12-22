--!strict
-- Who is on the plaza and what the others may see of them. A client only ever
-- says where it wants to go: the server walks it there at normal speed, so there
-- is nothing to cheat with. Pure: the caller passes the time and Data/Plaza.

local RateLimiter = require("./RateLimiter")

export type Rules = {
	WIDTH: number,
	LANES: number,
	SPAWN: { x: number, lane: number, spread: number },
	DUMMY: { x: number, lane: number, reach: number },
	EMOTES: { string },
	walk: (x: number, lane: number, toX: number, toLane: number, seconds: number) -> (number, number),
}

export type Member = {
	slot: number, -- 1..255, stands for the player in every message
	look: any, -- Protocol.PlazaLook
	x: number, -- at time `at`; see `place`
	lane: number,
	toX: number,
	toLane: number,
	at: number,
	movedOn: number, -- tick of the newest goal
	here: boolean, -- the plaza is on their screen
	away: string?, -- why not
	limiter: RateLimiter.Limiter,
}
export type Move = { slot: number, x: number, lane: number, toX: number, toLane: number }
export type Effect = { slot: number, emote: string?, hit: number? }

export type State = {
	rules: Rules,
	members: { [number]: Member }, -- by user id
	order: { number }, -- user ids, oldest first
	tick: number,
	effects: { Effect },
}

local LIMITS: { [string]: RateLimiter.Rule } = {
	go = { rate = 9, burst = 12 },
	emote = { rate = 0.7, burst = 2 },
	hit = { rate = 2.5, burst = 3 },
	here = { rate = 0.5, burst = 5 }, -- answered with everyone's look
}
local AWAY = { BATTLE = true, MENU = true }
local MOST_PEOPLE = 255
local MOST_EFFECTS = 16 -- in one tick

-- A new goal is sent in a few ticks in a row, because messages may get lost. On
-- top of that everyone is sent once every REFRESH ticks, near or far.
local REPEAT = 3
local REFRESH = 12
local NEAR = 1300 -- more than a screen
local MOST_MOVES = 48

local HubState = {}

function HubState.new(rules: Rules): State
	return { rules = rules, members = {}, order = {}, tick = 0, effects = {} }
end

local function freeSlot(state: State): number?
	local taken = {}
	for _, member in state.members do
		taken[member.slot] = true
	end
	for slot = 1, MOST_PEOPLE do
		if not taken[slot] then
			return slot
		end
	end
	return nil
end

-- `spot` is 0..1: where along the entrance they appear. nil if it is full.
function HubState.join(state: State, userId: number, look: any, spot: number, now: number): Member?
	local slot = freeSlot(state)
	if state.members[userId] or not slot then
		return state.members[userId]
	end
	local spawn = state.rules.SPAWN
	local x = math.round(spawn.x + (spot * 2 - 1) * spawn.spread)
	local member: Member = {
		slot = slot,
		look = look,
		x = x,
		lane = spawn.lane,
		toX = x,
		toLane = spawn.lane,
		at = now,
		movedOn = state.tick,
		here = false,
		away = nil,
		limiter = RateLimiter.new(),
	}
	state.members[userId] = member
	table.insert(state.order, userId)
	return member
end

function HubState.leave(state: State, userId: number): Member?
	local member = state.members[userId]
	if member then
		state.members[userId] = nil
		table.remove(state.order, table.find(state.order, userId) :: number)
	end
	return member
end

-- Where someone is right now.
function HubState.place(state: State, member: Member, now: number): (number, number)
	return state.rules.walk(member.x, member.lane, member.toX, member.toLane, now - member.at)
end

local function allowed(member: Member, what: string, now: number): boolean
	return RateLimiter.take(member.limiter, what, LIMITS[what], now)
end

local function whole(value: any, most: number): boolean
	return type(value) == "number" and value % 1 == 0 and value >= 0 and value <= most
end

-- Someone wants to walk to a spot. False: nothing changed.
function HubState.go(state: State, userId: number, x: any, lane: any, now: number): boolean
	local member = state.members[userId]
	if
		not member
		or not member.here
		or not whole(x, state.rules.WIDTH)
		or not whole(lane, state.rules.LANES)
		or not allowed(member, "go", now)
	then
		return false
	end
	if member.toX ~= x or member.toLane ~= lane then
		member.x, member.lane = HubState.place(state, member, now)
		member.at = now
		member.toX, member.toLane = x, lane
		member.movedOn = state.tick
	end
	return true
end

-- The plaza is on their screen (again).
function HubState.enter(state: State, userId: number, now: number): boolean
	local member = state.members[userId]
	if not member or not allowed(member, "here", now) then
		return false
	end
	member.here, member.away = true, nil
	return true
end

-- They opened something else. They stay where they are.
function HubState.away(state: State, userId: number, why: any, now: number): boolean
	local member = state.members[userId]
	if not member or not member.here or type(why) ~= "string" or not AWAY[why] then
		return false
	end
	member.x, member.lane = HubState.place(state, member, now)
	member.toX, member.toLane = math.round(member.x), math.round(member.lane)
	member.at = now
	member.movedOn = state.tick
	member.here, member.away = false, why
	return true
end

local function addEffect(state: State, effect: Effect): boolean
	if #state.effects >= MOST_EFFECTS then
		return false
	end
	table.insert(state.effects, effect)
	return true
end

function HubState.emote(state: State, userId: number, emote: any, now: number): boolean
	local member = state.members[userId]
	if not member or not member.here or type(emote) ~= "string" then
		return false
	end
	return table.find(state.rules.EMOTES, emote) ~= nil
		and allowed(member, "emote", now)
		and addEffect(state, { slot = member.slot, emote = emote })
end

-- A hit on the training dummy. `damage` is the server's own number.
function HubState.hit(state: State, userId: number, damage: number, now: number): boolean
	local member = state.members[userId]
	if not member or not member.here then
		return false
	end
	local x = HubState.place(state, member, now)
	return math.abs(x - state.rules.DUMMY.x) <= state.rules.DUMMY.reach
		and allowed(member, "hit", now)
		and addEffect(state, { slot = member.slot, hit = damage })
end

-- Starts the next tick. Returns the effects since the last one.
function HubState.step(state: State): { Effect }
	local effects = state.effects
	state.effects = {}
	state.tick += 1
	return effects
end

local function moveOf(state: State, member: Member, now: number): Move
	local x, lane = HubState.place(state, member, now)
	return { slot = member.slot, x = x, lane = lane, toX = member.toX, toLane = member.toLane }
end

-- What one viewer has to hear this tick.
function HubState.movesFor(state: State, viewerId: number, now: number): { Move }
	local out = {}
	local viewer = state.members[viewerId]
	if not viewer or not viewer.here then
		return out
	end
	local viewerX = HubState.place(state, viewer, now)
	-- Starting somewhere else each tick keeps it fair when it is too full.
	local count = #state.order
	for i = 1, count do
		local member = state.members[state.order[(i + state.tick) % count + 1]]
		if member ~= viewer then
			local fresh = state.tick - member.movedOn <= REPEAT
			local turn = (state.tick + member.slot) % REFRESH == 0
			if turn or fresh then
				local move = moveOf(state, member, now)
				if turn or math.min(math.abs(move.x - viewerX), math.abs(move.toX - viewerX)) <= NEAR then
					table.insert(out, move)
					if #out == MOST_MOVES then
						break
					end
				end
			end
		end
	end
	return out
end

-- Someone as others first hear of them.
function HubState.describe(state: State, member: Member, now: number): any
	local entry: any = moveOf(state, member, now)
	entry.look, entry.away = member.look, member.away
	return entry
end

function HubState.everyone(state: State, now: number): { any }
	local out = {}
	for i, userId in state.order do
		out[i] = HubState.describe(state, state.members[userId], now)
	end
	return out
end

return table.freeze(HubState)
