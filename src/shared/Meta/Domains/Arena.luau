--!strict
-- Async Arena: rivals, tickets, rating, seasons, the defence team and the log of
-- past battles. The defender opens and is played by the AI; the attacker plays.
-- Everything marked `internal` is called by ArenaService, which also keeps the
-- teams and ratings of other players (Lib/ArenaBoard).

local ArenaTeam = require("../../Content/ArenaTeam")
local Calendar = require("../Calendar")
local Counters = require("../Counters")
local Data = require("../../Data/Arena")
local Economy = require("../../Data/Economy")
local Ftue = require("./Ftue")
local GuildPoints = require("../GuildPoints")
local Ledger = require("../Ledger")
local Replay = require("../Replay")
local State = require("../State/Arena")
local Tasks = require("../Tasks")
local Teams = require("./Teams")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result
type Rival = State.Rival
type Record = State.Record

-- What the Battle screen may want to show next to the fight.
export type Mode = {
	kind: "RANKED" | "REVENGE" | "SPAR" | "REPLAY",
	name: string, -- of the other player
	rating: number?,
	win: number?, -- rating to win and to lose
	loss: number?,
	lift: { A: number, B: number }, -- see ArenaTeam.fight
	skins: { [string]: string }, -- battle unit id -> skin
}

local Arena = {}

local function fail(code: string): Result
	return { ok = false, err = code }
end

function Arena.isOpen(p: Profile, ctx: Ctx): boolean
	return ctx.flags.ARENA == true and Ftue.unlocked(p, "ARENA")
end

local function closed(p: Profile, ctx: Ctx): Result?
	if not ctx.flags.ARENA then
		return fail("FEATURE_OFF")
	end
	return if Ftue.unlocked(p, "ARENA") then nil else fail("ARENA_LOCKED")
end

---------------------------------------------------------------------------
-- Days and seasons
---------------------------------------------------------------------------

-- See ROLLERS in Meta/init. A season that ended is paid even if the Arena has
-- been switched off since.
function Arena.refresh(p: Profile, ctx: Ctx)
	local arena = p.arena
	if arena.season == 0 and not Arena.isOpen(p, ctx) then
		return
	end
	local season = Data.season(ctx.now)
	if arena.season ~= season.number then
		if arena.season ~= 0 then
			if arena.wins + arena.losses > 0 then
				local tier = Data.tier(arena.best)
				Tasks.mail(
					p,
					ctx,
					"Arena season rewards",
					`You reached {Data.TIERS[tier].name} last season. Well fought!`,
					{ Data.seasonReward(tier) }
				)
				table.insert(ctx.log, { name = "arena_season", fields = { tier = Data.TIERS[tier].id } })
			end
			arena.rating = Data.START + math.floor(math.max(0, arena.rating - Data.START) * Data.RESET)
		end
		arena.season = season.number
		arena.best = arena.rating
		arena.wins, arena.losses = 0, 0
		arena.opponents = {}
		arena.battle = nil -- no loss: the ticket was yesterday's anyway
	end
	local day = Calendar.day(ctx.now)
	if arena.day ~= day then
		arena.day, arena.tickets = day, Data.TICKETS
	end
end

-- What the player has now, also when the profile was last touched yesterday.
function Arena.ticketsLeft(p: Profile, ctx: Ctx): number
	return if p.arena.day == Calendar.day(ctx.now) then p.arena.tickets else Data.TICKETS
end

function Arena.weeklyWins(p: Profile): number
	return Counters.get(p, "week", "ARENA_WON")
end

---------------------------------------------------------------------------
-- Rating
---------------------------------------------------------------------------

-- What an attacker rated `mine` wins or loses against `theirs`.
function Arena.stakes(mine: number, theirs: number): (number, number)
	local expected = 1 / (1 + 10 ^ ((theirs - mine) / Data.SPREAD))
	local win, loss = Data.WIN, Data.LOSS
	return math.clamp(math.floor(win.factor * (1 - expected) + 0.5), win.min, win.max),
		math.clamp(math.floor(loss.factor * expected + 0.5), loss.min, loss.max)
end

-- Returns what really changed: nobody drops below the floor.
local function rate(p: Profile, change: number): number
	local arena = p.arena
	local before = arena.rating
	arena.rating = math.max(Data.FLOOR, before + change)
	arena.best = math.max(arena.best, arena.rating)
	arena.record = math.max(arena.record, arena.rating)
	return arena.rating - before
end

local function log(p: Profile, record: Record)
	local history = p.arena.history
	table.insert(history, 1, record)
	history[Data.HISTORY + 1] = nil
end

---------------------------------------------------------------------------
-- Teams and rivals
---------------------------------------------------------------------------

-- Unit ids of the defence, without empty slots.
function Arena.defence(p: Profile): { string }
	local out = {}
	for _, id in if #p.arena.defence > 0 then p.arena.defence else Teams.active(p).slots do
		if p.roster[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- How the n-th step of growth looks on one unit: levels first, then grades,
-- awakenings and better gear, and from step 41 the levels of the later chapters.
local LAST_STEP = 90
local function grown(unitId: string, step: number): string
	local past = math.max(0, step - 30)
	local gear = if step < 12
		then nil
		elseif step < 22 then "common"
		elseif step <= 30 then "refined"
		elseif step <= 60 then "masterwork"
		else "astral"
	local plus = if step <= 60 then math.min(past, Economy.GEAR_MAX_LEVEL) else math.min(step // 10, 10)
	local weapon = if gear then `weapon_{gear}.{plus}.CRIT_RATE` else ""
	local charm = if gear then `charm_hp_{gear}.{plus}.DEF` else ""
	local level = math.max(math.min(step, 30), step - 10)
	local awakening = if level >= 60 then 5 elseif level >= 45 then 4 else math.min(3, past // 3)
	return `{unitId}:{level}:{awakening}:{math.min(5, past // 2)}:{weapon}:{charm}:`
end

-- These units, grown one after the other until together they reach `power`.
function Arena.teamOf(units: { string }, power: number): { string }
	local steps, team = {}, {}
	for i, id in units do
		steps[i], team[i] = 1, grown(id, 1)
	end
	for turn = 0, #units * (LAST_STEP - 1) - 1 do
		if ArenaTeam.power(team) >= power then
			break
		end
		local i = turn % #units + 1
		steps[i] += 1
		team[i] = grown(units[i], steps[i])
	end
	return team
end

-- A training rival with a team about as strong as `power`.
function Arena.bot(rating: number, power: number, roll: () -> number): Rival
	local team = Arena.teamOf(Data.BOT_TEAMS[math.floor(roll() * #Data.BOT_TEAMS) + 1], power)
	return {
		userId = 0,
		name = Data.BOT_NAMES[math.floor(roll() * #Data.BOT_NAMES) + 1],
		rating = rating,
		power = ArenaTeam.power(team),
		team = team,
	}
end

-- What rivals are matched to: the active team, without its pet.
local function strength(p: Profile): number
	return ArenaTeam.power(ArenaTeam.pack(p, Teams.active(p).slots))
end

-- One rival per step (Data.STEPS): the closest player in `cards`, or a training
-- rival where nobody fits.
function Arena.pickRivals(p: Profile, userId: number, cards: { Rival }, roll: () -> number): { Rival }
	local rating = p.arena.rating
	local power = strength(p)
	local tough = 1 + math.max(0, rating - Data.START) * Data.BOT_GROWTH
	local used: { [any]: boolean } = { [userId] = true }
	local last = p.arena.history[1]
	if last then
		used[last.rival.userId] = true -- not the same one twice in a row
	end
	local out: { Rival } = {}
	for i, step in Data.STEPS do
		local best: Rival? = nil
		local bestGap = Data.REACH
		for _, card in cards do
			if used[card.userId] then
				continue
			end
			-- A little luck, so a refresh can show someone new.
			local gap = math.abs(card.rating - rating - step) + roll() * 60
			local fair = card.power <= power * Data.POWER_REACH and power <= card.power * Data.POWER_REACH
			if fair and gap < bestGap then
				best, bestGap = card, gap
			end
		end
		local rival: Rival = best
			or Arena.bot(math.max(Data.FLOOR, rating + step), power * tough * Data.BOT_POWER[i], roll)
		while rival.userId == 0 and used[rival.name] do
			rival.name = Data.BOT_NAMES[math.floor(roll() * #Data.BOT_NAMES) + 1]
		end
		used[if rival.userId == 0 then rival.name else rival.userId] = true
		table.insert(out, rival)
	end
	return out
end

local function setOpponents(p: Profile, ctx: Ctx, args: any): Result
	local no = closed(p, ctx)
	if no then
		return no
	end
	p.arena.opponents = Arena.pickRivals(p, args.userId, args.cards, ctx.roll)
	p.arena.matched = strength(p)
	return { ok = true, data = {} }
end

local function setDefence(p: Profile, ctx: Ctx, args: any): Result
	local no = closed(p, ctx)
	if no then
		return no
	end
	local slots: { string } = args.slots
	local seen = {}
	for _, id in slots do
		if not p.roster[id] then
			return fail("UNIT_NOT_OWNED")
		elseif seen[id] then
			return fail("DUPLICATE_UNIT")
		end
		seen[id] = true
	end
	if #slots > Teams.SIZE then
		return fail("BAD_ARGS")
	end
	p.arena.defence = table.clone(slots)
	return { ok = true, data = {} }
end

---------------------------------------------------------------------------
-- Battles
---------------------------------------------------------------------------

local function skins(packed: { string }, side: string, out: { [string]: string })
	for i, look in ArenaTeam.looks(packed) do
		if look.skin then
			out[side .. i] = look.skin
		end
	end
end

-- A Protocol.BattleTicket with a `mode` for the screen.
local function ticket(stageId: string, battleId: string, a: { string }, b: { string }, seed: number, mode: any): any
	local teamA, teamB, lift = ArenaTeam.fight(a, b)
	mode.lift = lift
	mode.skins = {}
	skins(a, "A", mode.skins)
	skins(b, "B", mode.skins)
	return {
		battleId = battleId,
		stageId = stageId,
		teamA = teamA,
		teamB = teamB,
		seed = seed,
		options = {
			opener = "B",
			manual = { A = true },
			secondSideShield = Data.SHIELD,
			pets = { A = ArenaTeam.pet(a), B = ArenaTeam.pet(b) },
		},
		mode = mode,
	}
end

local function rankedTicket(p: Profile, battle: State.Battle): Result
	local win, loss = Arena.stakes(p.arena.rating, battle.rival.rating)
	return {
		ok = true,
		data = ticket(battle.stageId, battle.id, battle.team, battle.rival.team, battle.seed, {
			kind = if battle.revenge then "REVENGE" else "RANKED",
			name = battle.rival.name,
			rating = battle.rival.rating,
			win = win,
			loss = loss,
		}),
	}
end

-- A defence this player lost and hasn't answered yet.
function Arena.canRevenge(record: Record): boolean
	return not record.attack and not record.won and not record.revenged and record.rival.userId > 0
end

function Arena.record(p: Profile, id: string): Record?
	for _, record in p.arena.history do
		if record.id == id then
			return record
		end
	end
	return nil
end

-- Starts "arena-1" to "arena-3" (the rivals on offer) or "arena-revenge-<record
-- id>", whose rival the server looks up. An undecided battle always goes first.
local function begin(p: Profile, ctx: Ctx, args: any): Result
	local no = closed(p, ctx)
	if no then
		return no
	end
	local arena = p.arena
	local open = arena.battle
	if open then
		if open.tries >= Data.TRIES then
			return fail("BATTLE_SPENT") -- the server runs `arrive`, which makes it a loss
		end
		open.tries += 1
		return rankedTicket(p, open)
	end
	local revengeId = string.match(args.stageId, "^arena%-revenge%-(.+)$")
	local rival: Rival? = args.rival
	if revengeId then
		local record = Arena.record(p, revengeId)
		if not record or not Arena.canRevenge(record) then
			return fail("NO_REVENGE")
		end
		record.revenged = true
	elseif #arena.opponents > 0 and strength(p) > arena.matched * Data.OUTGROWN then
		return fail("RIVALS_OLD") -- or a weak team could pick the rivals for a strong one
	else
		rival = arena.opponents[tonumber(string.match(args.stageId, "^arena%-(%d)$")) or 0]
	end
	if not rival or #ArenaTeam.looks(rival.team) == 0 then
		return fail("RIVAL_GONE")
	elseif arena.tickets <= 0 then
		return fail("NO_TICKETS")
	end
	local team = ArenaTeam.pack(p, Teams.active(p).slots, ctx.flags.PETS)
	if #team == 0 then
		return fail("EMPTY_TEAM")
	end
	arena.tickets -= 1
	GuildPoints.earn(p, ctx, "ARENA")
	local battle: State.Battle = {
		id = args.battleId,
		stageId = args.stageId,
		revenge = revengeId ~= nil,
		rival = rival,
		team = team,
		seed = args.seed,
		tries = 1,
	}
	arena.battle = battle
	table.insert(ctx.log, {
		name = "arena_start",
		fields = {
			kind = if battle.revenge then "REVENGE" else "RANKED",
			rival = if rival.userId == 0 then "bot" else "player",
			tier = Data.TIERS[Data.tier(arena.rating)].id,
		},
	})
	return rankedTicket(p, battle)
end

-- Ends the undecided battle. The rivals on offer change after every battle.
local function finish(p: Profile, ctx: Ctx, battle: State.Battle, won: boolean, inputs: string, rounds: number): number
	local arena = p.arena
	local win, loss = Arena.stakes(arena.rating, battle.rival.rating)
	local change = rate(p, if won then win else -loss)
	arena.battle = nil
	arena.opponents = {}
	arena.wins += if won then 1 else 0
	arena.losses += if won then 0 else 1
	log(p, {
		id = battle.id,
		at = ctx.now,
		attack = true,
		won = won,
		change = change,
		rival = battle.rival,
		team = battle.team,
		seed = battle.seed,
		inputs = inputs,
		revenged = false,
	})
	table.insert(ctx.log, {
		name = "arena_result",
		fields = {
			won = won,
			rival = if battle.rival.userId == 0 then "bot" else "player",
			tier = Data.TIERS[Data.tier(arena.rating)].id,
			rounds = rounds,
			value = change,
		},
	})
	return change
end

-- `won` and the rest come from the server's replay.
local function settle(p: Profile, ctx: Ctx, args: any): Result
	local battle = p.arena.battle
	if not battle or battle.id ~= args.battleId then
		return fail("BATTLE_NOT_FOUND")
	end
	local before = Data.tier(p.arena.rating)
	local change = finish(p, ctx, battle, args.won, Replay.pack(args.inputs), args.rounds)
	Counters.add(p, "CHASES_TRIGGERED", args.chases)
	Counters.add(p, "MAX_COMBO_REACHED", args.maxCombo)
	local reward, weekly = Data.LOSS_REWARD, false
	if args.won then
		Counters.add(p, "BATTLES_WON")
		Counters.add(p, "ARENA_WON")
		reward = Data.WIN_REWARD
		weekly = Arena.weeklyWins(p) == Data.WEEKLY_WINS
	end
	return {
		ok = true,
		data = {
			stageId = battle.stageId,
			change = change,
			rating = p.arena.rating,
			tier = Data.tier(p.arena.rating),
			tierBefore = before,
			weekly = weekly,
			granted = Ledger.grant(
				p,
				ctx,
				Tasks.merge(if weekly then { reward, Data.WEEKLY_REWARD } else { reward }),
				"arena"
			),
		},
	}
end

-- Left on purpose: a defeat, and nothing to pay.
local function giveUp(p: Profile, ctx: Ctx, args: any): Result
	local battle = p.arena.battle
	if not battle or battle.id ~= args.battleId then
		return fail("BATTLE_NOT_FOUND")
	end
	finish(p, ctx, battle, false, "", 0)
	return { ok = true, data = {} }
end

-- The player joined, or started the open battle once too often. One that broke
-- off twice isn't a crash anymore.
local function arrive(p: Profile, ctx: Ctx): Result
	local battle = p.arena.battle
	if battle and battle.tries >= Data.TRIES then
		finish(p, ctx, battle, false, "", 0)
	end
	return { ok = true, data = {} }
end

-- A friendly battle: no ticket, no rating, no reward, nothing saved.
function Arena.sparTicket(
	p: Profile,
	other: Profile,
	name: string,
	stageId: string,
	battleId: string,
	seed: number,
	pets: boolean?
): Result
	local a = ArenaTeam.pack(p, Teams.active(p).slots, pets)
	local b = ArenaTeam.pack(other, Arena.defence(other), pets)
	if #a == 0 then
		return fail("EMPTY_TEAM")
	elseif #b == 0 then
		return fail("RIVAL_GONE")
	end
	return { ok = true, data = ticket(stageId, battleId, a, b, seed, { kind = "SPAR", name = name }) }
end

---------------------------------------------------------------------------
-- Defences
---------------------------------------------------------------------------

-- Takes in what happened to the defence team while others attacked it. `board`
-- is this player's entry of Lib/ArenaBoard; asking twice changes nothing.
local function defended(p: Profile, _ctx: Ctx, args: any): Result
	local arena, board = p.arena, args.board
	local taken = arena.taken
	if board.count > taken.count then
		for i = #board.log, 1, -1 do -- oldest first
			local result = board.log[i]
			if result.n > taken.count and result.n <= board.count then
				log(p, result.record)
				arena.unseen = math.min(arena.unseen + 1, Data.HISTORY)
			end
		end
	end
	if board.season == arena.season then
		rate(p, board.change - (if taken.season == board.season then taken.change else 0))
	end
	arena.taken = { count = board.count, season = board.season, change = board.change }
	return { ok = true, data = {} }
end

-- The attacker's record of a battle, from the defender's side. Lib/ArenaBoard
-- works out the rating.
function Arena.defenceRecord(record: Record, attacker: Rival): Record
	return {
		id = record.id,
		at = record.at,
		attack = false,
		won = not record.won,
		change = 0,
		rival = attacker,
		team = record.rival.team,
		seed = record.seed,
		inputs = record.inputs,
		revenged = false,
	}
end

---------------------------------------------------------------------------
-- Watching again
---------------------------------------------------------------------------

export type Tape = { ticket: any, inputs: { any } }

-- A finished battle to play back. Nil if it was given up, or if units have
-- changed since so that it would come out differently.
function Arena.tape(record: Record): Tape?
	if record.inputs == "" then
		return nil
	end
	local a = if record.attack then record.team else record.rival.team
	local b = if record.attack then record.rival.team else record.team
	local tape = {
		ticket = ticket(`arena-replay-{record.id}`, record.id, a, b, record.seed, {
			kind = "REPLAY",
			name = record.rival.name,
		}),
		inputs = Replay.unpack(record.inputs),
	}
	local outcome: any = Replay.run(tape.ticket, tape.inputs)
	return if outcome.ok and outcome.won == (record.won == record.attack) then tape else nil
end

---------------------------------------------------------------------------

local actions: { [string]: Types.Action } = {
	setDefence = { args = { slots = "strings" }, run = setDefence }, -- none: follow the active team
	seen = {
		args = {},
		run = function(p)
			p.arena.unseen = 0
			return { ok = true, data = {} }
		end,
	},
	setOpponents = { args = { userId = "data", cards = "data" }, internal = true, run = setOpponents },
	begin = {
		args = { stageId = "string", battleId = "string", seed = "number", rival = "data?" },
		internal = true,
		run = begin,
	},
	settle = {
		args = {
			battleId = "string",
			won = "boolean",
			maxCombo = "number",
			chases = "number",
			rounds = "number",
			inputs = "data",
		},
		internal = true,
		run = settle,
	},
	giveUp = { args = { battleId = "string" }, internal = true, run = giveUp },
	arrive = { args = {}, internal = true, run = arrive },
	defended = { args = { board = "data" }, internal = true, run = defended },
}

Arena.actions = actions

return Arena
