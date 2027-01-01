--!strict
-- The effect interpreter: turns a MoveDef's effect list into state changes and
-- events. Damage, healing, shields, statuses, combo states, cleanse, taunt, guard.

local Bars = require("./Bars")
local Boons = require("./Boons")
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
	chase: number, -- which chase of the chain this is; 0 for everything else
	loose: boolean?, -- hits that belong to no move: of passives, phases and the battlefield
	sure: boolean?, -- of a combo's finishing hit: it can't be dodged
	gentle: boolean?, -- of a pet: hits that wake nobody up
	-- For boons:
	slot: Types.KitSlot?,
	wanted: Types.ComboState?, -- it would have launched its target, but the hit defeated it
	missed: boolean?, -- its target dodged
	elements: { [Types.Element]: boolean }?, -- of everyone in the chain so far
	leapt: boolean?, -- the chain has jumped to another enemy
}

function Effects.newContext(): Context
	return { combo = 0, hitBy = {}, multScale = 1, skipCombo = false, isPassive = false, chase = 0 }
end

-- How much more (1 = nothing) a unit's items make of the damage it does now.
local function itemDamage(state: BattleState, attacker: Unit, target: Unit): number
	local bonus = 0
	for _, item in attacker.items or {} do
		if item.early and state.round <= item.early.rounds then
			bonus += item.early.bonus
		end
		if item.lowHp and target.hp / target.maxHp < item.lowHp.below then
			bonus += item.lowHp.bonus
		end
	end
	return 1 + bonus
end

-- The same for its heals.
local function itemHealing(caster: Unit): number
	local bonus = 0
	for _, item in caster.items or {} do
		bonus += item.healing or 0
	end
	return 1 + bonus
end

---------------------------------------------------------------------------
-- HP changes
---------------------------------------------------------------------------

-- HP a phase that `holds` keeps the unit at until it has begun; 0 if none does.
local function heldAt(unit: Unit): number
	local phases = if unit.passive then unit.passive.phases else nil
	local phase = if phases then phases[unit.phase + 1] else nil
	return if phase and phase.holds then math.min(unit.hp, math.max(1, math.floor(unit.maxHp * phase.below))) else 0
end

-- Shield first, then HP. Returns the amount the shield absorbed.
local function applyDamage(state: BattleState, unit: Unit, amount: number): number
	local absorbed = 0
	local shield = unit.statuses.SHIELD
	if shield then
		absorbed = math.min(shield.value, amount)
		shield.value -= absorbed
		if shield.value <= 0 then
			local mend, size = shield.mend, shield.size
			if mend and size then
				unit.mending = { amount = size * mend.broken, sourceId = shield.sourceId, how = "BROKEN" }
			end
			Statuses.remove(state, unit, "SHIELD", "SHIELD_BROKEN")
		end
	end
	local hp = math.max(heldAt(unit), unit.hp - (amount - absorbed))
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
	local share = if passive then passive.ultPerHpLost else nil
	if share and not unit.formId then
		local ready, step = unit.cooldowns.ULT, unit.maxHp * share
		local hurt = (unit.hurt or 0) + unit.hp - hp
		local turns = math.min(ready, math.floor(hurt / step))
		unit.cooldowns.ULT = ready - turns
		unit.hurt = if ready == turns then 0 else hurt - turns * step -- nothing is saved up for the next Ult
	end
	unit.hp = hp
	return absorbed
end

-- A Shield with `mend` has ended: heals whoever had it.
function Effects.mend(state: BattleState, unit: Unit)
	local mending = unit.mending
	if mending then
		unit.mending = nil
		Effects.heal(state, unit, mending.amount, mending.sourceId, mending.how)
	end
end

function Effects.checkDefeat(state: BattleState, unit: Unit)
	if unit.alive and unit.hp <= 0 then
		unit.alive = false
		unit.hp = 0
		unit.comboState = nil
		unit.fell = true
		unit.afflictedBy = nil
		unit.undone = nil
		unit.mending = nil
		table.clear(unit.statuses)
		Log.emit(state, "UNIT_DEFEATED", { unit = unit.id })
		Statuses.cutLifelines(state, unit.side, unit.id)
	elseif unit.lastStandPending then
		unit.lastStandPending = nil
		local passive = unit.passive :: Types.PassiveDef
		Effects.runPassive(state, unit, passive.lastStand :: { Effect }, unit)
	end
	Effects.mend(state, unit)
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
	Effects.runEffects(state, unit, passive.id, passive.name, effects, other)
end

-- One of this side's chases is over: what `onAllyChase` passives do about it.
function Effects.allyChased(state: BattleState, side: Types.Side)
	for _, unit in Query.living(state, side) do
		local passive = unit.passive
		local hook = if passive then passive.onAllyChase else nil
		local weakest = Query.lowestHp(Query.living(state, side))
		if hook and unit.alive and unit.statuses[hook.spends] and weakest and weakest.hp < weakest.maxHp then
			Statuses.spend(state, unit, hook.spends)
			Effects.runPassive(state, unit, hook.effects, unit)
		end
	end
end

-- One of `striker`'s moves hurt enemies that had these statuses: `onAllyStrike` passives.
local function allyStruck(state: BattleState, striker: Unit, had: { [Types.StatusId]: boolean })
	if next(had) == nil then
		return
	end
	for _, unit in Query.living(state, striker.side) do
		local passive = unit.passive
		local hook = if passive then passive.onAllyStrike else nil
		if hook and had[hook.status] and striker.alive and striker.hp < striker.maxHp then
			local turns = unit.strikeTurns or {}
			unit.strikeTurns = turns
			if turns[striker.id] ~= state.turnCount then
				turns[striker.id] = state.turnCount
				Effects.runPassive(state, unit, hook.effects, striker)
			end
		end
	end
end

-- The same for an item it wears.
function Effects.runItem(state: BattleState, unit: Unit, item: Types.ItemEffect, effects: { Effect }, other: Unit)
	Log.emit(state, "ITEM_TRIGGERED", { unit = unit.id, item = item.id, name = item.name })
	Effects.runEffects(state, unit, item.id, item.name, effects, other)
end

-- Runs effects that aren't a move: of a passive, an item, a boss phase or the battlefield.
function Effects.runEffects(state: BattleState, unit: Unit, id: string, name: string, effects: { Effect }, other: Unit)
	local ctx = Effects.newContext()
	ctx.skipCombo = true
	ctx.hitBy = nil
	ctx.isPassive = true
	ctx.loose = true
	Effects.executeMove(state, unit, {
		id = id,
		name = name,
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

-- Returns how much of the healing went past full HP. `mend`: how the Shield that heals ended.
function Effects.heal(state: BattleState, unit: Unit, amount: number, source: string?, mend: string?): number
	if not unit.alive then
		return 0
	end
	for _, status in if unit.passive then unit.passive.noHealingWith or {} else {} do
		if unit.statuses[status] then
			return 0
		end
	end
	local field = state.options.field
	local total = math.floor(amount * (1 + (unit.healing or 0)) * (1 + (if field then field.healing or 0 else 0)))
	local healed = math.min(total, unit.maxHp - unit.hp)
	unit.hp += healed
	Log.emit(state, "HEAL_APPLIED", { target = unit.id, amount = healed, hp = unit.hp, source = source, mend = mend })
	return total - healed
end

-- Who takes part of the damage aimed at `target`, and how much of it.
local function findGuardian(state: BattleState, target: Unit): (Unit?, number)
	for _, ally in Query.allies(state, target) do
		local guard = ally.statuses.GUARD
		if ally ~= target and guard and guard.allyId == target.id then
			return ally, Config.GUARD_SHARE
		end
	end
	for _, ally in Query.allies(state, target) do
		local protects = if ally.passive then ally.passive.protects else nil
		if ally ~= target and protects and not Query.isHelpless(ally) then
			if protects.ally == nil or protects.ally == target.defId then
				return ally, protects.share
			end
		end
	end
	return nil, 0
end

-- Whether a Lifeline takes this hit for `target`. It doesn't wait for a last stand, but one that
-- is already holding this turn keeps the unit up anyway, as does a phase that `holds`.
local function rescued(state: BattleState, attacker: Unit, target: Unit, damage: number, ctx: Context): boolean
	local shield = target.statuses.SHIELD
	return target.statuses.LIFELINE ~= nil
		and attacker.side ~= target.side
		and not ctx.loose
		and damage >= target.hp + (if shield then shield.value else 0)
		and heldAt(target) == 0
		and target.lastStandTurn ~= state.turnCount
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
	ctx: Context,
	capped: boolean?
)
	local guardian, guarded = findGuardian(state, target)
	if guardian then
		local share = math.floor(total * guarded)
		total -= share
		local absorbed = applyDamage(state, guardian, share)
		Log.emit(state, "GUARD_REDIRECT", {
			guardian = guardian.id,
			ally = target.id,
			damage = share,
			shieldAbsorbed = absorbed,
			hp = guardian.hp,
			loose = ctx.loose,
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
		if rescued(state, attacker, target, damage, ctx) then
			local by = (target.statuses.LIFELINE :: Types.StatusInstance).sourceId
			target.statuses.LIFELINE = nil
			Log.emit(state, "ALLY_RESCUED", {
				target = target.id,
				by = by,
				attacker = attacker.id,
				hitIndex = i,
				totalHits = n,
				hp = target.hp,
			})
			continue
		end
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
			loose = ctx.loose,
			capped = if i == 1 then capped else nil,
		})
		Effects.checkDefeat(state, target)
	end

	local hitBy = ctx.hitBy
	if hitBy and hitBy[target.id] == nil then
		hitBy[target.id] = attacker.id
	end
end

-- What a passive with `prey` adds to `hits` hits on the main target, and the hits it counts from now
-- on. The hits of one move share its damage evenly, so they share the bonus too.
local function hunt(
	state: BattleState,
	unit: Unit,
	target: Unit,
	prey: { bonus: number, max: number },
	hits: number
): (number, number)
	local stacks = unit.preyStacks or 0
	local last = if unit.preyId then state.units[unit.preyId] else nil
	if last and last ~= target and last.alive then
		stacks = 0
	end
	local more = 0
	for i = 0, hits - 1 do
		more += math.min(prey.max, stacks + i) * prey.bonus / hits
	end
	return 1 + more, math.min(prey.max, stacks + hits)
end

-- Freeze and Sleep end with the first hit, and a chase uses a Mark up. The log says so
-- just before the hit.
local function breakStatuses(state: BattleState, attacker: Unit, target: Unit, ctx: Context)
	if ctx.gentle then
		return
	end
	for _, id in { "FREEZE", "SLEEP", "MARK" } :: { Types.StatusId } do
		if target.statuses[id] and (id ~= "MARK" or ctx.chase > 0) then
			target.statuses[id] = nil
			Log.emit(state, "STATUS_BROKEN", { target = target.id, status = id, by = attacker.id, loose = ctx.loose })
		end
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
	if effect.scale == "MAX_HP" then
		local share = math.floor((target.poisonHp or target.maxHp) * (effect.mult or 1))
		return math.max(Config.MIN_DAMAGE, share), false, false
	end
	local relation = Query.elementRelation(attacker.element, target.element)
	local isGlancing = relation < 0
	local passive = attacker.passive
	local boons = Boons.of(state, attacker.side)
	local bonus, moreCrit = 0, 0
	if #boons > 0 and not ctx.isPassive then
		local elements = 0
		for _ in ctx.elements or {} do
			elements += 1
		end
		bonus, moreCrit = Boons.blow(boons, attacker, target, {
			slot = ctx.slot or "ATTACK",
			chase = ctx.chase,
			elements = elements,
			leapt = ctx.leapt == true,
		})
	end

	local isCrit = false
	if not isGlancing then
		local critChance = attacker.stats.critRate
		if relation > 0 then
			critChance += Config.ELEMENT_ADV_CRIT
		end
		if passive and passive.critRateVsComboState and target.comboState then
			critChance += passive.critRateVsComboState
		end
		critChance += moreCrit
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
		local more = 0
		for _, id in Statuses.ORDER do
			local b = passive.damageVsStatus[id]
			if b and target.statuses[id] then
				more += b
			end
		end
		damage *= 1 + more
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
	damage *= itemDamage(state, attacker, target)
	damage *= 1 + bonus
	if target.statuses.BRACE then
		damage *= 1 - Config.BRACE_MOD
	end
	damage *= 1 + Query.modifierOn(target, "FREEZE")
	if ctx.chase > 0 then
		damage *= 1 + Query.modifierOn(target, "MARK")
		local long = if state.options.field then state.options.field.longChain else nil
		if long and ctx.chase >= long.from then
			damage *= 1 + long.bonus
		end
	end
	return math.max(Config.MIN_DAMAGE, math.floor(damage)), isCrit, isGlancing
end

---------------------------------------------------------------------------
-- Targets
---------------------------------------------------------------------------

-- Everything the move hits, primary first.
function Effects.resolveTargets(state: BattleState, caster: Unit, move: MoveDef, primary: Unit): { Unit }
	local rule = move.target
	if rule == "SINGLE_ENEMY" or rule == "SINGLE_ALLY" or rule == nil then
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
	BAR = "TARGETS",
	BAR_STEAL = "PRIMARY",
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
	elseif scope == "ENEMIES" then
		return Query.enemies(state, caster)
	elseif scope == "LOWEST_HP_ENEMY" then
		local enemy = Query.lowestHp(Query.enemies(state, caster))
		return if enemy then { enemy } else {}
	elseif scope == "RANDOM_ENEMY" then
		local enemies = Query.enemies(state, caster)
		return if #enemies > 0 then { enemies[Rng.int(state.rng, 1, #enemies)] } else {}
	else -- LOWEST_HP_ALLY (GUARD never guards the caster itself)
		local exclude = if effect.op == "GUARD" then caster.id else nil
		local ally = Query.lowestHpAlly(state, caster, exclude)
		return if ally then { ally } else {}
	end
end

---------------------------------------------------------------------------
-- Execute
---------------------------------------------------------------------------

-- `target` just lost some of the statuses it `had` to a cleanse by `side`: tells whoever gave
-- them, for passives with `onCleansed`. Reactions runs those.
local function cleansed(
	state: BattleState,
	side: Types.Side,
	target: Unit,
	had: { [Types.StatusId]: Types.StatusInstance }
)
	for id, status in had do
		local giver = if status.sourceId then state.units[status.sourceId] else nil
		local hook = if giver and giver.passive then giver.passive.onCleansed else nil
		if
			giver
			and hook
			and not target.statuses[id]
			and giver.alive
			and giver.side ~= side
			and giver.undoneRound ~= state.round
			and table.find(hook.statuses, id)
		then
			giver.undone, giver.undoneRound = true, state.round
		end
	end
end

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
	ctx.slot, ctx.wanted, ctx.missed = move.slot, nil, nil
	local kills = 0
	local struck: Unit? = nil -- the first enemy it hurt that still stands
	local blocked = false
	local dispelled = false
	local inflicted: { [Types.StatusId]: boolean } = {} -- landed on enemies
	local struckWith: { [Types.StatusId]: boolean } = {} -- what the enemies it hurt had before

	-- Dodge uses itself up to avoid one whole enemy move: damage, statuses and combo state.
	-- A passive with `evade` may do the same at any time.
	local dodged: { [Unit]: boolean } = {}
	for _, target in targets do
		if not target.alive or target.side == caster.side or ctx.isPassive or ctx.sure then
			continue
		end
		local evade = if target.passive then target.passive.evade else nil
		if target.statuses.DODGE or (evade and Rng.chance(state.rng, evade)) then
			target.statuses.DODGE = nil
			dodged[target] = true
			Log.emit(state, "MOVE_DODGED", { target = target.id, attacker = caster.id })
			ctx.missed = ctx.missed or target == primary
		end
	end

	for _, effect in move.effects do
		local op = effect.op
		if (effect.during and not caster.statuses[effect.during]) or (effect.onDispel and not dispelled) then
			continue
		elseif effect.vs and (dodged[primary] or not primary.statuses[effect.vs]) then
			continue
		end
		local recipients: { Unit } = {}
		for _, unit in scopeUnits(state, caster, effect, primary, targets) do
			if not dodged[unit] then
				table.insert(recipients, unit)
			end
		end

		if op == "DAMAGE" then
			for _, target in recipients do
				local safe = if target.side ~= caster.side then Query.protector(state, target) else nil
				if target.alive and safe then
					Log.emit(state, "DAMAGE_BLOCKED", { target = target.id, attacker = caster.id, by = safe.id })
				elseif target.alive then
					local total, isCrit, isGlancing = Effects.computeDamage(state, caster, target, effect, ctx)
					local prey = if passive and target == primary and not ctx.isPassive then passive.prey else nil
					local stacks = 0
					if prey then
						local more
						more, stacks = hunt(state, caster, target, prey, math.max(1, move.hits))
						total = math.floor(total * more)
					end
					local cap = if target.passive then target.passive.damageCap else nil
					local most = if cap then math.max(1, math.floor(target.maxHp * cap)) else math.huge
					if target.side ~= caster.side then
						for id in target.statuses do
							struckWith[id] = true
						end
					end
					breakStatuses(state, caster, target, ctx)
					dealHits(
						state,
						caster,
						target,
						math.min(total, most),
						move.hits,
						isCrit,
						isGlancing,
						ctx,
						if total > most then true else nil
					)
					if prey then
						caster.preyId, caster.preyStacks = target.id, stacks
						if target.alive then
							Log.emit(state, "PREY_MARKED", {
								target = target.id,
								unit = caster.id,
								stacks = stacks,
								bonus = prey.bonus,
							})
						end
					end
					if not target.alive then
						kills += 1
					elseif target.side ~= caster.side then
						struck = struck or target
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
						amount *= itemHealing(caster)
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
							mend = effect.mend,
						})
					end
				end
			end
		elseif op == "STATUS" then
			local status = effect.status :: Types.StatusId
			local isDebuff = Statuses.isDebuff(status)
			for _, target in recipients do
				if target.alive and isDebuff and target.side ~= caster.side and Query.protector(state, target) then
					Log.emit(state, "STATUS_BLOCKED", { target = target.id, status = status, reason = "PROTECTED" })
				elseif target.alive then
					local chance = effect.chance or 1
					local sure = effect.sureVs ~= nil and target.statuses[effect.sureVs] ~= nil
					for _ = 1, if effect.perHit then math.max(1, move.hits) else 1 do
						if not (sure or chance >= 1 or Rng.chance(state.rng, chance)) then
							continue
						end
						local landed = Statuses.apply(state, target, status, {
							duration = effect.duration,
							value = if status == "BURN"
								then math.floor(Query.effectiveAtk(caster) * (effect.amount or Config.BURN_ATK_MULT))
								else effect.amount or 0,
							sourceId = caster.id,
							maxStacks = if passive then passive.poisonMaxStacks else nil,
							stacks = effect.stacks,
							extends = effect.extends,
						})
						if landed and status == "LIFELINE" then
							Statuses.cutLifelines(state, target.side, caster.id, target) -- one at a time
						end
						if landed and target.side ~= caster.side then
							inflicted[status] = true
							local hook = if target.passive then target.passive.onStatusReceived else nil
							if
								hook
								and isDebuff
								and state.units[caster.id] -- not a pet or the battlefield
								and target.afflictedRound ~= state.round
								and (hook.statuses == nil or table.find(hook.statuses, status))
							then
								target.afflictedBy = target.afflictedBy or caster.id
							end
						end
					end
				end
			end
		elseif op == "COMBO" then
			local comboState = effect.state :: Types.ComboState
			if not ctx.skipCombo and not primary.alive then
				ctx.wanted = comboState
			end
			if not ctx.skipCombo and primary.alive and not dodged[primary] then
				if Query.isImmuneToCombo(state, primary, comboState) then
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
					local had = table.clone(target.statuses)
					if Statuses.cleanse(state, target, effect.count or 1) > 0 then
						cleansed(state, caster.side, target, had)
					end
				end
			end
		elseif op == "DISPEL" then
			for _, target in recipients do
				if target.alive then
					dispelled = Statuses.dispel(state, target, effect.count or 1) > 0 or dispelled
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
		elseif op == "BAR" then
			for _, target in recipients do
				Bars.change(state, target, effect.amount or 0, caster)
			end
		elseif op == "BAR_STEAL" then
			for _, target in recipients do
				Bars.steal(state, target, effect.amount or 0, caster)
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
	if struck and struck.alive and not caster.itemStruck then
		for _, item in caster.items or {} do
			if item.onFirstHit then
				caster.itemStruck = true
				Effects.runItem(state, caster, item, item.onFirstHit, struck)
			end
		end
	end
	allyStruck(state, caster, struckWith)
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
