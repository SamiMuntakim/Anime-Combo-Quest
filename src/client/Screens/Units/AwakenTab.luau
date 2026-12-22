--!strict
-- The three awakening tiers: what each one gives, and what the next one costs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local EarnGuide = require("../../App/EarnGuide")
local Kit = require("../../UI")
local Parts = require("./Parts")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Awakening = require(ReplicatedStorage.Shared.Content.Awakening)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local Moves = require(ReplicatedStorage.Shared.Data.Moves)
local Passives = require(ReplicatedStorage.Shared.Data.Passives)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local AwakenTab = {}

local function tiers(unitId: string): { { title: string, text: string } }
	local def = Units.byId[unitId]
	local passive = Passives[def.passive]
	-- The awakened text is the normal one plus "Awakened: what is new".
	local new =
		string.gsub(string.sub(Awakening.passive(passive).text or "", #(passive.text or "") + 2), "^Awakened: ", "")
	return {
		{
			title = `BETTER {string.upper(passive.name)}`,
			text = string.upper(string.sub(new, 1, 1)) .. string.sub(new, 2),
		},
		{
			title = "BIGGER ULT",
			text = `{Moves[def.kit.ULT].name} is {Text.percent(Economy.AWAKEN_POTENCY)} stronger.`,
		},
		{ title = "MORE POWER", text = `+{Text.percent(Economy.AWAKEN_STATS)} HP, ATK and DEF.` },
	}
end

function AwakenTab.draw(view: Parts.View)
	local area, unitId, p = view.area, view.unitId, Store.profile
	area:ClearAllChildren()
	if not Ftue.unlocked(p, "AWAKEN") then
		Parts.closed(area, "AWAKENING", "Win Stage 1-8 to awaken your units with shards.")
		return
	end
	local unit = p.roster[unitId]
	for i, tier in tiers(unitId) do
		local got, next = unit.awakening >= i, unit.awakening == i - 1
		local card = Kit.panel(area, {
			Name = "Tier" .. i,
			tone = if got or next then "raised" else "panel",
			edge = if next then Theme.GOLD else nil,
			Position = UDim2.fromOffset(0, (i - 1) * 82),
			Size = UDim2.new(1, 0, 0, 76),
		})
		Kit.icon(card, if got then "STAR" else "STAR_EMPTY", {
			Name = "Star",
			Position = UDim2.fromOffset(10, 14),
			Size = UDim2.fromOffset(48, 48),
		})
		Kit.heading(card, tier.title, {
			Position = UDim2.fromOffset(68, 8),
			Size = UDim2.new(1, -110, 0, 20),
			TextSize = Theme.SMALL,
			TextColor3 = if got or next then Theme.GOLD else Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		Kit.body(card, tier.text, {
			Name = "Gives",
			Position = UDim2.fromOffset(68, 30),
			Size = UDim2.new(1, -78, 0, 40),
			TextSize = Theme.NOTE,
			TextColor3 = if got or next then Theme.TEXT else Theme.MUTED,
			TextYAlignment = Enum.TextYAlignment.Top,
			fit = true,
		})
		if got then
			Kit.icon(card, "CHECK", { Position = UDim2.new(1, -36, 0, 4), Size = UDim2.fromOffset(28, 28) })
		end
	end
	local costs = Upgrades.awakenCost(unit.awakening)
	if not costs then
		Kit.panel(area, {
			Name = "Full",
			tone = "raised",
			edge = Theme.GOLD,
			title = "FULLY AWAKENED!",
			Position = UDim2.fromOffset(0, 262),
			Size = UDim2.new(1, 0, 0, 50),
		})
		return
	end
	Parts.costs(area, 250, costs)
	local short = Parts.short(costs)
	local before = Snapshot.unitPower(p, unitId)
	local after = Snapshot.unitPower(p, unitId, { awakening = unit.awakening + 1 })
	local go = Kit.hero(area, {
		Name = "Awaken",
		Position = UDim2.fromOffset(-4, 304),
		Size = UDim2.fromOffset(352, 92),
		kind = if short then "secondary" else "primary",
		text = if short then "GET MORE" else "AWAKEN",
		textSize = Theme.HEADING,
		icon = if short then short else "STAR",
		iconSize = 36,
		note = if short
			then "Ways to earn it"
			elseif after > before then `Power {Text.number(before)} > {Text.number(after)}`
			else `Star {unit.awakening + 1} of {#Economy.AWAKEN}`,
		onPress = function(button)
			if short then
				EarnGuide.open(short)
			elseif Act.run(button, "Roster.awaken", { unitId = unitId }).ok then
				view.cheer()
			end
		end,
	})
	Kit.anchor("Home.Units", go.root)
end

return AwakenTab
