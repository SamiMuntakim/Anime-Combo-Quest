--!strict
-- What a team's chain looks like, and the best order for the units a player
-- owns. Nothing here knows the chase rules: it plays round 1 against the
-- training dummy in BattleSim, on Auto, and reads the event log.

local BattleSim = require("../BattleSim")
local Snapshot = require("../Content/Snapshot")
local Stages = require("../Data/Stages")
local Types = require("./Types")
local Units = require("../Data/Units")

export type Link = { slot: number, trigger: string, moveId: string } -- who chased, and on which state
export type Play = {
	slot: number, -- who acted
	action: string, -- "ATTACK" | "SKILL" | "ULT"
	moveId: string,
	links: { Link },
	hits: number, -- the whole chain, the first move included
	leaves: string?, -- the state the last move left, for a longer chain to pick up
}

local TeamChain = {}

local SEED = 1
local SIZE = 4
local DUMMY = Snapshot.enemies(Stages.get("dummy") :: any)

local function slotOf(unitId: string): number
	return tonumber(string.sub(unitId, 2)) :: number
end

-- Every action the team takes in round 1 on Auto, in order.
function TeamChain.round(team: BattleSim.TeamSnapshot): { Play }
	local plays: { Play } = {}
	if #team == 0 then
		return plays
	end
	local state = BattleSim.new(team, DUMMY, SEED, { opener = "A", maxRounds = 1 })
	local play: Play? = nil
	while state.phase ~= "ENDED" do
		for _, e in (BattleSim.step(state)) do
			if e.type == "ACTION_CAST" then
				play = nil
				if string.sub(e.caster, 1, 1) == "A" then
					local hits = team[slotOf(e.caster)].kit[e.slot :: any].hits
					local new: Play =
						{ slot = slotOf(e.caster), action = e.slot, moveId = e.moveId, links = {}, hits = hits }
					play = new
					table.insert(plays, new)
				end
			elseif play and e.type == "CHASE_TRIGGERED" then
				table.insert(play.links, { slot = slotOf(e.chaser), trigger = e.trigger, moveId = e.moveId })
				play.hits, play.leaves = e.comboCount, nil
			elseif play and e.type == "COMBO_STATE_APPLIED" then
				play.leaves = e.state
			end
		end
	end
	return plays
end

-- The longest chain of the round; the earlier one if two are equal. Nil for an
-- empty team.
function TeamChain.best(team: BattleSim.TeamSnapshot): Play?
	local best: Play? = nil
	for _, play in TeamChain.round(team) do
		if
			not best
			or #play.links > #best.links
			or (#play.links == #best.links and #play.links > 0 and play.hits > best.hits)
		then
			best = play
		end
	end
	return best
end

-- The hits of that chain, 0 when nobody jumps in: the number the chain strip shows.
function TeamChain.hits(team: BattleSim.TeamSnapshot): number
	local best = TeamChain.best(team)
	return if best and #best.links > 0 then best.hits else 0
end

---------------------------------------------------------------------------
-- Build a chain
---------------------------------------------------------------------------

export type Suggestion = { slots: { string }, hits: number, sustain: boolean }

-- Units tried. Trying every order of four grows fast, so a big roster is cut to
-- its strongest units.
local TRIED = 8
-- A team that can heal or guard may have a chain this much shorter.
local SUSTAIN_WORTH = 0.75

local function sustains(unitId: string): boolean
	local role = Units.byId[unitId].role
	return role == "HEALER" or role == "TANK"
end

local function candidates(p: Types.Profile): { string }
	local owned: { { id: string, power: number } } = {}
	for unitId in p.roster do
		table.insert(owned, { id = unitId, power = Snapshot.unitPower(p, unitId) })
	end
	table.sort(owned, function(a: { id: string, power: number }, b: { id: string, power: number }): boolean
		return if a.power == b.power then a.id < b.id else a.power > b.power
	end)
	local out, helped = {}, false
	for _, unit in owned do
		-- The last place is kept for someone who can heal or guard.
		local last = #out == TRIED - 1 and not helped
		if #out < TRIED and (not last or sustains(unit.id)) then
			table.insert(out, unit.id)
			helped = helped or sustains(unit.id)
		end
	end
	return out
end

-- The team and order with the best chain for its power. Keeps a healer or tank
-- if that doesn't cost much. `breathe` is called now and then, so a client can
-- spread the work over frames.
function TeamChain.build(p: Types.Profile, breathe: (() -> ())?): Suggestion?
	local pool = candidates(p)
	local snapshots, powers = {}, {}
	for _, unitId in pool do
		snapshots[unitId] = Snapshot.fromProfile(p, unitId)
		powers[unitId] = Snapshot.unitPower(p, unitId)
	end
	local size = math.min(SIZE, #pool)
	if size == 0 then
		return nil
	end
	local best: { [boolean]: { slots: { string }, hits: number, score: number } } = {}
	local tried = 0
	local picked: { string } = {}
	local function try()
		tried += 1
		if breathe and tried % 20 == 0 then
			breathe()
		end
		local team, power, sustain = {}, 0, false
		for i, unitId in picked do
			team[i] = snapshots[unitId]
			power += powers[unitId]
			sustain = sustain or sustains(unitId)
		end
		local play = TeamChain.best(team)
		local hits = if play and #play.links > 0 then play.hits else 0
		local score = (hits + 1) * power
		local held = best[sustain]
		if not held or score > held.score then
			best[sustain] = { slots = table.clone(picked), hits = hits, score = score }
		end
	end
	local function pick()
		if #picked == size then
			try()
			return
		end
		for _, unitId in pool do
			if not table.find(picked, unitId) then
				table.insert(picked, unitId)
				pick()
				table.remove(picked)
			end
		end
	end
	pick()
	local safe, bold = best[true], best[false]
	local useSafe = safe ~= nil and (bold == nil or safe.score >= bold.score * SUSTAIN_WORTH)
	local chosen = if useSafe then safe else bold
	local slots = chosen.slots
	for i = size + 1, SIZE do
		slots[i] = ""
	end
	return { slots = slots, hits = chosen.hits, sustain = useSafe }
end

return table.freeze(TeamChain)
