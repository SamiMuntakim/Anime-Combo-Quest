--!strict
-- The effect interpreter: turns a MoveDef's effect list into state changes and
-- events. Damage, healing, shields, statuses, combo states, cleanse, taunt, guard.

local Config = require("./Config")
local Log = require("./Log")
local Query = require("./Query")
local Rng = require("./Rng")
local Statuses = require("./Statuses")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit
type MoveDef = Types.MoveDef
type Effect = Types.Effect

local Effects = {}

export type Context = {
	combo: number, -- running hit count of the current chain
	hitBy: { [string]: string }?, -- target id -> first attacker id this turn (for Counterattack); nil = don't record
	multScale: number, -- 1, or Config.COUNTER_MULT for counters
	skipCombo: boolean, -- counters never apply combo states
}

function Effects.newContext(): Context
	return { combo = 0, hitBy = {}, multScale = 1, skipCombo = false }
end

---------------------------------------------------------------------------
-- HP changes
---------------------------------------------------------------------------

-- Shield first, then HP. Returns the amount the shield absorbed.
local function applyDamage(state: BattleState, unit: Unit, amount: number): number
	local absorbed = 0
	local shield = unit.statuses.SHIELD
	if shield then
		absorbed = math.min(shield.value, amount)
		shield.value -= absorbed
		if shield.value <= 0 then
			Statuses.remove(state, unit, "SHIELD", "SHIELD_BROKEN")
		end
	end
	unit.hp = math.max(0, unit.hp - (amount - absorbed))
	return absorbed
end

function Effects.checkDefeat(state: BattleState, unit: Unit)
	if unit.alive and unit.hp <= 0 then
		unit.alive = false
		unit.hp = 0
		unit.comboState = nil
		table.clear(unit.statuses)
		Log.emit(state, "UNIT_DEFEATED", { unit = unit.id })
	end
end

-- Damage that doesn't come from a hit (Burn, Poison).
function Effects.applyTickDamage(state: BattleState, unit: Unit, amount: number, status: string)
	local absorbed = applyDamage(state, unit, amount)
	Log.emit(state, "STATUS_TICK", {
		target = unit.id,
		status = status,
		damage = amount,
		shieldAbsorbed = absorbed,
		hp = unit.hp,
	})
	Effects.checkDefeat(state, unit)
end

function Effects.heal(state: BattleState, unit: Unit, amount: number, source: string?)
	if not unit.alive then
		return
	end
	local healed = math.min(math.floor(amount), unit.maxHp - unit.hp)
	unit.hp += healed
	Log.emit(state, "HEAL_APPLIED", { target = unit.id, amount = healed, hp = unit.hp, source = source })
end

local function findGuardian(state: BattleState, target: Unit): Unit?
	for _, ally in Query.allies(state, target) do
		local guard = ally.statuses.GUARD
		if ally ~= target and guard and guard.allyId == target.id then
			return ally
		end
	end
	return nil
end

-- Splits `total` across the move's cosmetic hits (remainder on the last hit).
local function dealHits(
	state: BattleState,
	attacker: Unit,
	target: Unit,
	total: number,
	hits: number,
	isCrit: boolean,
	isGlancing: boolean,
	ctx: Context
)
	local guardian = findGuardian(state, target)
	if guardian then
		local share = math.floor(total * Config.GUARD_SHARE)
		total -= share
		local absorbed = applyDamage(state, guardian, share)
		Log.emit(state, "GUARD_REDIRECT", {
			guardian = guardian.id,
			ally = target.id,
			damage = share,
			shieldAbsorbed = absorbed,
			hp = guardian.hp,
		})
		Effects.checkDefeat(state, guardian)
	end

	local n = math.max(1, hits)
	local per = math.floor(total / n)
	local remainder = total - per * n
	for i = 1, n do
		if not target.alive then
			break
		end
		local damage = per + (if i == n then remainder else 0)
		local absorbed = applyDamage(state, target, damage)
		Log.emit(state, "HIT_LANDED", {
			attacker = attacker.id,
			target = target.id,
			hitIndex = i,
			totalHits = n,
			damage = damage,
			shieldAbsorbed = absorbed,
			isCrit = isCrit,
			isGlancing = isGlancing,
			hp = target.hp,
		})
		Effects.checkDefeat(state, target)
	end

	local hitBy = ctx.hitBy
	if hitBy and hitBy[target.id] == nil then
		hitBy[target.id] = attacker.id
	end
end

-- ATK × mult × K/(K+DEF) × element × crit × passive bonuses.
function Effects.computeDamage(
	state: BattleState,
	attacker: Unit,
	target: Unit,
	mult: number,
	ctx: Context,
	ignoreDef: boolean?
): (number, boolean, boolean)
	local relation = Query.elementRelation(attacker.element, target.element)
	local isGlancing = relation < 0
	local passive = attacker.passive

	local isCrit = false
	if not isGlancing then
		local critChance = attacker.stats.critRate
		if relation > 0 then
			critChance += Config.ELEMENT_ADV_CRIT
		end
		if passive and passive.critRateVsComboState and target.comboState then
			critChance += passive.critRateVsComboState
		end
		-- Always exactly one draw per hit target, so the draw order never depends on stats.
		isCrit = Rng.chance(state.rng, critChance)
	end

	local damage = Query.effectiveAtk(attacker) * mult * ctx.multScale
	if not ignoreDef then
		damage *= Config.K / (Config.K + Query.effectiveDef(target))
	end
	if relation > 0 then
		damage *= Config.ELEMENT_ADV_DAMAGE
	elseif isGlancing then
		damage *= Config.GLANCE_DAMAGE
	end
	if isCrit then
		damage *= attacker.stats.critDmg
	end
	if passive and passive.damageVsStatus then
		local bonus = 0
		for _, id in Statuses.ORDER do
			local b = passive.damageVsStatus[id]
			if b and target.statuses[id] then
				bonus += b
			end
		end
		damage *= 1 + bonus
	end
	return math.max(Config.MIN_DAMAGE, math.floor(damage)), isCrit, isGlancing
end

---------------------------------------------------------------------------
-- Targets
---------------------------------------------------------------------------

-- Everything the move hits, primary first.
function Effects.resolveTargets(state: BattleState, caster: Unit, move: MoveDef, primary: Unit): { Unit }
	local rule = move.target
	if move.slot == "CHASE" or rule == "SINGLE_ENEMY" or rule == "SINGLE_ALLY" or rule == nil then
		return { primary }
	elseif rule == "AOE_ENEMY" or rule == "AOE_ALLY" then
		local side = if rule == "AOE_ENEMY" then Query.other(caster.side) else caster.side
		local out = { primary }
		for _, unit in Query.living(state, side) do
			if unit ~= primary then
				table.insert(out, unit)
			end
		end
		return out
	end
	return { primary } -- SELF / LOWEST_HP_ALLY: primary was already chosen
end

local DEFAULT_SCOPE: { [Types.EffectOp]: Types.Scope } = {
	DAMAGE = "TARGETS",
	HEAL = "TARGETS",
	SHIELD = "TARGETS",
	STATUS = "TARGETS",
	CLEANSE = "TARGETS",
	COMBO = "PRIMARY",
	TAUNT = "SELF",
	GUARD = "LOWEST_HP_ALLY",
	ULT_CHARGE = "SELF",
}

local function scopeUnits(state: BattleState, caster: Unit, effect: Effect, primary: Unit, targets: { Unit }): { Unit }
	local scope = effect.scope or DEFAULT_SCOPE[effect.op]
	if scope == "TARGETS" then
		return targets
	elseif scope == "PRIMARY" then
		return { primary }
	elseif scope == "SELF" then
		return { caster }
	elseif scope == "ALLIES" then
		return Query.allies(state, caster)
	else -- LOWEST_HP_ALLY (GUARD never guards the caster itself)
		local exclude = if effect.op == "GUARD" then caster.id else nil
		local ally = Query.lowestHpAlly(state, caster, exclude)
		return if ally then { ally } else {}
	end
end

---------------------------------------------------------------------------
-- Execute
---------------------------------------------------------------------------

-- Runs every effect of `move`. Returns the combo state it applied to the
-- primary target, if any (that's what starts or continues a chain).
function Effects.executeMove(
	state: BattleState,
	caster: Unit,
	move: MoveDef,
	primary: Unit,
	ctx: Context
): Types.ComboState?
	local targets = Effects.resolveTargets(state, caster, move, primary)
	local applied: Types.ComboState? = nil
	local passive = caster.passive

	-- Dodge uses itself up to avoid one whole enemy move: damage, statuses and combo state.
	local dodged: { [Unit]: boolean } = {}
	for _, target in targets do
		if target.alive and target.side ~= caster.side and target.statuses.DODGE then
			target.statuses.DODGE = nil
			dodged[target] = true
			Log.emit(state, "MOVE_DODGED", { target = target.id, attacker = caster.id })
		end
	end

	for _, effect in move.effects do
		local op = effect.op
		local recipients: { Unit } = {}
		for _, unit in scopeUnits(state, caster, effect, primary, targets) do
			if not dodged[unit] then
				table.insert(recipients, unit)
			end
		end

		if op == "DAMAGE" then
			for _, target in recipients do
				if target.alive then
					local total, isCrit, isGlancing =
						Effects.computeDamage(state, caster, target, effect.mult or 1, ctx, effect.ignoreDef)
					dealHits(state, caster, target, total, move.hits, isCrit, isGlancing, ctx)
				end
			end
		elseif op == "HEAL" or op == "SHIELD" then
			for _, target in recipients do
				if target.alive then
					local base = if effect.scale == "MAX_HP" then target.maxHp else Query.effectiveAtk(caster)
					local amount = base * (effect.mult or 1)
					if op == "HEAL" then
						if passive and passive.healingPct then
							amount *= 1 + passive.healingPct
						end
						Effects.heal(state, target, amount, caster.id)
					else
						Statuses.apply(state, target, "SHIELD", {
							duration = effect.duration,
							value = math.floor(amount),
							sourceId = caster.id,
						})
					end
				end
			end
		elseif op == "STATUS" then
			local status = effect.status :: Types.StatusId
			for _, target in recipients do
				if target.alive then
					local chance = effect.chance or 1
					if chance >= 1 or Rng.chance(state.rng, chance) then
						Statuses.apply(state, target, status, {
							duration = effect.duration,
							value = if status == "BURN"
								then math.floor(Query.effectiveAtk(caster) * Config.BURN_ATK_MULT)
								else 0,
							sourceId = caster.id,
							maxStacks = if passive then passive.poisonMaxStacks else nil,
						})
					end
				end
			end
		elseif op == "COMBO" then
			local comboState = effect.state :: Types.ComboState
			if not ctx.skipCombo and primary.alive and not dodged[primary] then
				if Query.isImmuneToCombo(primary, comboState) then
					Log.emit(state, "COMBO_STATE_BLOCKED", { target = primary.id, state = comboState })
				else
					primary.comboState = comboState
					applied = comboState
					Log.emit(state, "COMBO_STATE_APPLIED", { target = primary.id, state = comboState, by = caster.id })
				end
			end
		elseif op == "CLEANSE" then
			for _, target in recipients do
				if target.alive then
					Statuses.cleanse(state, target, effect.count or 1)
				end
			end
		elseif op == "TAUNT" then
			for _, target in recipients do
				Statuses.apply(state, target, "TAUNT", { duration = effect.duration, sourceId = caster.id })
			end
		elseif op == "ULT_CHARGE" then
			for _, target in recipients do
				target.cooldowns.ULT = math.max(0, target.cooldowns.ULT - (effect.count or 1))
			end
		elseif op == "GUARD" then
			local ally = recipients[1]
			if ally then
				Statuses.apply(state, caster, "GUARD", {
					duration = effect.duration,
					sourceId = caster.id,
					allyId = ally.id,
				})
			end
		end
	end

	return applied
end

return Effects
