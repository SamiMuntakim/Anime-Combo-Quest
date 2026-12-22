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
	isPassive: boolean, -- triggered effects can't be dodged and never set off onKill
}

function Effects.newContext(): Context
	return { combo = 0, hitBy = {}, multScale = 1, skipCombo = false, isPassive = false }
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
	local hp = math.max(0, unit.hp - (amount - absorbed))
	local passive = unit.passive
	if hp <= 0 and unit.alive and passive and passive.lastStand then
		if unit.lastStandTurn == nil then
			unit.lastStandTurn = state.turnCount
			unit.lastStandPending = true
		end
		if unit.lastStandTurn == state.turnCount then
			hp = 1
		end
	end
	unit.hp = hp
	return absorbed
end

function Effects.checkDefeat(state: BattleState, unit: Unit)
	if unit.alive and unit.hp <= 0 then
		unit.alive = false
		unit.hp = 0
		unit.comboState = nil
		table.clear(unit.statuses)
		Log.emit(state, "UNIT_DEFEATED", { unit = unit.id })
	elseif unit.lastStandPending then
		unit.lastStandPending = nil
		local passive = unit.passive :: Types.PassiveDef
		Effects.runPassive(state, unit, passive.lastStand :: { Effect }, unit)
	end
end

-- Takes the unit's other form until the end of its `turns`-th turn after this one.
function Effects.transform(state: BattleState, unit: Unit, turns: number)
	local form = unit.form
	if not form or not unit.alive then
		return
	end
	unit.kit, unit.formId = form.kit, form.id
	unit.formTurns = turns + 1 -- the turn that is running ends too
	Log.emit(state, "FORM_STARTED", { unit = unit.id, form = form.id, name = form.name, turns = turns })
end

-- Counts one of the unit's turns off its other form, and changes it back after the last.
function Effects.countDownForm(state: BattleState, unit: Unit)
	local left = unit.formTurns
	if not left or not unit.alive then
		return
	end
	unit.formTurns = left - 1
	if left <= 1 then
		Log.emit(state, "FORM_ENDED", { unit = unit.id, form = unit.formId })
		unit.kit, unit.formId, unit.formTurns = unit.ownKit, nil, nil
	end
end

-- Runs a passive's triggered effects. `other` is who set it off, or the unit itself.
function Effects.runPassive(state: BattleState, unit: Unit, effects: { Effect }, other: Unit)
	local passive = unit.passive :: Types.PassiveDef
	Log.emit(state, "PASSIVE_TRIGGERED", { unit = unit.id, passiveId = passive.id, name = passive.name })
	local ctx = Effects.newContext()
	ctx.skipCombo = true
	ctx.hitBy = nil
	ctx.isPassive = true
	Effects.executeMove(state, unit, {
		id = passive.id,
		name = passive.name,
		slot = "ATTACK",
		target = "SELF", -- hits only `other`
		hits = 0,
		effects = effects,
	}, other, ctx)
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

-- Returns how much of the healing went past full HP.
function Effects.heal(state: BattleState, unit: Unit, amount: number, source: string?): number
	if not unit.alive then
		return 0
	end
	for _, status in if unit.passive then unit.passive.noHealingWith or {} else {} do
		if unit.statuses[status] then
			return 0
		end
	end
	local total = math.floor(amount * (1 + (unit.healing or 0)))
	local healed = math.min(total, unit.maxHp - unit.hp)
	unit.hp += healed
	Log.emit(state, "HEAL_APPLIED", { target = unit.id, amount = healed, hp = unit.hp, source = source })
	return total - healed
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
	effect: Effect,
	ctx: Context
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
		if effect.sureVs and target.statuses[effect.sureVs] then
			isCrit = true
		end
	end

	local damage = Query.effectiveAtk(attacker) * (effect.mult or 1) * ctx.multScale
	if effect.missingHpBonus then
		damage *= 1 + effect.missingHpBonus * (1 - attacker.hp / attacker.maxHp)
	end
	if not effect.ignoreDef then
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
	local lowHp = if passive then passive.damageVsLowHp else nil
	if lowHp and target.hp / target.maxHp < lowHp.below then
		damage *= 1 + lowHp.bonus
	end
	local missing = if passive then passive.damagePerMissingHp else nil
	if missing then
		-- The small extra keeps exactly 15% from counting as a little less.
		local steps = math.floor((attacker.maxHp - attacker.hp) / (missing.step * attacker.maxHp) + 1e-9)
		damage *= 1 + math.min(missing.max, missing.bonus * steps)
	end
	if target.statuses.BRACE then
		damage *= 1 - Config.BRACE_MOD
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
	elseif rule == "SPLASH_ENEMY" then
		local out = { primary }
		for _, unit in Query.living(state, primary.side) do
			if math.abs(unit.slot - primary.slot) == 1 then
				table.insert(out, unit)
			end
		end
		return out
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
	DISPEL = "TARGETS",
	COMBO = "PRIMARY",
	TAUNT = "SELF",
	GUARD = "LOWEST_HP_ALLY",
	SKILL_CHARGE = "SELF",
	ULT_CHARGE = "SELF",
	TRANSFORM = "SELF",
}

local function scopeUnits(state: BattleState, caster: Unit, effect: Effect, primary: Unit, targets: { Unit }): { Unit }
	local scope = effect.scope or DEFAULT_SCOPE[effect.op]
	if scope == "TARGETS" then
		return targets
	elseif scope == "PRIMARY" then
		return { primary }
	elseif scope == "OTHERS" then
		local out = {}
		for _, unit in targets do
			if unit ~= primary then
				table.insert(out, unit)
			end
		end
		return out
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
	local kills = 0
	local blocked = false
	local inflicted: { [Types.StatusId]: boolean } = {} -- landed on enemies

	-- Dodge uses itself up to avoid one whole enemy move: damage, statuses and combo state.
	local dodged: { [Unit]: boolean } = {}
	for _, target in targets do
		if target.alive and target.side ~= caster.side and target.statuses.DODGE and not ctx.isPassive then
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
					local total, isCrit, isGlancing = Effects.computeDamage(state, caster, target, effect, ctx)
					dealHits(state, caster, target, total, move.hits, isCrit, isGlancing, ctx)
					if not target.alive then
						kills += 1
					end
				end
			end
		elseif op == "HEAL" or op == "SHIELD" then
			for _, target in recipients do
				if target.alive then
					local base = if effect.scale == "MAX_HP"
						then target.maxHp
						elseif effect.scale == "CASTER_MAX_HP" then caster.maxHp
						else Query.effectiveAtk(caster)
					local amount = base * (effect.mult or 1)
					if op == "HEAL" then
						if passive and passive.healingPct then
							amount *= 1 + passive.healingPct
						end
						local over = Effects.heal(state, target, amount, caster.id)
						if passive and passive.overhealShield and over > 0 then
							Statuses.apply(state, target, "SHIELD", {
								value = math.max(1, math.floor(over * passive.overhealShield)),
								sourceId = caster.id,
							})
						end
					else
						Statuses.apply(state, target, "SHIELD", {
							duration = effect.duration,
							value = math.floor(amount),
							sourceId = caster.id,
							adds = effect.adds,
						})
					end
				end
			end
		elseif op == "STATUS" then
			local status = effect.status :: Types.StatusId
			for _, target in recipients do
				if target.alive then
					local chance = effect.chance or 1
					local sure = effect.sureVs ~= nil and target.statuses[effect.sureVs] ~= nil
					if sure or chance >= 1 or Rng.chance(state.rng, chance) then
						local landed = Statuses.apply(state, target, status, {
							duration = effect.duration,
							value = if status == "BURN"
								then math.floor(Query.effectiveAtk(caster) * Config.BURN_ATK_MULT)
								else effect.amount or 0,
							sourceId = caster.id,
							maxStacks = if passive then passive.poisonMaxStacks else nil,
						})
						if landed and target.side ~= caster.side then
							inflicted[status] = true
						end
					end
				end
			end
		elseif op == "COMBO" then
			local comboState = effect.state :: Types.ComboState
			if not ctx.skipCombo and primary.alive and not dodged[primary] then
				if Query.isImmuneToCombo(primary, comboState) then
					Log.emit(state, "COMBO_STATE_BLOCKED", { target = primary.id, state = comboState })
					blocked = true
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
		elseif op == "DISPEL" then
			for _, target in recipients do
				if target.alive then
					Statuses.dispel(state, target, effect.count or 1)
				end
			end
		elseif op == "TAUNT" then
			for _, target in recipients do
				Statuses.apply(state, target, "TAUNT", { duration = effect.duration, sourceId = caster.id })
			end
		elseif op == "SKILL_CHARGE" then
			for _, target in recipients do
				target.cooldowns.SKILL = math.max(0, target.cooldowns.SKILL - (effect.count or 1))
			end
		elseif op == "ULT_CHARGE" then
			for _, target in recipients do
				target.cooldowns.ULT = math.max(0, target.cooldowns.ULT - (effect.count or 1))
			end
		elseif op == "TRANSFORM" then
			for _, target in recipients do
				Effects.transform(state, target, effect.duration or 1)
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

	-- Passives that react to the move run once it is over.
	if ctx.isPassive then
		return applied
	end
	for _, target in targets do
		local theirs = target.passive
		if dodged[target] and theirs and theirs.onDodge then
			Effects.runPassive(state, target, theirs.onDodge, caster)
		end
	end
	local primaryPassive = primary.passive
	if blocked and primary.alive and primaryPassive and primaryPassive.onComboBlocked then
		Effects.runPassive(state, primary, primaryPassive.onComboBlocked, primary)
	end
	local onInflict = if passive then passive.onInflict else nil
	if onInflict and inflicted[onInflict.status] and caster.alive then
		if not onInflict.oncePerRound or caster.inflictRound ~= state.round then
			caster.inflictRound = state.round
			Effects.runPassive(state, caster, onInflict.effects, caster)
		end
	end
	if kills > 0 and caster.alive and passive and #Query.enemies(state, caster) > 0 then
		if passive.onKill then
			Effects.runPassive(state, caster, passive.onKill, caster)
		end
		if passive.onEachKill then
			for _ = 1, kills do
				Effects.runPassive(state, caster, passive.onEachKill, caster)
			end
		end
	end
	return applied
end

return Effects
