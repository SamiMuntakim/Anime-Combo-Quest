--!strict
-- The raids of one server, from the lobby to the results: who is in, how much HP
-- the boss has left, whose units have fought, who is still to be paid. Pure: the
-- caller passes the time (server seconds) and Data/Raids, and does the paying.
-- Damage comes only from the server's replay of a battle.
--
--   LOBBY  open for anyone until the host starts it
--   FIGHT  battles can begin until `endsAt`, and end a little later than that
--   OVER   the boss is down, the time is up, or nobody has a team left
--
-- What players ask for returns an error code, or nil when it worked.

export type Who = { userId: number, name: string, unitId: string, skin: string?, power: number }
export type Battle = { ticket: any, units: { string } }
export type Member = {
	who: Who,
	ready: boolean,
	here: boolean, -- in the server; false after a lost connection
	gone: boolean, -- left the raid on purpose. Still paid for what they did
	done: boolean, -- wants no more battles
	left: number, -- units that haven't fought yet
	spent: { string }, -- the ones that have, or are fighting now
	battle: Battle?, -- going on; begins again from the same ticket after a crash
	damage: number,
	battles: number, -- finished
	best: number, -- longest chain, in hits
	paid: boolean,
	reward: any?, -- the result of Raid.settle, once it is known
}
export type News = { n: number, kind: string, userId: number, name: string, value: any }
export type Room = {
	id: string,
	boss: string,
	difficulty: string,
	phase: "LOBBY" | "FIGHT" | "OVER",
	host: number,
	members: { Member },
	barred: { [number]: boolean }, -- sent away by the host
	hp: number,
	max: number,
	party: number, -- players it began with
	fair: number, -- an equal part of the damage, once it is over
	endsAt: number,
	overAt: number,
	won: boolean,
	news: { News }, -- newest last
	count: number, -- of news so far
}
export type Rules = {
	SIZE: number,
	SECONDS: number,
	GRACE: number,
	KEEP: number,
	COMBO_WORTH_CHEERING: number,
	bosses: { [string]: any },
	difficulties: { [string]: any },
	pool: (boss: any, difficulty: any, party: number) -> number,
}
export type State = { rules: Rules, rooms: { Room } }

local NEWS_KEPT = 8

local RaidRoom = {}

function RaidRoom.new(rules: Rules): State
	return { rules = rules, rooms = {} }
end

local function say(room: Room, kind: string, who: Who?, value: any?)
	room.count += 1
	table.insert(room.news, {
		n = room.count,
		kind = kind,
		userId = if who then who.userId else 0,
		name = if who then who.name else "",
		value = value or 0,
	})
	if #room.news > NEWS_KEPT then
		table.remove(room.news, 1)
	end
end

local function find(room: Room, userId: number): Member?
	for _, member in room.members do
		if member.who.userId == userId and not member.gone then
			return member
		end
	end
	return nil
end

-- The raid a player is in, from its lobby until they close the results.
function RaidRoom.of(state: State, userId: number): (Room?, Member?)
	for _, room in state.rooms do
		local member = find(room, userId)
		if member then
			return room, member
		end
	end
	return nil, nil
end

---------------------------------------------------------------------------
-- Lobby
---------------------------------------------------------------------------

local function add(room: Room, who: Who)
	table.insert(room.members, {
		who = who,
		ready = false,
		here = true,
		gone = false,
		done = false,
		left = 0,
		spent = {},
		battle = nil,
		damage = 0,
		battles = 0,
		best = 0,
		paid = false,
		reward = nil,
	})
end

-- Out of the raid for good. In a lobby nothing remains of them.
local function remove(state: State, room: Room, member: Member)
	if room.phase ~= "LOBBY" then
		member.gone, member.battle = true, nil
		return
	end
	table.remove(room.members, table.find(room.members, member) :: number)
	if #room.members == 0 then
		table.remove(state.rooms, table.find(state.rooms, room) :: number)
		return
	end
	if room.host == member.who.userId then
		room.host = room.members[1].who.userId
	end
	say(room, "LEFT", member.who)
end

-- Results that are still open don't keep anyone from the next raid.
local function free(state: State, userId: number): boolean
	local room, member = RaidRoom.of(state, userId)
	if room and member then
		if room.phase ~= "OVER" then
			return false
		end
		remove(state, room, member)
	end
	return true
end

function RaidRoom.create(state: State, id: string, boss: string, difficulty: string, who: Who): string?
	if not free(state, who.userId) then
		return "IN_A_RAID"
	end
	local room: Room = {
		id = id,
		boss = boss,
		difficulty = difficulty,
		phase = "LOBBY",
		host = who.userId,
		members = {},
		barred = {},
		hp = 0,
		max = 0,
		party = 0,
		fair = 0,
		endsAt = 0,
		overAt = 0,
		won = false,
		news = {},
		count = 0,
	}
	add(room, who)
	table.insert(state.rooms, room)
	return nil
end

function RaidRoom.join(state: State, roomId: string, who: Who): string?
	for _, room in state.rooms do
		if room.id == roomId and room.phase == "LOBBY" and not room.barred[who.userId] then
			if find(room, who.userId) then
				return nil
			elseif #room.members >= state.rules.SIZE then
				return "RAID_FULL"
			elseif not free(state, who.userId) then
				return "IN_A_RAID"
			end
			add(room, who)
			say(room, "JOIN", who)
			return nil
		end
	end
	return "RAID_GONE"
end

function RaidRoom.leave(state: State, userId: number)
	local room, member = RaidRoom.of(state, userId)
	if room and member then
		remove(state, room, member)
	end
end

local function lobbyOf(state: State, userId: number): (Room?, Member?)
	local room, member = RaidRoom.of(state, userId)
	if room and room.phase == "LOBBY" then
		return room, member
	end
	return nil, nil
end

function RaidRoom.ready(state: State, userId: number): string?
	local room, member = lobbyOf(state, userId)
	if not room or not member then
		return "RAID_GONE"
	end
	member.ready = not member.ready
	return nil
end

function RaidRoom.kick(state: State, userId: number, targetId: number): string?
	local room = lobbyOf(state, userId)
	local target = if room then find(room, targetId) else nil
	if not room or not target then
		return "RAID_GONE"
	elseif room.host ~= userId then
		return "NOT_HOST"
	elseif targetId ~= userId then
		room.barred[targetId] = true
		remove(state, room, target)
	end
	return nil
end

-- `units` says how many units each player has to fight with.
function RaidRoom.start(state: State, userId: number, units: (userId: number) -> number, now: number): (string?, Room?)
	local room = lobbyOf(state, userId)
	if not room then
		return "RAID_GONE", nil
	elseif room.host ~= userId then
		return "NOT_HOST", nil
	end
	for _, member in room.members do
		if not member.ready and member.who.userId ~= userId then
			return "NOT_ALL_READY", nil
		end
	end
	for _, member in room.members do
		member.left = units(member.who.userId)
	end
	room.phase = "FIGHT"
	room.party = #room.members
	local rules = state.rules
	room.max = rules.pool(rules.bosses[room.boss], rules.difficulties[room.difficulty], room.party)
	room.hp = room.max
	room.endsAt = now + rules.SECONDS
	say(room, "START")
	return nil, room
end

---------------------------------------------------------------------------
-- The fight
---------------------------------------------------------------------------

local function finish(room: Room, now: number)
	room.phase = "OVER"
	room.overAt = now
	room.won = room.hp <= 0
	local total = 0
	for _, member in room.members do
		total += member.damage
	end
	room.fair = math.min(total, room.max) / room.party
	say(room, if room.won then "WON" else "LOST")
end

-- Ends the fight if nobody can go on. Players who lost their connection aren't
-- waited for, but while the raid lasts they can come back to it.
local function check(state: State, room: Room, now: number)
	if room.phase ~= "FIGHT" then
		return
	end
	local inRaid, here, active, fighting = false, false, false, false
	for _, member in room.members do
		inRaid = inRaid or not member.gone
		if member.here and not member.gone then
			here = true
			fighting = fighting or member.battle ~= nil
			active = active or not (member.done or member.left == 0)
		end
	end
	local late = now - room.endsAt
	if
		room.hp <= 0
		or not inRaid
		or (late >= 0 and not fighting)
		or late >= state.rules.GRACE
		or (here and not active and not fighting)
	then
		finish(room, now)
	end
end

-- Whether a new battle can begin, before a ticket is made for it.
function RaidRoom.canBegin(room: Room, now: number): boolean
	return room.phase == "FIGHT" and now < room.endsAt
end

function RaidRoom.begin(member: Member, ticket: any, units: { string })
	for _, id in units do
		table.insert(member.spent, id)
	end
	member.battle = { ticket = ticket, units = units }
	member.left -= #units
	member.done = false
end

local function battleOf(state: State, userId: number, battleId: string): (Room?, Member?)
	local room, member = RaidRoom.of(state, userId)
	if room and member and member.battle and member.battle.ticket.battleId == battleId then
		return room, member
	end
	return nil, nil
end

-- A battle is over. Returns the damage that counts, or nil if the raid ended
-- without it.
function RaidRoom.finish(state: State, userId: number, battleId: string, outcome: any, now: number): (number?, Room?)
	local room, member = battleOf(state, userId, battleId)
	if not room or not member then
		return nil, nil
	end
	-- Below zero if the boss healed more than it lost.
	local damage = math.max(0, outcome.damage)
	member.battle = nil
	member.battles += 1
	member.damage += damage
	member.best = math.max(member.best, outcome.maxCombo)
	if room.phase == "FIGHT" then
		room.hp = math.max(0, room.hp - damage)
		say(room, "HIT", member.who, damage)
		if outcome.maxCombo >= state.rules.COMBO_WORTH_CHEERING then
			say(room, "COMBO", member.who, outcome.maxCombo)
		end
		check(state, room, now)
	end
	return damage, room
end

-- Walked out of a battle: its units have fought, and dealt nothing.
function RaidRoom.abandon(state: State, userId: number, battleId: string, now: number)
	local room, member = battleOf(state, userId, battleId)
	if room and member then
		member.battle = nil
		check(state, room, now)
	end
end

function RaidRoom.done(state: State, userId: number, now: number): string?
	local room, member = RaidRoom.of(state, userId)
	if not room or not member or room.phase ~= "FIGHT" then
		return "RAID_OVER"
	end
	member.done = true
	check(state, room, now)
	return nil
end

function RaidRoom.cheer(state: State, userId: number, emote: string): string?
	local room, member = RaidRoom.of(state, userId)
	if not room or not member then
		return "RAID_GONE"
	end
	say(room, "CHEER", member.who, emote)
	return nil
end

---------------------------------------------------------------------------
-- Coming and going
---------------------------------------------------------------------------

-- The player left the server, maybe not on purpose.
function RaidRoom.vanish(state: State, userId: number)
	local room, member = RaidRoom.of(state, userId)
	if room and member then
		if room.phase == "LOBBY" then
			remove(state, room, member)
		else
			member.here = false
		end
	end
end

function RaidRoom.comeBack(state: State, userId: number)
	local _, member = RaidRoom.of(state, userId)
	if member then
		member.here = true
	end
end

---------------------------------------------------------------------------
-- Time and payment
---------------------------------------------------------------------------

-- Moves every raid along. Returns who can be paid now; the caller sets `paid`
-- once that worked, and is told again until it does. A battle that was going on
-- when the boss fell still counts if it ends within GRACE.
function RaidRoom.tick(state: State, now: number): { { room: Room, member: Member } }
	local due = {}
	for i = #state.rooms, 1, -1 do
		local room = state.rooms[i]
		check(state, room, now)
		if room.phase ~= "OVER" then
			continue
		end
		local waiting, open = false, false
		for _, member in room.members do
			if member.battle and (not member.here or now - room.overAt >= state.rules.GRACE) then
				member.battle = nil
			end
			if member.battles > 0 and not member.paid then
				waiting = true
				if not member.battle then
					table.insert(due, { room = room, member = member })
				end
			end
			open = open or not member.gone
		end
		if now - room.overAt >= state.rules.KEEP or not (waiting or open) then
			table.remove(state.rooms, i)
		end
	end
	return due
end

---------------------------------------------------------------------------
-- What players see
---------------------------------------------------------------------------

-- Protocol.RaidLive for one player.
function RaidRoom.view(state: State, userId: number): any
	local lobbies = {}
	for _, room in state.rooms do
		if room.phase == "LOBBY" and not room.barred[userId] then
			local people = {}
			for i, member in room.members do
				people[i] = { name = member.who.name, unitId = member.who.unitId, skin = member.who.skin }
			end
			table.insert(lobbies, { id = room.id, boss = room.boss, difficulty = room.difficulty, people = people })
		end
	end
	local room, mine = RaidRoom.of(state, userId)
	if not room or not mine then
		return { lobbies = lobbies }
	end
	local members = {}
	for i, member in room.members do
		members[i] = {
			userId = member.who.userId,
			name = member.who.name,
			unitId = member.who.unitId,
			skin = member.who.skin,
			power = member.who.power,
			ready = member.ready or member.who.userId == room.host,
			here = member.here and not member.gone,
			fighting = member.battle ~= nil,
			done = member.done or (room.phase == "FIGHT" and member.left == 0),
			damage = member.damage,
			battles = member.battles,
			best = member.best,
		}
	end
	return {
		lobbies = lobbies,
		room = {
			id = room.id,
			boss = room.boss,
			difficulty = room.difficulty,
			phase = room.phase,
			host = room.host,
			hp = room.hp,
			max = room.max,
			endsAt = room.endsAt,
			fair = room.fair,
			won = room.won,
			members = members,
			news = table.clone(room.news),
			spent = table.clone(mine.spent),
			battle = if mine.battle then mine.battle.ticket.stageId else nil,
			reward = mine.reward,
		},
	}
end

return table.freeze(RaidRoom)
