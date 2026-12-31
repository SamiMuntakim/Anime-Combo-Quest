--!strict
-- Builds BattleSim UnitSnapshots from content data (playable units and mobs) and
-- a player's profile (level, awakening, grade, gear). Shared Data tables are never changed; whatever
-- awakening alters is copied first. BattleSim itself never reads Data/.

local Awakening = require("./Awakening")
local Crests = require("../Data/Crests")
local Economy = require("../Data/Economy")
local Gear = require("../Data/Gear")
local MetaTypes = require("../Meta/Types")
local Mobs = require("../Data/Mobs")
local Moves = require("../Data/Moves")
local Passives = require("../Data/Passives")
local Phases = require("../BattleSim/Phases")
local Stages = require("../Data/Stages")
local StatGrades = require("../Data/StatGrades")
local Types = require("../BattleSim/Types")
local Units = require("../Data/Units")

type Profile = MetaTypes.Profile

local Snapshot = {}

export type UnitOptions = {
	level: number?,
	awakening: number?, -- 0..5
	grade: number?, -- 0..5, from extra copies
	gear: { [MetaTypes.StatId]: number }?, -- summed bonuses (Data/Gear.bonuses, and the crest's)
	items: { Types.ItemEffect }?, -- of the unique items it wears (Data/Gear.effect)
}

-- An elite shrugs off half of whatever pushes its turn bar back or steals from it.
local ELITE_RESIST = 0.5

function Snapshot.stats(unitId: string, level: number?, opts: UnitOptions?): Types.Stats
	local growth = 1 + StatGrades.GROWTH_PER_LEVEL * ((level or 1) - 1)
	local mob = Mobs.byId[unitId]
	if mob then
		return {
			hp = math.floor(mob.stats.hp * growth),
			atk = math.floor(mob.stats.atk * growth),
			def = math.floor(mob.stats.def * growth),
			critRate = mob.stats.crit,
			critDmg = StatGrades.CRIT_DMG,
			spd = mob.stats.spd,
		}
	end
	local def = Units.byId[unitId]
	assert(def, `unknown unit {unitId}`)
	local options: UnitOptions = opts or {}
	local gear: { [MetaTypes.StatId]: number } = options.gear or {}
	local v = StatGrades.VALUES
	local rarity = StatGrades.RARITY_MULT[def.plannedRarity or def.rarity]
	local awakening = options.awakening or 0
	if awakening >= 3 then
		growth *= 1 + Economy.AWAKEN_STATS + (if awakening >= 5 then Economy.AWAKEN_TOP_STATS else 0)
	end
	growth *= 1 + Economy.GRADE_STATS * (options.grade or 0)
	return {
		hp = math.floor(v[def.grades.hp].hp * rarity * growth * (1 + (gear.HP or 0))),
		atk = math.floor(v[def.grades.atk].atk * rarity * growth * (1 + (gear.ATK or 0))),
		def = math.floor(v[def.grades.def].def * rarity * growth * (1 + (gear.DEF or 0))),
		critRate = math.min(1, v[def.grades.crit].crit + (gear.CRIT_RATE or 0)),
		critDmg = StatGrades.CRIT_DMG + (gear.CRIT_DMG or 0),
		spd = v[def.grades.spd].spd,
	}
end

-- A playable unit, or a mob: those may lack everything but an Attack.
function Snapshot.unit(unitId: string, opts: UnitOptions?): Types.UnitSnapshot
	local options: UnitOptions = opts or {}
	local awakening = options.awakening or 0
	local function move(id: string): Types.MoveDef
		local m = Moves[id]
		assert(m, `unit {unitId} references unknown move {id}`)
		return m
	end
	local mob = Mobs.byId[unitId]
	if mob then
		local kit: Types.Kit = {}
		for slot, moveId in mob.kit :: { [Types.KitSlot]: string } do
			kit[slot] = move(moveId)
		end
		return {
			defId = mob.id,
			name = mob.name,
			element = mob.element,
			stats = Snapshot.stats(unitId, options.level),
			kit = kit,
			passive = Phases.resolve(mob.passive, Moves),
			barResist = if mob.tier == "ELITE" then ELITE_RESIST else nil,
		}
	end
	local def = Units.byId[unitId]
	assert(def, `unknown unit {unitId}`)
	local skill, ult, passive = move(def.kit.SKILL), move(def.kit.ULT), Passives[def.passive]
	local kit: Types.Kit = {
		ATTACK = move(def.kit.ATTACK),
		SKILL = if awakening >= 4 then Awakening.skill(skill) else skill,
		ULT = if awakening >= 2 then Awakening.ult(ult) else ult,
		CHASE = move(def.kit.CHASE),
	}
	local form: Types.Form? = nil
	if def.form then
		local formKit = table.clone(kit)
		for slot, moveId in def.form.kit do
			formKit[slot] = move(moveId)
		end
		form = { id = def.form.id, name = def.form.name, kit = formKit }
	end
	return {
		defId = def.id,
		name = def.name,
		element = def.element,
		stats = Snapshot.stats(unitId, options.level, options),
		kit = kit,
		form = form,
		items = options.items,
		passive = if awakening >= 1 then Awakening.passive(passive) else passive,
	}
end

-- Team in formation order (index = slot).
function Snapshot.team(unitIds: { string }, opts: UnitOptions?): Types.TeamSnapshot
	local team = {}
	for i, id in unitIds do
		team[i] = Snapshot.unit(id, opts)
	end
	return team
end

---------------------------------------------------------------------------
-- Enemies
---------------------------------------------------------------------------

-- Hits back for almost nothing, never uses its Skill or Ult, and can't be beaten.
local function dummy(): Types.UnitSnapshot
	local unit = Snapshot.unit("iron_monk")
	local kit = table.clone(unit.kit)
	for _, slot in { "SKILL", "ULT" } :: { Types.KitSlot } do
		local move = table.clone(kit[slot])
		move.initialCooldown = 999
		kit[slot] = move
	end
	return {
		defId = unit.defId,
		name = "Training Dummy",
		element = unit.element,
		stats = { hp = 9999999, atk = 0, def = unit.stats.def, critRate = 0, critDmg = StatGrades.CRIT_DMG },
		kit = kit,
	}
end

-- A wave's modifier can make everyone immune to some statuses, on top of the
-- trick they have.
local function immune(passive: Types.PassiveDef?, modifier: Stages.Modifier): Types.PassiveDef
	local out: any = if passive then table.clone(passive) else { id = string.lower(modifier.id), name = modifier.name }
	local all = table.clone(out.immuneStatuses or {})
	for _, status in modifier.immune :: { Types.StatusId } do
		if not table.find(all, status) then
			table.insert(all, status)
		end
	end
	out.immuneStatuses = all
	return out
end

function Snapshot.enemies(stage: Stages.StageDef): Types.TeamSnapshot
	if stage.kind == "DUMMY" then
		return { dummy() }
	end
	local modifier: any = stage.modifier or {}
	local team = {}
	for i, enemy in stage.enemies do
		local unit = Snapshot.unit(enemy.unitId, { level = enemy.level })
		local stats = unit.stats
		stats.hp = math.floor(stats.hp * (enemy.hp or 1) * (modifier.hp or 1))
		stats.atk = math.floor(stats.atk * (enemy.atk or 1) * (modifier.atk or 1))
		stats.def = math.floor(stats.def * (modifier.def or 1))
		stats.critRate = math.min(1, stats.critRate + (modifier.crit or 0))
		if modifier.immune then
			unit.passive = immune(unit.passive, modifier)
		end
		team[i] = unit
	end
	return team
end

---------------------------------------------------------------------------
-- From a profile
---------------------------------------------------------------------------

-- A unit as the player has it. `overrides` answers "what if": a higher level or
-- awakening, another gear item in a slot, or a higher crest.
export type Overrides = {
	level: number?,
	awakening: number?,
	weapon: string?,
	charm: string?,
	crestLevel: number?,
}

local function options(p: Profile, unitId: string, overrides: Overrides?): UnitOptions
	local unit = p.roster[unitId]
	local o: Overrides = overrides or {}
	local gear: { [MetaTypes.StatId]: number } = {}
	local items: { Types.ItemEffect } = {}
	for _, uid in { o.weapon or (unit and unit.weapon) or "", o.charm or (unit and unit.charm) or "" } do
		local item = p.gear[uid]
		if item then
			local effect = Gear.effect(item.defId)
			if effect then
				table.insert(items, effect)
			end
			for stat, amount in Gear.bonuses(item.defId, item.level, item.secondary) do
				gear[stat] = (gear[stat] or 0) + amount
			end
		end
	end
	if unit and unit.crest then
		for stat, amount in Crests.bonuses(unit.crest, o.crestLevel or unit.crestLevel) do
			gear[stat] = (gear[stat] or 0) + amount
		end
	end
	return {
		level = o.level or (if unit then unit.level else 1),
		awakening = o.awakening or (if unit then unit.awakening else 0),
		grade = if unit then unit.grade else 0,
		gear = gear,
		items = if #items > 0 then items else nil,
	}
end

-- A unit the player doesn't own comes back as it would be at level 1.
function Snapshot.fromProfile(p: Profile, unitId: string, overrides: Overrides?): Types.UnitSnapshot
	return Snapshot.unit(unitId, options(p, unitId, overrides))
end

-- One of each unique item works per team: with two of one, the one further in front has it.
function Snapshot.oneOfEach(team: Types.TeamSnapshot): Types.TeamSnapshot
	local seen: { [string]: boolean } = {}
	for _, unit in team do
		local kept = {}
		for _, item in unit.items or {} do
			if not seen[item.id] then
				seen[item.id] = true
				table.insert(kept, item)
			end
		end
		unit.items = if #kept > 0 then kept else nil
	end
	return team
end

-- Empty slots close up: a battle has no gaps in a formation.
function Snapshot.teamFromProfile(p: Profile, slots: { string }): Types.TeamSnapshot
	local team = {}
	for _, id in slots do
		if id ~= "" and p.roster[id] then
			table.insert(team, Snapshot.fromProfile(p, id))
		end
	end
	return Snapshot.oneOfEach(team)
end

---------------------------------------------------------------------------
-- Power: one number to compare teams by. Counts HP, ATK, DEF, crit and speed, never
-- how well a team chains: beating a higher number with a good formation is the
-- point.
---------------------------------------------------------------------------

local POWER_SCALE = 0.79 -- puts the four starters at level 1 near 1,000

function Snapshot.power(stats: Types.Stats): number
	local toughness = stats.hp * (1 + stats.def / 200)
	local damage = stats.atk * (1 + stats.critRate * (stats.critDmg - 1)) * (stats.spd or 100) / 100
	return POWER_SCALE * math.sqrt(toughness * damage)
end

function Snapshot.unitPower(p: Profile, unitId: string, overrides: Overrides?): number
	local o = options(p, unitId, overrides)
	return math.floor(Snapshot.power(Snapshot.stats(unitId, o.level, o)) + 0.5)
end

function Snapshot.teamPower(p: Profile, slots: { string }): number
	local total = 0
	for _, id in slots do
		if id ~= "" and p.roster[id] then
			total += Snapshot.unitPower(p, id)
		end
	end
	return total
end

return Snapshot
