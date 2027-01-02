--!strict
-- Plays a finished battle again from its ticket and the player's inputs. The
-- server pays out from this result and never from anything the client claims.
--
-- `inputs` holds one { slot, targetId? } per player turn that could act, in
-- order. Auto turns are in there too: the client sends what Auto picked.

local BattleSim = require("../BattleSim")
local Errands = require("./Errands")
local Protocol = require("../Net/Protocol")

export type Outcome = {
	ok: true,
	won: boolean,
	maxCombo: number, -- longest chain by the player's team, in hits
	chases: number, -- by the player's team
	alliesLost: number,
	rounds: number,
	turns: number,
	damage: number, -- HP the enemy team (in raids: the boss) is down by at the end, healing counted
	hp: { number }, -- by slot of the player's team: the share of max HP left, 0 for fallen
	links: { string }, -- who of the player's team chased whose hit (Meta/Errands.link), each once
	minSeconds: number, -- a real client can't play it back faster than this
}
export type Input = { slot: string, targetId: string? }
export type Failure = { ok: false, err: string }

local Replay = {}

-- In skip mode at 3x speed the client waits about 0.07 s a turn (Player.luau);
-- this leaves room for clocks that disagree a little.
Replay.MIN_SECONDS_PER_TURN = 0.05

local TEAM = 4
local MOST_TURNS = 2 -- of one unit in a round, however fast it is
local SLOTS = { ATTACK = true, SKILL = true, ULT = true }

-- The sim checks that a target is legal, but ignores one given to a move that
-- picks its own, so that is refused here.
local function legal(awaiting: BattleSim.Awaiting, input: any): boolean
	if type(input) ~= "table" or not SLOTS[input.slot] then
		return false
	end
	for _, action in awaiting.actions do
		if action.slot == input.slot then
			if #action.targets == 0 then
				return input.targetId == nil
			end
			return table.find(action.targets, input.targetId) ~= nil
		end
	end
	return false
end

local function isPlayer(unitId: string): boolean
	return string.sub(unitId, 1, 1) == "A"
end

-- A raid boss may have a helper, whose HP is nobody's business but its own.
local function enemyHp(state: BattleSim.BattleState, bossOnly: boolean): number
	local total = 0
	for slot, id in state.sides.B do
		total += if bossOnly and slot > 1 then 0 else state.units[id].hp
	end
	return total
end

local function play(ticket: Protocol.BattleTicket, inputs: { any }): Outcome | Failure
	local options = table.clone(ticket.options)
	options.manual = { A = true }
	local state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, options)
	local maxCombo, chases, used = 0, 0, 0
	local links: { string } = {}
	local last = "" -- the unit whose hit is chased next
	local raid = ticket.mode ~= nil and (ticket.mode.kind == "RAID" or ticket.mode.kind == "GUILD")
	local before = enemyHp(state, raid)
	local awaiting: BattleSim.Awaiting? = nil
	-- Always ends: the sim stops at its round limit, and a waiting turn either
	-- gets a legal input or returns.
	while state.phase ~= "ENDED" do
		local input = nil
		if awaiting then
			used += 1
			input = inputs[used]
			if input == nil then
				return { ok = false, err = "MISSING_INPUT" }
			elseif not legal(awaiting, input) then
				return { ok = false, err = "ILLEGAL_INPUT" }
			end
			input = { slot = input.slot, targetId = input.targetId }
		end
		local events
		events, awaiting = BattleSim.step(state, input)
		for _, e in events do
			if e.type == "ACTION_CAST" then
				last = e.caster
			elseif e.type == "CHASE_TRIGGERED" and isPlayer(e.chaser) then
				chases += 1
				maxCombo = math.max(maxCombo, e.comboCount)
				local link = Errands.link(state.units[last].defId, state.units[e.chaser].defId)
				if not table.find(links, link) then
					table.insert(links, link)
				end
				last = e.chaser
			elseif e.type == "TEAM_FINISH" and isPlayer(e.unit) then
				maxCombo = math.max(maxCombo, e.comboCount)
			end
		end
	end
	if used < #inputs then
		return { ok = false, err = "EXTRA_INPUT" }
	end
	local alliesLost = 0
	local hp = {}
	for slot, id in state.sides.A do
		local unit = state.units[id]
		hp[slot] = if unit.alive then unit.hp / unit.maxHp else 0
		if not unit.alive then
			alliesLost += 1
		end
	end
	return {
		ok = true,
		won = state.winner == "A",
		maxCombo = maxCombo,
		chases = chases,
		alliesLost = alliesLost,
		rounds = state.round,
		turns = state.turnCount,
		damage = before - enemyHp(state, raid),
		hp = hp,
		links = links,
		minSeconds = state.turnCount * Replay.MIN_SECONDS_PER_TURN,
	}
end

local LETTER = { ATTACK = "A", SKILL = "S", ULT = "U" }
local SLOT: { [string]: string } = { A = "ATTACK", S = "SKILL", U = "ULT" }

-- Inputs as text to save, three letters each: "SB2" is the Skill on B2, "U--"
-- an Ult that picks its own target. Only for inputs that `run` accepted.
function Replay.pack(inputs: { any }): string
	local out: { string } = {}
	for i, input in inputs do
		out[i] = LETTER[input.slot] .. (input.targetId or "--")
	end
	return table.concat(out)
end

function Replay.unpack(text: string): { Input }
	local out: { Input } = {}
	for i = 1, #text, 3 do
		local target = string.sub(text, i + 1, i + 2)
		table.insert(out, {
			slot = SLOT[string.sub(text, i, i)],
			targetId = if target == "--" then nil else target,
		})
	end
	return out
end

function Replay.run(ticket: Protocol.BattleTicket, inputs: any): Outcome | Failure
	if type(inputs) ~= "table" then
		return { ok = false, err = "BAD_INPUTS" }
	end
	local maxRounds = ticket.options.maxRounds or BattleSim.Config.MAX_ROUNDS
	if #inputs > maxRounds * TEAM * MOST_TURNS then
		return { ok = false, err = "EXTRA_INPUT" }
	end
	local ok, result = pcall(play, ticket, inputs)
	return if ok then result else { ok = false, err = "REPLAY_FAILED" }
end

return table.freeze(Replay)
