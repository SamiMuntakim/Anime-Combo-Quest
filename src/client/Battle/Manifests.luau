--!strict
-- Which art a unit is drawn with (docs/CONTRACTS.md §7). Most units have their
-- own sheet in SpriteData, named by their visualManifestId. Some borrow a recoloured
-- one instead: the enemies of later worlds (Battle/Worlds), units whose art isn't drawn yet, and units whose art the live config has switched off
-- (`disabledArt`), which works without a new release.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Worlds = require("./Worlds")

export type Recolor = { hue: number, saturation: number, value: number, keepSkin: boolean }
export type Manifest = { sheet: string, recolor: Recolor }

local function borrow(sheet: string, hue: number, saturation: number, value: number): Manifest
	return {
		sheet = sheet,
		recolor = { hue = hue, saturation = saturation, value = value, keepSkin = true },
	}
end

-- Take a line out once the unit's own folder is in SpriteData.
local STAND_INS: { [string]: Manifest } = {
	iron_monk = borrow("redwake_brute", 200, 1, 1),
	gale_ronin = borrow("redwake_corsair", -35, 1, 1.3),
	venom_shade = borrow("redwake_viper", -150, 1.2, 1.2),
	lotus_sage = borrow("redwake_surgeon", 30, 1.4, 1),
	cherry_blossom_medic = borrow("redwake_tempest", 160, 0.9, 1.2),
}

-- Upcoming units wear these until they are released (`joined` in Data/Units), so
-- there is nothing to take out here afterwards.
local UPCOMING: { [string]: Manifest } = {
	spiky_gold_warrior = borrow("duskveil_twin", 145, 1.6, 1.15),
	azure_slime_king = borrow("redwake_captain", -130, 1, 1.1),
	sand_gourd_guardian = borrow("redwake_corsair", -140, 0.9, 1.2),
	shield_only_hero = borrow("redwake_guard", 100, 1, 0.9),
	drowsy_elf_mage = borrow("redwake_tempest", 60, 0.3, 1.5),
	bargain_day_hero = borrow("redwake_brute", 50, 1.1, 1.2),
	butterfly_physician = borrow("redwake_viper", 25, 1.1, 1.6),
	copy_eye_sensei = borrow("duskveil_trainee", -60, 0.7, 1.6),
	one_boom_wizard = borrow("duskveil_sealer", 90, 1.2, 1.1),
	gentle_tin_giant = borrow("duskveil_boulder", -60, 0.35, 1.3),
	bamboo_muzzle_demon = borrow("duskveil_thorn", 60, 1, 1.2),
	hairpin_healer = borrow("redwake_marksman", 10, 0.85, 1.25),
}

local function wear(looks: { [string]: any })
	for id, look in looks do
		STAND_INS[id] = {
			sheet = look.sheet,
			recolor = {
				hue = look.hue,
				saturation = look.saturation,
				value = look.value,
				keepSkin = look.keepSkin ~= false,
			},
		}
	end
end
for _, world in Worlds do
	wear(world.standIns)
end

-- For switched-off art: a grey stranger, one per element.
local FALLBACKS: { [string]: Manifest } = {
	FIRE = borrow("redwake_marksman", 0, 0.25, 0.8),
	WIND = borrow("redwake_corsair", 0, 0.25, 0.8),
	WATER = borrow("redwake_deckhand", 0, 0.25, 0.8),
	LIGHT = borrow("redwake_surgeon", 0, 0.25, 0.8),
	DARK = borrow("redwake_viper", 0, 0.25, 0.8),
}

local BOSS_SCALE = 1.65

local Manifests = {}

local disabled: { [string]: boolean } = {}

-- A raid boss wears a hero's own art; everyone else goes by their own id.
function Manifests.artOf(defId: string): string
	local boss = Raids.bosses[defId]
	return if boss then boss.art else defId
end

-- How much bigger than its sheet a fighter stands on the battlefield.
function Manifests.scaleOf(defId: string): number
	return if Raids.bosses[defId] then BOSS_SCALE else 1
end

-- The other form a fighter can take in battle, if it has art of its own.
function Manifests.otherForm(defId: string): string?
	local def: any = Units.byId[defId] or Raids.bosses[defId]
	return if def and def.form and Manifests.hasOwnArt(defId) then def.form.id else nil
end

-- The borrowed art for a unit, or nil when it has its own.
function Manifests.borrowed(defId: string): Manifest?
	defId = Manifests.artOf(defId)
	local unit = Units.byId[defId]
	if unit and disabled[defId] then
		return FALLBACKS[unit.element]
	end
	return if unit and unit.upcoming then UPCOMING[defId] else STAND_INS[defId]
end

-- The folder in SpriteData that a unit or mob is drawn from.
function Manifests.sheetOf(defId: string): string
	local manifest = Manifests.borrowed(defId)
	if manifest then
		return manifest.sheet
	end
	local unit = Units.byId[Manifests.artOf(defId)]
	return if unit then unit.visualManifestId else defId
end

-- Whether the unit is drawn with its own finished art, skins and all.
function Manifests.hasOwnArt(defId: string): boolean
	return Manifests.borrowed(defId) == nil
end

-- Whose art to use for a unit that is in another form (BattleSim TRANSFORM): the
-- form's, unless the unit itself is drawn in borrowed art.
function Manifests.formOf(defId: string, formId: string?): string
	return if formId and Manifests.hasOwnArt(defId) then formId else defId
end

-- From the live config. True if anything changed.
function Manifests.setDisabled(ids: { [string]: boolean }): boolean
	local changed = false
	for id in Units.byId do
		changed = changed or disabled[id] ~= ids[id]
	end
	disabled = table.clone(ids)
	return changed
end

return Manifests
