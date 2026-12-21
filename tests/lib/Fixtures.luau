--!strict
-- Helpers for building small, controlled battles in tests.

local BattleSim = require("../../src/shared/BattleSim")
local Types = require("../../src/shared/BattleSim/Types")

local Fixtures = {}

-- A plain move: optional extra effects after DAMAGE (mult 1).
function Fixtures.move(slot: Types.KitSlot, fields: { [string]: any }?): Types.MoveDef
	local move: { [string]: any } = {
		id = "test_" .. string.lower(slot),
		name = "Test " .. slot,
		slot = slot,
		target = if slot == "CHASE" then nil else "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1 } },
	}
	if fields then
		for k, v in fields do
			move[k] = v
		end
	end
	return move :: any
end

-- A neutral unit: huge HP, 100 ATK, 0 DEF, 0 crit, WIND element, no chase triggers.
function Fixtures.unit(fields: { [string]: any }?): Types.UnitSnapshot
	local f = fields or {}
	local stats = { hp = 100000, atk = 100, def = 0, critRate = 0, critDmg = 1.5 }
	if f.stats then
		for k, v in f.stats do
			(stats :: any)[k] = v
		end
	end
	local kit = {
		ATTACK = Fixtures.move("ATTACK"),
		SKILL = Fixtures.move("SKILL"),
		ULT = Fixtures.move("ULT"),
		CHASE = Fixtures.move("CHASE", { triggers = {} }),
	}
	if f.kit then
		for k, v in f.kit do
			(kit :: any)[k] = v
		end
	end
	return {
		defId = f.defId or "dummy",
		name = f.name or "Dummy",
		element = f.element or "WIND",
		stats = stats,
		kit = kit,
		passive = f.passive,
	}
end

function Fixtures.dummies(n: number): Types.TeamSnapshot
	local team = {}
	for i = 1, n do
		team[i] = Fixtures.unit()
	end
	return team
end

-- Events of one type, in order.
function Fixtures.ofType(events: { Types.Event }, eventType: string): { Types.Event }
	local out = {}
	for _, e in events do
		if e.type == eventType then
			table.insert(out, e)
		end
	end
	return out
end

-- Steps until `unitId` is waiting for input (manual sides) and returns all events.
function Fixtures.stepUntilAwaiting(state: Types.BattleState, unitId: string, limit: number?): { Types.Event }
	local all = {}
	for _ = 1, limit or 100 do
		local events, awaiting = BattleSim.step(state)
		table.move(events, 1, #events, #all + 1, all)
		if awaiting and awaiting.unitId == unitId then
			return all
		end
		if awaiting then
			-- Another manual unit: just basic attack its first legal target.
			local action = awaiting.actions[1]
			local more = BattleSim.step(state, { slot = action.slot, targetId = action.targets[1] })
			table.move(more, 1, #more, #all + 1, all)
		end
		if state.phase == "ENDED" then
			break
		end
	end
	error(`unit {unitId} never became active`)
end

-- Deterministic text form of an event log, for replay comparisons.
function Fixtures.serialize(events: { Types.Event }): string
	local function encode(v: any): string
		if type(v) ~= "table" then
			return tostring(v)
		end
		local keys = {}
		for k in v do
			table.insert(keys, tostring(k))
		end
		table.sort(keys)
		local parts = {}
		for _, k in keys do
			local raw = v[k]
			if raw == nil then
				raw = v[tonumber(k)]
			end
			table.insert(parts, k .. "=" .. encode(raw))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	local lines = {}
	for _, e in events do
		table.insert(lines, encode(e))
	end
	return table.concat(lines, "\n")
end

return Fixtures
