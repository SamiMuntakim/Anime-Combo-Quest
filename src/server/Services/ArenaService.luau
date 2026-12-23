--!strict
-- The Arena's side of the server: finds rivals, starts and settles its battles
-- (a BattleService mode), keeps every player's defence team where others can
-- find it, and brings home what happened to it. The rules are in Domains/Arena,
-- the saved lists in Lib/ArenaBoard.
--
-- If DataStores are down or closed (Studio), everything still works against
-- training rivals.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(ReplicatedStorage.Shared.Meta.Domains.Arena)
local ArenaTeam = require(ReplicatedStorage.Shared.Content.ArenaTeam)
local Data = require(ReplicatedStorage.Shared.Data.Arena)
local Flags = require(ReplicatedStorage.Shared.Meta.Flags)
local State = require(ReplicatedStorage.Shared.Meta.State.Arena)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local ArenaBoard = require("../Lib/ArenaBoard")
local BattleService = require("./BattleService")
local LeaderboardService = require("./LeaderboardService")
local LiveConfig = require("./LiveConfig")
local SessionService = require("./SessionService")

type Result = Types.Result
type Visitor = {
	session: SessionService.Session,
	published: string, -- what others see now, to notice changes
	publishedAt: number,
	readAt: number, -- when their entry was last looked at
	busy: boolean,
}

local IS_STUDIO = RunService:IsStudio()
local PREFIX = if IS_STUDIO then "Studio" else ""
local PLAYERS, INDEX = PREFIX .. "ArenaPlayers", PREFIX .. "ArenaIndex"
local ATTEMPTS = 3
local PUBLISH_EVERY = 60 -- seconds between looks at a player's team; so also between writes
local REPUBLISH = 86400 -- to stay on the list without any change
local READ_EVERY = 300 -- for a player whose team stays the same
local ENOUGH = 20 -- players to pick three rivals from
local FRESH = 120 -- seconds a list of players is used before it is read again

local ArenaService = {}

local visitors: { [Player]: Visitor } = {}
local random = Random.new()
local lists: { [string]: { cards: { ArenaBoard.Card }, readAt: number } } = {}

local function err(code: string): Result
	return { ok = false, err = code }
end

local function now(): number
	return math.floor(workspace:GetServerTimeNow())
end

local function isOpen(p: Types.Profile): boolean
	return Arena.isOpen(p, { flags = Flags.resolve(IS_STUDIO, LiveConfig.flags()) } :: any)
end

---------------------------------------------------------------------------
-- DataStores
---------------------------------------------------------------------------

local function read(store: string, key: string): (boolean, any)
	return pcall(function()
		return (DataStoreService:GetDataStore(store):GetAsync(key)) -- only the value
	end)
end

-- `change` returns the new value, or nil to leave it as it is.
local function update(store: string, key: string, change: (old: any) -> any): boolean
	for attempt = 1, ATTEMPTS do
		local ok = pcall(function()
			DataStoreService:GetDataStore(store):UpdateAsync(key, function(old)
				return change(old)
			end)
		end)
		if ok then
			return true
		elseif attempt < ATTEMPTS then
			task.wait(2 ^ attempt)
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Defence teams
---------------------------------------------------------------------------

local function takeIn(player: Player, entry: ArenaBoard.Entry?)
	local session = SessionService.get(player)
	if not session or not entry or entry.count == session.profile.arena.taken.count then
		return
	end
	SessionService.run(player, "Arena.defended", { board = entry })
end

-- The player as others meet them. nil while they can't be attacked.
local function cardOf(player: Player, p: Types.Profile): ArenaBoard.Card?
	local team = ArenaTeam.pack(p, Arena.defence(p), Flags.resolve(IS_STUDIO, LiveConfig.flags()).PETS)
	if p.arena.season ~= Data.season(now()).number or #team == 0 or not isOpen(p) then
		return nil
	end
	return {
		userId = player.UserId,
		name = player.DisplayName,
		rating = p.arena.rating,
		power = ArenaTeam.power(team),
		team = team,
		at = now(),
	}
end

-- Reads what happened to the player's defence and puts it in the profile.
local function check(player: Player, visitor: Visitor)
	visitor.readAt = os.clock()
	local ok, entry = read(PLAYERS, tostring(player.UserId))
	takeIn(player, if ok then entry else nil)
end

-- Shows others the player's team and rating if they changed, and picks up what
-- happened to it in the same call.
local function publish(player: Player, visitor: Visitor)
	local card = cardOf(player, visitor.session.profile)
	if not card or visitor.busy then
		return
	end
	local text = `{card.name}|{card.rating}|{table.concat(card.team, "|")}`
	if text == visitor.published and card.at - visitor.publishedAt < REPUBLISH then
		if os.clock() - visitor.readAt > READ_EVERY then
			check(player, visitor)
		end
		return
	end
	visitor.busy = true
	local entry: ArenaBoard.Entry? = nil
	local before: ArenaBoard.Card? = nil
	local saved = update(PLAYERS, tostring(player.UserId), function(old: ArenaBoard.Entry?)
		before = if old then old.card else nil
		entry = ArenaBoard.publish(old, card)
		return entry
	end)
	if saved then
		visitor.readAt = os.clock()
		takeIn(player, entry)
		local key = ArenaBoard.key(Data.season(card.at).number, card.rating, player.UserId)
		saved = update(INDEX, key, function(old)
			return ArenaBoard.put(old, card)
		end)
		local left = before and ArenaBoard.key(Data.season(before.at).number, before.rating, player.UserId)
		if left and left ~= key then
			update(INDEX, left, function(old)
				return ArenaBoard.drop(old, player.UserId)
			end)
		end
	end
	if saved then
		visitor.published, visitor.publishedAt = text, card.at
	end
	visitor.busy = false
end

-- Writes a finished attack into the defender's entry. Their own server takes it
-- from there, whenever they play.
local function tellDefender(player: Player, recordId: string?)
	local session = SessionService.get(player)
	local record = if session and recordId then Arena.record(session.profile, recordId) else nil
	if not session or not record or record.rival.userId <= 0 then
		return
	end
	local attacker: State.Rival = {
		userId = player.UserId,
		name = player.DisplayName,
		rating = session.profile.arena.rating,
		power = ArenaTeam.power(record.team),
		team = record.team,
	}
	local defence = Arena.defenceRecord(record, attacker)
	task.spawn(update, PLAYERS, tostring(record.rival.userId), function(old)
		return ArenaBoard.addDefence(old, defence, now())
	end)
end

---------------------------------------------------------------------------
-- Rivals
---------------------------------------------------------------------------

local function readLists(keys: { string })
	local waiting = 0
	for _, key in keys do
		local known = lists[key]
		if not known or os.clock() - known.readAt > FRESH then
			waiting += 1
			task.spawn(function()
				local ok, cards = read(INDEX, key)
				if ok then
					lists[key] = { cards = cards or {}, readAt = os.clock() }
				end
				waiting -= 1
			end)
		end
	end
	while waiting > 0 do
		task.wait()
	end
end

-- Reads one part of the lists after the other until there are enough players to
-- pick from, so a busy Arena costs little and a quiet one still shows everyone.
local function cardsAround(rating: number): { ArenaBoard.Card }
	local found: { { ArenaBoard.Card } } = {}
	local first = random:NextInteger(1, ArenaBoard.PARTS)
	local cards: { ArenaBoard.Card } = {}
	for step = 1, ArenaBoard.PARTS do
		local keys = ArenaBoard.keysAround(Data.season(now()).number, rating, (first + step) % ArenaBoard.PARTS)
		readLists(keys)
		for _, key in keys do
			local list = lists[key]
			if list then
				table.insert(found, list.cards)
			end
		end
		cards = ArenaBoard.merge(found)
		if #cards >= ENOUGH then
			break
		end
	end
	return cards
end

-- Puts three new rivals in the profile.
function ArenaService.find(player: Player): Result
	local session = SessionService.get(player)
	if not session then
		return err("NOT_READY")
	end
	local cards = if isOpen(session.profile) then cardsAround(session.profile.arena.rating) else {}
	return SessionService.run(player, "Arena.setOpponents", { userId = player.UserId, cards = cards })
end

-- The defence of someone in this server; the player's own is fine too, to try
-- it out.
local function sparTicket(player: Player, userId: number, battleId: string, seed: number): Result
	local session = SessionService.get(player)
	if not session then
		return err("NOT_READY")
	elseif not isOpen(session.profile) then
		return err("FEATURE_OFF")
	end
	local other = Players:GetPlayerByUserId(userId)
	local theirs = if other then SessionService.get(other) else nil
	if not other or not theirs then
		return err("PLAYER_NOT_HERE")
	end
	local stageId = `arena-spar-{userId}`
	local pets = Flags.resolve(IS_STUDIO, LiveConfig.flags()).PETS
	return Arena.sparTicket(session.profile, theirs.profile, other.DisplayName, stageId, battleId, seed, pets)
end

-- Checks that a friendly battle can start and says which stage to begin.
function ArenaService.spar(player: Player, userId: number): Result
	local result = sparTicket(player, userId, "", 1)
	return if result.ok then { ok = true, data = { stageId = result.data.stageId } } else result
end

---------------------------------------------------------------------------
-- Battles
---------------------------------------------------------------------------

-- An open battle that already broke off twice becomes a loss.
local function closeBroken(player: Player)
	local session = SessionService.get(player)
	local broken = if session then session.profile.arena.battle else nil
	SessionService.run(player, "Arena.arrive", {})
	tellDefender(player, if broken then broken.id else nil)
end

local function begin(player: Player, stageId: string, battleId: string, seed: number): Result
	-- Test players in Studio have negative ids.
	local sparWith = tonumber(string.match(stageId, "^arena%-spar%-(%-?%d+)$"))
	if sparWith then
		return sparTicket(player, sparWith, battleId, seed)
	end
	local session = SessionService.get(player)
	local revengeId = string.match(stageId, "^arena%-revenge%-(.+)$")
	local record = if session and revengeId then Arena.record(session.profile, revengeId) else nil
	local rival: State.Rival? = nil
	if record then
		local ok, entry = read(PLAYERS, tostring(record.rival.userId))
		if not ok then
			return err("TRY_AGAIN")
		end
		rival = if entry then entry.card else nil
	end
	local result = SessionService.run(player, "Arena.begin", {
		stageId = stageId,
		battleId = battleId,
		seed = seed,
		rival = rival,
	})
	if not result.ok and result.err == "BATTLE_SPENT" then
		closeBroken(player)
	elseif not result.ok and result.err == "RIVALS_OLD" then
		ArenaService.find(player)
	end
	return result
end

local function settle(player: Player, ticket: any, outcome: any, inputs: { any }): Result
	if ticket.mode.kind == "SPAR" then
		return { ok = true, data = { stageId = ticket.stageId } }
	end
	local result = SessionService.run(player, "Arena.settle", {
		battleId = ticket.battleId,
		won = outcome.won,
		maxCombo = outcome.maxCombo,
		chases = outcome.chases,
		rounds = outcome.rounds,
		inputs = inputs,
	})
	if result.ok then
		tellDefender(player, ticket.battleId)
		LeaderboardService.submit(player, "arena", result.data.rating)
	end
	return result
end

local function leave(player: Player, ticket: any)
	if ticket.mode.kind ~= "SPAR" and SessionService.run(player, "Arena.giveUp", { battleId = ticket.battleId }).ok then
		tellDefender(player, ticket.battleId)
	end
end

---------------------------------------------------------------------------

local function welcome(player: Player)
	local session = SessionService.get(player)
	if not session then
		return
	end
	local visitor: Visitor = { session = session, published = "", publishedAt = 0, readAt = os.clock(), busy = false }
	visitors[player] = visitor
	closeBroken(player)
	if session.profile.arena.season > 0 then
		check(player, visitor)
	end
	publish(player, visitor)
end

function ArenaService.start()
	BattleService.addMode("arena", { begin = begin, settle = settle, leave = leave })
	SessionService.onReady(welcome)
	Players.PlayerRemoving:Connect(function(player)
		local visitor = visitors[player]
		visitors[player] = nil
		if visitor then
			publish(player, visitor)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(PUBLISH_EVERY)
			for player, visitor in table.clone(visitors) do
				task.spawn(publish, player, visitor)
			end
		end
	end)
end

return ArenaService
