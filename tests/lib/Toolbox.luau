--!strict
-- Random battles that use everything of the enemy toolbox at once: phases, battlefield
-- rules, enemy passives, Freeze, Sleep and Mark. For the fuzz and replay tests.

local BattleSim = require("../../src/shared/BattleSim")
local Rng = require("../../src/shared/BattleSim/Rng")
local Types = require("../../src/shared/BattleSim/Types")

type Rng = Rng.RngState

local Toolbox = {}

local STATUSES: { Types.StatusId } = {
	"FREEZE",
	"SLEEP",
	"MARK",
	"BURN",
	"POISON",
	"STUN",
	"CHARM",
	"SILENCE",
	"DEFENSE_DOWN",
	"ATTACK_UP",
	"COUNTERATTACK",
	"DODGE",
	"REGEN",
}
local SCOPES: { Types.Scope } =
	{ "TARGETS", "SELF", "ALLIES", "LOWEST_HP_ALLY", "ENEMIES", "LOWEST_HP_ENEMY", "RANDOM_ENEMY" }
local ON: { Types.PulseTarget } = { "ALL", "A", "B", "FRONT", "BACK", "RANDOM", "RANDOM_EACH", "LOWEST", "LOWEST_EACH" }

local function pick<T>(rng: Rng, list: { T }): T
	return list[Rng.int(rng, 1, #list)]
end

local function maybe<T>(rng: Rng, chance: number, make: () -> T): T?
	return if Rng.chance(rng, chance) then make() else nil
end

-- One or two things a passive, phase or pulse does.
local function effects(rng: Rng, scoped: boolean): { Types.Effect }
	local out: { Types.Effect } = {}
	for i = 1, Rng.int(rng, 1, 2) do
		local scope = if scoped then pick(rng, SCOPES) else nil
		local roll = Rng.int(rng, 1, 7)
		out[i] = if roll == 1
			then { op = "DAMAGE", scale = "MAX_HP", mult = 0.04, scope = scope }
			elseif roll == 2 then { op = "HEAL", scale = "MAX_HP", mult = 0.05, scope = scope }
			elseif roll == 3 then { op = "SHIELD", scale = "MAX_HP", mult = 0.1, scope = scope }
			elseif roll == 4 then { op = "CLEANSE", count = 2, scope = scope }
			elseif roll == 5 then { op = "ULT_CHARGE", count = 1 }
			else { op = "STATUS", status = pick(rng, STATUSES), chance = 0.7, scope = scope }
	end
	return out
end

function Toolbox.passive(rng: Rng, allies: { string }): Types.PassiveDef
	local out: Types.PassiveDef = {
		id = "toolbox",
		name = "Toolbox",
		damageCap = maybe(rng, 0.2, function()
			return 0.15
		end),
		protects = maybe(rng, 0.2, function()
			return { ally = maybe(rng, 0.5, function()
				return pick(rng, allies)
			end), share = 0.5 }
		end),
		immuneStatuses = maybe(rng, 0.2, function()
			return { pick(rng, STATUSES), pick(rng, STATUSES) }
		end),
		reviveAlly = maybe(rng, 0.3, function()
			return { hp = 0.3 }
		end),
		onAllyDefeated = maybe(rng, 0.3, function()
			return effects(rng, true)
		end),
		onStatusReceived = maybe(rng, 0.3, function(): any
			return { effects = effects(rng, true) }
		end),
		onChained = maybe(rng, 0.3, function()
			return { chases = Rng.int(rng, 1, 3), effects = effects(rng, true) }
		end),
		onTurns = maybe(rng, 0.3, function()
			return { every = Rng.int(rng, 1, 3), effects = effects(rng, true) }
		end),
		phases = maybe(rng, 0.5, function()
			local phases: { Types.PhaseDef } = {}
			for i, below in { 0.7, 0.35 } do
				phases[i] = {
					below = below,
					name = `Phase {i}`,
					holds = Rng.chance(rng, 0.5),
					effects = effects(rng, true),
				}
			end
			return phases
		end),
		lastStand = maybe(rng, 0.1, function()
			return effects(rng, true)
		end),
	}
	return out
end

function Toolbox.field(rng: Rng): Types.FieldDef
	return {
		id = "toolbox",
		name = "Toolbox",
		text = "Everything at once.",
		pulses = {
			{ every = Rng.int(rng, 1, 3), on = pick(rng, ON), effects = effects(rng, false) },
			{ every = 2, from = 1, on = pick(rng, ON), effects = effects(rng, false) },
		},
		stats = { { element = "FIRE", atk = 0.2 }, { side = "B", hp = 0.1, def = -0.2 } },
		healing = maybe(rng, 0.5, function()
			return -0.5
		end),
		chases = maybe(rng, 0.3, function()
			return 2
		end),
		chainLimit = maybe(rng, 0.3, function()
			return Rng.int(rng, 1, 3)
		end),
		longChain = maybe(rng, 0.5, function()
			return { from = 2, bonus = 0.3 }
		end),
		ultFrom = maybe(rng, 0.3, function()
			return 3
		end),
	}
end

-- Gives a team (Snapshot.team) the toolbox: passives, and a new status on every Skill and Chase.
function Toolbox.equip(rng: Rng, team: Types.TeamSnapshot)
	local allies = {}
	for i, unit in team do
		allies[i] = unit.defId
	end
	for i, unit in team do
		unit.passive = Toolbox.passive(rng, allies)
		if i == 1 and #team > 1 and Rng.chance(rng, 0.3) then
			(unit.passive :: Types.PassiveDef).immuneWhile = { ally = allies[2] }
		end
		for _, slot in { "SKILL", "CHASE" } :: { Types.KitSlot } do
			local move = unit.kit[slot]
			if move then
				move = table.clone(move)
				move.effects = table.clone(move.effects)
				local extra: Types.Effect = {
					op = "STATUS",
					status = STATUSES[Rng.int(rng, 1, 3)],
					scope = if slot == "SKILL" then "RANDOM_ENEMY" else nil,
				}
				table.insert(move.effects, extra)
				unit.kit[slot] = move
			end
		end
	end
end

-- Options for one battle.
function Toolbox.options(rng: Rng): BattleSim.BattleOptions
	return {
		opener = if Rng.chance(rng, 0.5) then "A" else "B",
		field = maybe(rng, 0.7, function()
			return Toolbox.field(rng)
		end),
	}
end

return Toolbox
