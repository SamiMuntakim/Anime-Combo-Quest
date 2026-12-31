--!strict
-- The unit's crest: pick one of six, for free, and raise it with Forge Ore.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local EarnGuide = require("../../App/EarnGuide")
local Kit = require("../../UI")
local Parts = require("./Parts")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Crests = require(ReplicatedStorage.Shared.Data.Crests)
local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local CrestTab = {}

local CARD = Vector2.new(110, 88)
local STATS =
	{ { "HP", "HP" }, { "ATK", "ATK" }, { "DEF", "DEF" }, { "CRIT_RATE", "CRIT" }, { "CRIT_DMG", "CRIT HIT" } }

-- "+4.8% ATK" at this level
local function gives(id: string, level: number): string
	local bonuses: { [string]: number } = Crests.bonuses(id, level) :: any
	local parts = {}
	for _, stat in STATS do
		local amount = bonuses[stat[1]]
		if amount then
			table.insert(parts, `+{math.floor(amount * 1000 + 0.5) / 10}% {stat[2]}`)
		end
	end
	return table.concat(parts, ", ")
end

-- "HP, ATK, DEF"
local function raises(id: string): string
	local bonuses: { [string]: number } = Crests.byId[id].perLevel :: any
	local parts = {}
	for _, stat in STATS do
		if bonuses[stat[1]] and stat[1] ~= "CRIT_DMG" then
			table.insert(parts, stat[2])
		end
	end
	return table.concat(parts, ", ")
end

function CrestTab.draw(view: Parts.View)
	local area, unitId, p = view.area, view.unitId, Store.profile
	area:ClearAllChildren()
	if not Ftue.unlocked(p, "CRESTS") then
		Parts.closed(area, "CRESTS", "Beat Chapter 5 to give every unit a crest.")
		return
	end
	local unit = p.roster[unitId]
	local level = unit.crestLevel or 0
	local def = Crests.byId[unit.crest or ""]
	for i, crest in Crests.list do
		local worn = def == crest
		local card = Kit.button(area, {
			Name = "Crest_" .. crest.id,
			tone = if worn then crest.tone else "panel",
			Position = UDim2.fromOffset((i - 1) % 3 * (CARD.X + 7), (i - 1) // 3 * (CARD.Y + 6)),
			Size = UDim2.fromOffset(CARD.X, CARD.Y),
			onPress = function(button)
				if not worn then
					Act.run(button, "Crests.choose", { unitId = unitId, crestId = crest.id })
				end
			end,
		}).face
		Kit.icon(card, crest.icon, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(32, 32),
		})
		Kit.heading(card, string.upper((string.gsub(crest.name, " Crest", ""))), {
			Name = "CrestName",
			Position = UDim2.fromOffset(4, 38),
			Size = UDim2.new(1, -8, 0, 20),
			TextSize = Theme.SMALL,
			TextColor3 = if worn then Theme.TEXT else Theme.MUTED,
			fit = true,
		})
		Kit.body(card, raises(crest.id), {
			Name = "Raises",
			Position = UDim2.fromOffset(4, 58),
			Size = UDim2.new(1, -8, 0, 20),
			TextSize = Theme.NOTE,
			TextColor3 = if worn then Theme.TEXT else Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Center,
			fit = true,
		})
		if worn then
			Kit.icon(card, "CHECK", { Position = UDim2.new(1, -26, 0, 4), Size = UDim2.fromOffset(20, 20) })
		end
	end

	local card = Kit.panel(area, {
		Name = "Chosen",
		tone = "raised",
		Position = UDim2.fromOffset(0, 188),
		Size = UDim2.new(1, 0, 0, 66),
	})
	Kit.heading(card, if def then `{def.name}  •  LEVEL {level} OF {Crests.MAX}` else "PICK A CREST", {
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -28, 0, 22),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local text = "Changing it is free and keeps its level."
	if def and level == 0 then
		text = `Level 1 gives {gives(def.id, 1)}.`
	elseif def and level < Crests.MAX then
		text = `{gives(def.id, level)}. Next: {gives(def.id, level + 1)}.`
	elseif def then
		text = `{gives(def.id, level)}. As high as it goes!`
	end
	Kit.body(card, text, {
		Name = "Gives",
		Position = UDim2.fromOffset(14, 32),
		Size = UDim2.new(1, -28, 0, 24),
		TextSize = Theme.NOTE,
		fit = true,
	})
	local costs = Upgrades.crestCost(unit.crestLevel)
	if not def or not costs then
		return
	end
	Parts.costs(area, 260, costs)
	local short = Parts.short(costs)
	local before = Snapshot.unitPower(p, unitId)
	local after = Snapshot.unitPower(p, unitId, { crestLevel = level + 1 })
	Kit.hero(area, {
		Name = "Raise",
		Position = UDim2.fromOffset(-4, 308),
		Size = UDim2.fromOffset(352, 88),
		kind = if short then "secondary" else "primary",
		text = if short then "GET MORE" else "RAISE CREST",
		textSize = Theme.HEADING,
		icon = "GEAR_ORE",
		iconSize = 36,
		note = if short then "Ways to earn it" else `Power {Text.number(before)} > {Text.number(after)}`,
		onPress = function(button)
			if short then
				EarnGuide.open(short)
			elseif Act.run(button, "Crests.raise", { unitId = unitId }).ok then
				view.cheer("awaken")
			end
		end,
	})
end

return CrestTab
