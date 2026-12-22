--!strict
-- Putting on what a product gave: every skin on its unit, and everything else
-- on the player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Store = require("../../App/Store")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Ownership = require(ReplicatedStorage.Shared.Meta.Ownership)

local Equip = {}

local function worn(cosmeticId: string): boolean
	local def = Cosmetics.byId[cosmeticId]
	if def.kind == "SKIN" then
		local unit = Store.profile.roster[def.unitId :: string]
		return unit ~= nil and unit.skin == cosmeticId
	end
	return Store.profile.equipped[def.kind] == cosmeticId
end

-- The ones that can be put on: owned, and for skins their unit too.
local function usable(cosmeticIds: { string }): { string }
	local out = {}
	for _, id in cosmeticIds do
		local unitId = Cosmetics.byId[id].unitId
		if Ownership.has(Store.profile, Store.session.passes, id) and (not unitId or Store.profile.roster[unitId]) then
			table.insert(out, id)
		end
	end
	return out
end

-- "NONE" when nothing in the list can be put on.
function Equip.state(cosmeticIds: { string }): "ON" | "OFF" | "NONE"
	local ids = usable(cosmeticIds)
	for _, id in ids do
		if not worn(id) then
			return "OFF"
		end
	end
	return if #ids > 0 then "ON" else "NONE"
end

-- Yields. True if everything went on (or came off).
function Equip.set(button: Kit.Button?, cosmeticIds: { string }, on: boolean): boolean
	for _, id in usable(cosmeticIds) do
		if worn(id) == on then
			continue
		end
		local def = Cosmetics.byId[id]
		local result
		if def.kind == "SKIN" then
			result = Act.run(button, "Loadout.equipSkin", {
				unitId = def.unitId,
				cosmeticId = if on then id else nil,
			})
		elseif on then
			result = Act.run(button, "Loadout.equip", { cosmeticId = id })
		else
			result = Act.run(button, "Loadout.unequip", { kind = def.kind })
		end
		if not result.ok then
			return false
		end
	end
	Kit.Sound.confirm()
	return true
end

return Equip
