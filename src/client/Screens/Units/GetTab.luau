--!strict
-- How to get a unit the player doesn't have: summon, or trade summon points for it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local EarnGuide = require("../../App/EarnGuide")
local Kit = require("../../UI")
local Parts = require("./Parts")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local GetTab = {}

function GetTab.draw(view: Parts.View)
	local area, unitId, p = view.area, view.unitId, Store.profile
	area:ClearAllChildren()
	local def = Units.byId[unitId]
	Parts.stats(area, 0, Snapshot.fromProfile(p, unitId).stats)
	local cost = Upgrades.exchangeCost(unitId)
	local need, have = cost.SUMMON_POINTS, p.wallet.SUMMON_POINTS or 0
	local card = Kit.panel(area, {
		Name = "Exchange",
		title = "TRADE POINTS",
		tone = "raised",
		Position = UDim2.fromOffset(0, 154),
		Size = UDim2.new(1, 0, 0, 146),
	})
	Kit.icon(card, "SUMMON_POINTS", { Position = UDim2.fromOffset(14, 42), Size = UDim2.fromOffset(32, 32) })
	Kit.bar(card, {
		Position = UDim2.fromOffset(54, 46),
		Size = UDim2.new(1, -70, 0, 26),
		value = have,
		max = need,
		tone = "violet",
		text = `{Text.number(have)} / {Text.number(need)}`,
	})
	local enough = have >= need
	Kit.button(card, {
		Name = "Trade",
		Position = UDim2.fromOffset(12, 84),
		Size = UDim2.new(1, -24, 0, 52),
		kind = if enough then "good" else "quiet",
		text = if enough then "TRADE FOR THIS UNIT" else "HOW TO GET POINTS",
		textSize = Theme.SMALL,
		onPress = function(button)
			if not enough then
				EarnGuide.open("SUMMON_POINTS")
				return
			end
			local sure = Kit.confirm({
				title = "TRADE POINTS?",
				text = `Trade {Text.number(need)} points for {def.name}?`,
				yes = "TRADE",
				icon = "SUMMON_POINTS",
			})
			if sure and Act.run(button, "Roster.exchange", { unitId = unitId }).ok then
				Kit.rewards(
					{ { kind = "unit", id = unitId, amount = 1, new = true, name = def.name } },
					{ title = "NEW TEAMMATE!" }
				)
			end
		end,
	})
	if Screens.canOpen("Summon") then
		Kit.hero(area, {
			Name = "Summon",
			Position = UDim2.fromOffset(-4, 312),
			Size = UDim2.fromOffset(352, 88),
			tone = "pink",
			text = "SUMMON",
			textSize = Theme.HEADING,
			icon = "SUMMON",
			iconSize = 40,
			note = "Any unit can show up",
			onPress = function()
				Router.open("Summon")
			end,
		})
	end
end

return GetTab
