--!strict
-- A team as short text, one string per unit, for saving other players' teams
-- and old battles. It names content by id and holds no stats, so a team made
-- from it always follows today's balance.
--
--   yellow_flash:24:2:3:weapon_refined.5.CRIT_RATE:charm_hp_common.0.ATK:skin_yellow_flash_signal
--   unit, level, awakening, grade, weapon, charm, skin; the last three may be empty
--   A crest comes after them (:tiger.3), only on a unit that has one.
--   pet:dewdrop:3
--   the pet that helps and its level, at the end if there is one

local Arena = require("../Data/Arena")
local Crests = require("../Data/Crests")
local Gear = require("../Data/Gear")
local MetaTypes = require("../Meta/Types")
local Pets = require("../Data/Pets")
local Snapshot = require("./Snapshot")
local Types = require("../BattleSim/Types")
local Units = require("../Data/Units")

type Profile = MetaTypes.Profile

export type Packed = { string }
export type Look = { unitId: string, level: number, awakening: number, skin: string? }

local ArenaTeam = {}

local function packGear(p: Profile, uid: string?): string
	local item = p.gear[uid or ""]
	return if item then `{item.defId}.{item.level}.{item.secondary}` else ""
end

-- `pets`: whether pets are switched on. What is packed stays in the battle and in
-- its replays, so they always come out the same.
function ArenaTeam.pack(p: Profile, slots: { string }, pets: boolean?): Packed
	local out = {}
	for _, id in slots do
		local unit = p.roster[id]
		if unit then
			local weapon, charm = packGear(p, unit.weapon), packGear(p, unit.charm)
			local text = `{id}:{unit.level}:{unit.awakening}:{unit.grade}:{weapon}:{charm}:{unit.skin or ""}`
			if unit.crest and (unit.crestLevel or 0) > 0 then
				text ..= `:{unit.crest}.{unit.crestLevel}`
			end
			table.insert(out, text)
		end
	end
	local pet = p.pets.owned[p.pets.active]
	if pets and pet and #out > 0 then
		table.insert(out, `pet:{pet.petId}:{pet.level}`)
	end
	return out
end

-- The team's pet as BattleSim takes it, or nil.
function ArenaTeam.pet(packed: Packed): Types.PetSnapshot?
	local petId, level = string.match(packed[#packed] or "", "^pet:([%w_]+):(%d+)$")
	return if petId and Pets.byId[petId] then Pets.snapshot(petId, tonumber(level) :: number) else nil
end

local function read(text: string): (string?, Snapshot.UnitOptions, string?)
	local part = string.split(text, ":")
	if #part < 7 or #part > 8 or not Units.byId[part[1]] then
		return nil, {}, nil
	end
	local gear: { [MetaTypes.StatId]: number } = {}
	local items: { Types.ItemEffect } = {}
	for i = 5, 6 do
		local defId, level, secondary = string.match(part[i], "^([%w_]+)%.(%d+)%.([%u_]+)$")
		if defId and Gear.byId[defId] then
			local effect = Gear.effect(defId)
			if effect then
				table.insert(items, effect)
			end
			for stat, amount in Gear.bonuses(defId, tonumber(level) :: number, secondary :: any) do
				gear[stat] = (gear[stat] or 0) + amount
			end
		end
	end
	local crest, crestLevel = string.match(part[8] or "", "^([%w_]+)%.(%d+)$")
	for stat, amount in Crests.bonuses(crest, tonumber(crestLevel)) do
		gear[stat] = (gear[stat] or 0) + amount
	end
	local options: Snapshot.UnitOptions = {
		level = tonumber(part[2]) or 1,
		awakening = tonumber(part[3]) or 0,
		grade = tonumber(part[4]) or 0,
		gear = gear,
		items = if #items > 0 then items else nil,
	}
	return part[1], options, if part[7] ~= "" then part[7] else nil
end

-- What to draw. Units that aren't in the game anymore are left out here and in
-- the battle alike.
function ArenaTeam.looks(packed: Packed): { Look }
	local out: { Look } = {}
	for _, text in packed do
		local unitId, options, skin = read(text)
		if unitId then
			local look: Look = {
				unitId = unitId,
				level = options.level :: number,
				awakening = options.awakening :: number,
				skin = skin,
			}
			table.insert(out, look)
		end
	end
	return out
end

function ArenaTeam.snapshot(packed: Packed): Types.TeamSnapshot
	local team = {}
	for _, text in packed do
		local unitId, options = read(text)
		if unitId then
			table.insert(team, Snapshot.unit(unitId, options))
		end
	end
	return Snapshot.oneOfEach(team)
end

local function teamPower(team: Types.TeamSnapshot): number
	local total = 0
	for _, unit in team do
		total += Snapshot.power(unit.stats)
	end
	return total
end

function ArenaTeam.power(packed: Packed): number
	return math.floor(teamPower(ArenaTeam.snapshot(packed)) + 0.5)
end

-- The two teams of an Arena battle. If one is more than GAP times stronger, the
-- other gets more HP and ATK until it isn't; `lift` says how much, as shares.
function ArenaTeam.fight(a: Packed, b: Packed): (Types.TeamSnapshot, Types.TeamSnapshot, { A: number, B: number })
	local teamA, teamB = ArenaTeam.snapshot(a), ArenaTeam.snapshot(b)
	local lift = { A = 0, B = 0 }
	if #teamA == 0 or #teamB == 0 then
		return teamA, teamB, lift
	end
	local powerA, powerB = teamPower(teamA), teamPower(teamB)
	local ratio = math.max(powerA, powerB) / math.min(powerA, powerB) / Arena.GAP
	if ratio > 1 then
		local weak = if powerA < powerB then teamA else teamB
		for _, unit in weak do
			-- Power grows with the root of HP x ATK, so both by the same share.
			unit.stats.hp = math.floor(unit.stats.hp * ratio)
			unit.stats.atk = math.floor(unit.stats.atk * ratio)
		end
		lift[if weak == teamA then "A" else "B"] = ratio - 1
	end
	return teamA, teamB, lift
end

return table.freeze(ArenaTeam)
