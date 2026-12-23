--!strict
-- A unit's two gear places.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Bag = require("./Bag")
local GearText = require("./GearText")
local Kit = require("../../UI")
local Parts = require("./Parts")
local Store = require("../../App/Store")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local Theme = Kit.Theme

local GearTab = {}

-- The set the unit wears, or the one it wears half of.
local function setNote(p: Types.Profile, unit: Types.RosterUnit): { text: string, on: boolean }?
	local weapon = if unit.weapon then p.gear[unit.weapon] else nil
	local charm = if unit.charm then p.gear[unit.charm] else nil
	if weapon and charm and GearData.setOf(weapon.defId, charm.defId) then
		local set = GearText.set(weapon.defId) :: { name: string, text: string }
		return { text = `{set.name} set: {set.text}`, on = true }
	end
	for _, item in { weapon or false, charm or false } :: { any } do
		local set = if item then GearText.set(item.defId) else nil
		if set then
			local other = if item == weapon then "charm" else "weapon"
			return { text = `Add the {set.name} {other}: {set.text}`, on = false }
		end
	end
	return nil
end

function GearTab.draw(view: Parts.View)
	local area, unitId, p = view.area, view.unitId, Store.profile
	area:ClearAllChildren()
	if not Ftue.unlocked(p, "GEAR") then
		Parts.closed(area, "GEAR", "Win Stage 1-6 to get your first gear.")
		return
	end
	local unit = p.roster[unitId]
	for i, slot in { "WEAPON", "CHARM" } do
		local uid = if slot == "WEAPON" then unit.weapon else unit.charm
		local item = if uid then p.gear[uid] else nil
		local card = Kit.panel(area, {
			Name = "Slot_" .. slot,
			tone = "raised",
			Position = UDim2.fromOffset(0, (i - 1) * 112),
			Size = UDim2.new(1, 0, 0, 106),
		})
		local function open()
			Bag.open({ unitId = unitId, slot = slot })
		end
		if uid and item then
			Kit.gearTile(card, {
				defId = item.defId,
				level = item.level,
				favorite = item.favorite,
				Position = UDim2.fromOffset(7, 7),
				onPress = open,
			})
			Kit.body(card, GearData.byId[item.defId].name, {
				Name = "GearName",
				Position = UDim2.fromOffset(110, 6),
				Size = UDim2.new(1, -120, 0, 24),
				TextColor3 = Theme.GOLD,
				fit = true,
			})
			Kit.body(card, GearText.short(item), {
				Name = "Gives",
				Position = UDim2.fromOffset(110, 30),
				Size = UDim2.new(1, -120, 0, 20),
				TextSize = Theme.NOTE,
				fit = true,
			})
			Kit.button(card, {
				Name = "Change",
				Position = UDim2.fromOffset(108, 54),
				Size = UDim2.fromOffset(136, 46),
				kind = "secondary",
				text = "CHANGE",
				textSize = Theme.SMALL,
				onPress = open,
			})
			Kit.button(card, {
				Name = "TakeOff",
				Position = UDim2.fromOffset(250, 54),
				Size = UDim2.fromOffset(86, 46),
				kind = "quiet",
				text = "TAKE OFF",
				textSize = Theme.SMALL,
				onPress = function(button)
					Act.run(button, "Gear.unequip", { unitId = unitId, slot = slot })
				end,
			})
		else
			local add = Kit.button(card, {
				Name = "Add",
				Position = UDim2.fromOffset(7, 7),
				Size = UDim2.fromOffset(92, 92),
				kind = "quiet",
				icon = "PLUS",
				onPress = open,
			})
			add.root.Name = "Add"
			Kit.icon(card, if slot == "WEAPON" then "WEAPON" else "CHARM", { Position = UDim2.fromOffset(112, 14) })
			Kit.heading(card, slot, {
				Position = UDim2.fromOffset(152, 14),
				Size = UDim2.new(1, -162, 0, 32),
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			Kit.body(card, if slot == "WEAPON" then "Makes hits stronger." else "Makes it tougher.", {
				Position = UDim2.fromOffset(112, 54),
				Size = UDim2.new(1, -122, 0, 40),
				TextColor3 = Theme.MUTED,
				TextYAlignment = Enum.TextYAlignment.Top,
			})
		end
	end

	-- What the gear adds, in the unit's own numbers.
	local bare = Snapshot.fromProfile(p, unitId, { weapon = "-", charm = "-" }).stats
	local worn = Snapshot.fromProfile(p, unitId).stats
	local gains = {}
	for _, stat in { { "hp", "HP" }, { "atk", "ATK" }, { "def", "DEF" } } do
		local gain = (worn :: any)[stat[1]] - (bare :: any)[stat[1]]
		if gain > 0 then
			table.insert(gains, `+{gain} {stat[2]}`)
		end
	end
	local note = setNote(p, unit)
	local total = Kit.panel(area, {
		Name = "Gains",
		Position = UDim2.fromOffset(0, 224),
		Size = UDim2.new(1, 0, 0, if note then 80 else 62),
	})
	if note then
		Kit.body(total, note.text, {
			Name = "Set",
			Position = UDim2.fromOffset(16, 32),
			Size = UDim2.new(1, -32, 0, 42),
			TextSize = Theme.NOTE,
			TextColor3 = if note.on then Theme.GOLD else Theme.MUTED,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	Kit.body(total, if #gains > 0 then `Gear adds {table.concat(gains, ", ")}.` else "No gear on yet.", {
		Position = UDim2.fromOffset(16, if note then 6 else 0),
		Size = if note then UDim2.new(1, -32, 0, 26) else UDim2.new(1, -32, 1, 0),
		TextColor3 = if #gains > 0 then Theme.GOOD else Theme.MUTED,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local best = Kit.hero(area, {
		Name = "EquipBest",
		Position = UDim2.fromOffset(-4, 308),
		Size = UDim2.fromOffset(352, 92),
		kind = "primary",
		text = "EQUIP BEST",
		textSize = Theme.HEADING,
		icon = "WEAPON",
		iconSize = 40,
		note = "Uses only free gear",
		onPress = function(button)
			local result = Act.run(button, "Gear.equipBest", { unitId = unitId })
			if result.ok and result.data.changed then
				view.cheer()
			elseif result.ok then
				Kit.toast("This is already the best free gear.", "good")
			end
		end,
	})
	Kit.anchor("Home.Units", best.root)
end

return GearTab
