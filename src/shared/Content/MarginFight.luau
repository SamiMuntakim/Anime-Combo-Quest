--!strict
-- The battles of The Margins: a run's team with its boons and the HP it has left,
-- against a line-up, an elite or a boss, as strong as the run makes them. The server
-- makes tickets from it, the client shows what is coming, tools/margin_check measures it.

local ArenaTeam = require("./ArenaTeam")
local Data = require("../Data/Margins")
local Mobs = require("../Data/Mobs")
local Moves = require("../Data/Moves")
local Phases = require("../BattleSim/Phases")
local Snapshot = require("./Snapshot")
local State = require("../Meta/State/Margins")
local Types = require("../BattleSim/Types")
local Units = require("../Data/Units")
local WaveCrews = require("../Data/WaveCrews")

type Run = State.Run
type Boon = State.Boon

local MarginFight = {
	WORLDS = 10, -- the last one is the Blank Page
}

local FULL = 1000 -- run.hp counts in thousandths
-- Which of a world's ten line-ups are ordinary ones, and which have its two bosses.
MarginFight.ORDINARY = { 1, 2, 3, 4, 6, 7, 8, 9 }
MarginFight.LED = { 5, 10 }
local GROWTH = 0.000894 -- a mob's stats at level 1 times this and the power they are meant for

---------------------------------------------------------------------------
-- Boons
---------------------------------------------------------------------------

-- The rules of a run's boons for the battle.
function MarginFight.rules(boons: { Boon }): { Types.Boon }
	local out = {}
	for _, own in boons do
		local def = Data.boons.byId[own.id]
		local rule = if def then def.rules[own.level] else nil
		if rule then
			table.insert(out, rule)
		end
	end
	return out
end

-- What its boons add up to outside a chain, by name of the field.
function MarginFight.extra(boons: { Boon }, field: string): number
	local sum = 0
	for _, own in boons do
		local def = Data.boons.byId[own.id]
		local extra: any = if def then def.extra[own.level] else nil
		sum += if extra then extra[field] or 0 else 0
	end
	return sum
end

export type Facts = {
	status: { [string]: boolean },
	state: { [string]: boolean },
	stateless: { [string]: boolean }, -- slots with a hit that launches nobody
	small: boolean,
	ults: boolean,
	elements: number,
}

-- What a team and its boons can do, for `needs` of a boon.
function MarginFight.facts(team: { string }, boons: { Boon }): Facts
	local facts: Facts = { status = {}, state = {}, stateless = {}, small = false, ults = false, elements = 0 }
	local elements = {}
	local function read(effects: { any })
		for _, effect in effects do
			if effect.op == "STATUS" and effect.scope ~= "SELF" and effect.scope ~= "ALLIES" then
				facts.status[effect.status] = true
			elseif effect.op == "COMBO" then
				facts.state[effect.state] = true
			end
		end
	end
	for _, look in ArenaTeam.looks(team) do
		local def = Units.byId[look.unitId]
		elements[def.element] = true
		facts.small = facts.small or def.rarity == "RARE" or def.rarity == "EPIC"
		for slot, moveId in def.kit :: { [string]: string } do
			local move = Moves[moveId]
			read(move.effects)
			local hits, launches = false, false
			for _, effect in move.effects do
				hits = hits or effect.op == "DAMAGE"
				launches = launches or effect.op == "COMBO"
			end
			if hits and not launches then
				facts.stateless[slot] = true
			end
			facts.ults = facts.ults or (slot == "ULT" and hits)
		end
	end
	for _, rule in MarginFight.rules(boons) do
		for _, when in rule.when or {} do
			read(when.effects)
		end
		if rule.launch then
			facts.state[rule.launch.state] = true
		end
	end
	for _ in elements do
		facts.elements += 1
	end
	return facts
end

-- Whether a boon would do something for this team.
function MarginFight.suits(boonId: string, facts: Facts, boons: { Boon }): boolean
	local def = Data.boons.byId[boonId]
	for _, own in boons do
		if own.id == boonId or (def.without and table.find(def.without, own.id)) then
			return false
		end
	end
	local needs = def.needs
	if not needs then
		return true
	end
	return (needs.status == nil or facts.status[needs.status] == true)
		and (needs.state == nil or facts.state[needs.state] == true)
		and (needs.stateless == nil or facts.stateless[needs.stateless] == true)
		and (needs.elements == nil or facts.elements >= needs.elements)
		and (not needs.small or facts.small)
		and (not needs.ults or facts.ults)
end

---------------------------------------------------------------------------
-- The team
---------------------------------------------------------------------------

-- The team with what its boons add to its stats, and the HP it has left.
function MarginFight.team(run: Run): Types.TeamSnapshot
	local team = ArenaTeam.snapshot(run.team)
	local good = 0
	for _, own in run.boons do
		local def = Data.boons.byId[own.id]
		good += if def and not def.bad then 1 else 0
	end
	local all = MarginFight.extra(run.boons, "perBoon") * good
	local hp, atk = all + MarginFight.extra(run.boons, "hp"), all + MarginFight.extra(run.boons, "atk")
	local small = MarginFight.extra(run.boons, "small")
	for i, unit in team do
		local rarity = Units.byId[unit.defId].rarity
		local more = if rarity == "RARE" or rarity == "EPIC" then small else 0
		unit.stats.hp = math.floor(unit.stats.hp * (1 + hp + more))
		unit.stats.atk = math.floor(unit.stats.atk * (1 + atk + more))
		unit.startShare = (run.hp[i] or FULL) / FULL
	end
	return team
end

---------------------------------------------------------------------------
-- The enemies
---------------------------------------------------------------------------

-- The power a run's enemies are made for.
function MarginFight.foePower(run: Run): number
	local rule = Data.POWER
	local power = math.max(rule.least, run.power)
	return rule.from * (power / rule.from) ^ rule.grows * Data.rules(run.heat).foes
end

-- Line-ups are named "<world>-<n>": the ten that world sends to the deep waves.
function MarginFight.lineup(foes: string): WaveCrews.LineUp?
	local world, n = string.match(foes, "^(%d+)%-(%d+)$")
	local w, i = tonumber(world), tonumber(n)
	if not w or not i or w > MarginFight.WORLDS or i > 10 or w < 1 or i < 1 then
		return nil
	end
	return WaveCrews.of(WaveCrews.FIRST + (w - 3) % MarginFight.WORLDS * 10 + i - 1)
end

local function mob(id: string, power: number, hp: number, atk: number): Types.UnitSnapshot
	local unit = Snapshot.unit(id, { level = 1 })
	local grow = GROWTH * power
	unit.stats = {
		hp = math.max(1, math.floor(unit.stats.hp * grow * Data.FOE.hp * hp)),
		atk = math.floor(unit.stats.atk * grow * Data.FOE.atk * atk),
		def = unit.stats.def * grow,
		critRate = unit.stats.critRate,
		critDmg = unit.stats.critDmg,
		spd = unit.stats.spd,
	}
	return unit
end

-- An ordinary or elite line-up. `row` is the row of the map.
function MarginFight.crew(foes: string, power: number, row: number, elite: boolean): Types.TeamSnapshot
	local lineup = MarginFight.lineup(foes)
	assert(lineup, `no line-up {foes}`)
	local trim = Data.trim[foes] or 1
	local more = if elite then Data.ELITE else { hp = 1, atk = 1, boss = 1 }
	local team = {}
	for i, entry in lineup.entries do
		local hp = Data.ROW_HP[row] * trim * more.hp * entry.scale * (if entry.boss then more.boss else 1)
		team[i] = mob(entry.unitId, power, hp, Data.ROW_ATK[row] * trim * more.atk)
	end
	return team
end

function MarginFight.boss(run: Run, bossId: string, power: number): Types.TeamSnapshot
	local def = Data.bosses.byId[bossId]
	local rules = Data.rules(run.heat)
	local row = #Data.ROWS
	local trim = Data.trim[bossId] or 1
	local moreHp = Data.ROW_HP[row] * Data.BOSS.hp * trim * rules.bossHp
	local moreAtk = Data.ROW_ATK[row] * Data.BOSS.atk * trim
	local team = {}
	if def.mirror then
		-- The team as it began: no boons, all of its HP. It is made as strong as the
		-- other enemies are, compared with the player's.
		local share = power / math.max(1, run.power)
		for i, unit in ArenaTeam.snapshot(run.team) do
			unit.name = `Draft {unit.name}`
			unit.stats.hp = math.floor(unit.stats.hp * share * moreHp * def.mirror.hp)
			unit.stats.atk = math.floor(unit.stats.atk * share * moreAtk * def.mirror.atk)
			team[i] = unit
		end
		return team
	end
	for i, member in def.members or {} do
		local unit = mob(member.id, power, moreHp * member.hp, moreAtk * member.atk)
		unit.name = member.name
		if member.kit then
			unit.kit = table.clone(unit.kit)
			for slot, moveId in member.kit do
				unit.kit[slot :: any] = if moveId == "" then nil :: any else Moves[moveId]
			end
		end
		if member.passive then
			unit.passive = Phases.resolve(member.passive, Moves)
		end
		team[i] = unit
	end
	return team
end

-- The faces of a line-up, for the map: mob ids.
function MarginFight.faces(foes: string): { string }
	local out = {}
	local lineup = MarginFight.lineup(foes)
	for i, entry in if lineup then lineup.entries else {} do
		out[i] = entry.unitId
	end
	return out
end

-- A leader's name for an elite fight.
function MarginFight.leader(foes: string): string
	local lineup = MarginFight.lineup(foes)
	for _, entry in if lineup then lineup.entries else {} do
		if entry.boss then
			return Mobs.byId[entry.unitId].name
		end
	end
	return "Somebody"
end

-- The parts of a Protocol.BattleTicket that make the battle.
function MarginFight.ticket(run: Run): any
	local fight = run.fight :: State.Fight
	local rules = Data.rules(run.heat)
	local power = MarginFight.foePower(run)
	local boss = fight.kind == "BOSS"
	local pet = ArenaTeam.pet(run.team)
	local shield = MarginFight.extra(run.boons, "foeShield") + (if fight.kind ~= "FIGHT" then rules.shield else 0)
	return {
		teamA = MarginFight.team(run),
		teamB = if boss
			then MarginFight.boss(run, fight.foes, power)
			else MarginFight.crew(fight.foes, power, math.max(1, run.row), fight.kind == "ELITE"),
		seed = fight.seed,
		options = {
			opener = "A",
			manual = { A = true },
			secondSideShield = if shield > 0 then shield else nil,
			field = if boss
				then Data.bosses.byId[fight.foes].field
				elseif fight.field then Data.fields[fight.field]
				else nil,
			pets = if pet then { A = pet } else nil,
			boons = { A = MarginFight.rules(run.boons) },
		},
	}
end

return table.freeze(MarginFight)
