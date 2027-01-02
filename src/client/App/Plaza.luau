--!strict
-- Who else is on the plaza, for the hub and the leaderboard. The server sends
-- looks and goals (Net/Protocol); between messages everyone is walked here with
-- the same rules. Our own unit doesn't wait for the server: it walks right away
-- and the goal is sent along.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lead = require("./Lead")
local Router = require("./Router")
local Signal = require("./Signal")
local Store = require("./Store")

local Pets = require(ReplicatedStorage.Shared.Meta.Domains.Pets)
local PlazaCodec = require(ReplicatedStorage.Shared.Net.PlazaCodec)
local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

export type Person = {
	slot: number, -- 0 is us
	look: Protocol.PlazaLook,
	x: number,
	lane: number,
	toX: number,
	toLane: number,
	hurry: number, -- 1, or more to catch up with where the server says they are
	away: string?,
}

local SEND_EVERY = 0.15 -- seconds
local SENDS = 3 -- of the same goal, because messages can get lost
local ASK_AGAIN = 5 -- seconds without an answer to HERE
local TOO_FAR = 300 -- jump instead of walking there

local Plaza = {}

Plaza.people = {} :: { [number]: Person } -- everyone else, by slot
Plaza.me = nil :: any -- Person, once `start` has run

Plaza.joined = Signal.new() -- (person)
Plaza.left = Signal.new() -- (person)
Plaza.looked = Signal.new() -- (person): they look different now
Plaza.effect = Signal.new() -- (person, { emote, hit })

local reliable: RemoteEvent? = nil
local moves: UnreliableRemoteEvent? = nil
local mySlot = 0
local here = false -- the plaza is on screen
local entered = false -- and the server knows
local askedAt = 0
local sentAt, sent = 0, 0
local sentX, sentLane = -1, -1

local function tell(what: string, value: string?)
	if reliable and Store.flag("HUB") then
		reliable:FireServer(what, value)
	end
end

local function starsOf(stars: { [string]: number }): number
	local sum = 0
	for _, count in stars do
		sum += count
	end
	return sum
end

-- Ourselves, the way the server describes everyone.
local function myLook(): Protocol.PlazaLook
	local profile = Store.profile
	local unitId, skin = Lead.get()
	local guild = Store.guild.guild
	local player = Players.LocalPlayer :: Player
	return {
		userId = player.UserId,
		name = player.DisplayName,
		unit = unitId,
		skin = skin,
		title = profile.equipped.TITLE,
		aura = profile.equipped.AURA,
		trail = profile.equipped.TRAIL,
		pet = if Store.flag("PETS") then Pets.active(profile) else nil,
		vip = Store.session.passes.PASS_VIP == true,
		stars = starsOf(profile.story.stars),
		best = profile.waves.best,
		gifts = not profile.settings.refuseGifts,
		guild = if guild then { name = guild.name, emblem = guild.emblem } else nil,
	}
end

local function add(from: Protocol.PlazaPerson)
	local person: Person = {
		slot = from.slot,
		look = from.look,
		x = from.x,
		lane = from.lane,
		toX = from.toX,
		toLane = from.toLane,
		hurry = 1,
		away = from.away,
	}
	Plaza.people[from.slot] = person
	Plaza.joined:fire(person)
end

local function remove(slot: number)
	local person = Plaza.people[slot]
	if person then
		Plaza.people[slot] = nil
		Plaza.left:fire(person)
	end
end

local HANDLERS: { [string]: (message: any) -> () } = {
	ENTER = function(message)
		entered = true
		mySlot = message.you
		for slot in table.clone(Plaza.people) do
			remove(slot)
		end
		for _, person in message.people do
			if person.slot == mySlot then
				local me = Plaza.me
				if math.abs(me.x - person.x) > TOO_FAR then
					me.x, me.lane, me.toX, me.toLane = person.x, person.lane, person.toX, person.toLane
				end
			else
				add(person)
			end
		end
	end,
	JOIN = function(message)
		if message.person.look.userId ~= Plaza.me.look.userId then
			remove(message.person.slot)
			add(message.person)
		end
	end,
	LEAVE = function(message)
		remove(message.slot)
	end,
	LOOK = function(message)
		local person = Plaza.people[message.slot]
		if person then
			person.look = message.look
			Plaza.looked:fire(person)
		end
	end,
	AWAY = function(message)
		local person = Plaza.people[message.slot]
		if person then
			person.away = message.away
		end
	end,
	EFFECTS = function(message)
		for _, effect in message.effects do
			local person = Plaza.people[effect.slot]
			if effect.slot == mySlot then
				person = Plaza.me
			end
			if person then
				Plaza.effect:fire(person, effect)
			end
		end
	end,
}

local function far(x: number, lane: number, toX: number, toLane: number): number
	return math.sqrt((toX - x) ^ 2 + (toLane - lane) ^ 2)
end

local function onMove(slot: number, x: number, lane: number, toX: number, toLane: number)
	local person = Plaza.people[slot]
	if not person then
		return
	end
	if far(person.x, person.lane, x, lane) > TOO_FAR then
		person.x, person.lane = x, lane
	end
	person.toX, person.toLane = toX, toLane
	-- Arrive when they do.
	local left = far(x, lane, toX, toLane)
	person.hurry = math.clamp(far(person.x, person.lane, toX, toLane) / math.max(left, 60), 1, 2)
end

-- Where we want to go. Anywhere is fine: it is kept inside the plaza.
function Plaza.go(x: number, lane: number)
	local me = Plaza.me
	me.toX = math.clamp(math.round(x), 0, PlazaData.WIDTH)
	me.toLane = math.clamp(math.round(lane), 0, PlazaData.LANES)
end

function Plaza.emote(id: string)
	-- Ours shows when the server passes it on, unless there is nobody to pass it to.
	if entered then
		tell("EMOTE", id)
	else
		Plaza.effect:fire(Plaza.me, { emote = id })
	end
end

function Plaza.hit()
	tell("HIT")
end

local function send(now: number)
	local me, remote = Plaza.me, moves
	if not entered or not remote or now - sentAt < SEND_EVERY then
		return
	end
	if me.toX ~= sentX or me.toLane ~= sentLane then
		sentX, sentLane, sent = me.toX, me.toLane, 0
	end
	if sent < SENDS then
		sent += 1
		sentAt = now
		remote:FireServer(me.toX, me.toLane)
	end
end

local function walk(person: Person, seconds: number)
	if person.x ~= person.toX or person.lane ~= person.toLane then
		person.x, person.lane = PlazaData.walk(person.x, person.lane, person.toX, person.toLane, seconds * person.hurry)
	end
end

-- Moves everyone on. The hub calls this every frame it is on screen.
function Plaza.step(seconds: number)
	local now = os.clock()
	walk(Plaza.me, seconds)
	for _, person in Plaza.people do
		walk(person, seconds)
	end
	if not entered and now - askedAt > ASK_AGAIN then
		askedAt = now
		tell("HERE")
	end
	send(now)
end

local function onScreen(id: string)
	if id == "Home" then
		here, entered = true, false
		sent, sentX = 0, -1
		askedAt = os.clock()
		tell("HERE")
	elseif here then
		here, entered = false, false
		tell("AWAY", if id == "Battle" then "BATTLE" else "MENU")
	end
end

-- Call once the profile is here, before the first screen.
function Plaza.start()
	local spawn = PlazaData.SPAWN
	Plaza.me = {
		slot = 0,
		look = myLook(),
		x = spawn.x,
		lane = spawn.lane,
		toX = spawn.x,
		toLane = spawn.lane,
		hurry = 1,
	}
	Store.on({ "teams", "roster", "equipped", "pets", "story", "waves", "session" }, function()
		Plaza.me.look = myLook()
		Plaza.looked:fire(Plaza.me)
	end)
	Router.changed:connect(onScreen)

	local folder = ReplicatedStorage:WaitForChild(Protocol.FOLDER)
	local events = folder:WaitForChild(Protocol.PLAZA) :: RemoteEvent
	local places = folder:WaitForChild(Protocol.PLAZA_MOVES) :: UnreliableRemoteEvent
	reliable, moves = events, places
	events.OnClientEvent:Connect(function(message: Protocol.PlazaMessage)
		HANDLERS[message.kind](message)
	end)
	places.OnClientEvent:Connect(function(data: buffer)
		PlazaCodec.read(data, onMove)
	end)
end

return Plaza
