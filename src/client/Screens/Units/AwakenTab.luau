--!strict
-- The awakening tiers: what each one gives (tap one to read it), and what the next
-- one costs.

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

-- Heights of a tier that shows what it gives, and of one that is only a line.
local OPEN, CLOSED = 76, 40

-- The tier the player looks at: the next one, until they tap another.
local opened = { unitId = "", awakening = 0, tier = 1 }

local function tiers(unitId: string): { { title: string, text: string } }
	local def = Units.byId[unitId]
	local passive = Passives[def.passive]
	return {
		{
			title = `BETTER {string.upper(passive.name)}`,
			text = Awakening.gain(passive),
		},
		{
			title = "BIGGER ULT",
			text = `{Moves[def.kit.ULT].name} is {Text.percent(Economy.AWAKEN_ULT)} stronger.`,
		},
		{ title = "MORE POWER", text = `+{Text.percent(Economy.AWAKEN_STATS)} HP, ATK and DEF.` },
		{
			title = "SHARPER SKILL",
			text = Awakening.skillGain(Moves[def.kit.SKILL]),
		},
		{ title = "FULL POWER", text = `+{Text.percent(Economy.AWAKEN_TOP_STATS)} HP, ATK and DEF again.` },
	}
end

-- The chapter whose boss lifts the top level to `level`.
local function capChapter(level: number): number
	local cap = Economy.LEVEL_CAP_START
	for id, gain in Economy.LEVEL_CAP_GAIN do
		cap += gain
		if cap >= level then
			return id
		end
	end
	return #Economy.LEVEL_CAP_GAIN
end

function AwakenTab.draw(view: Parts.View)
	local area, unitId, p = view.area, view.unitId, Store.profile
	area:ClearAllChildren()
	if not Ftue.unlocked(p, "AWAKEN") then
		Parts.closed(area, "AWAKENING", "Win Stage 1-8 to awaken your units with shards.")
		return
	end
	local unit = p.roster[unitId]
	if opened.unitId ~= unitId or opened.awakening ~= unit.awakening then
		opened = {
			unitId = unitId,
			awakening = unit.awakening,
			tier = math.min(unit.awakening + 1, #Economy.AWAKEN),
		}
	end
	local y = 0
	for i, tier in tiers(unitId) do
		local got, next = unit.awakening >= i, unit.awakening == i - 1
		local open = opened.tier == i
		local bright = got or next
		local card = Kit.button(area, {
			Name = "Tier" .. i,
			tone = if bright then "raised" else "panel",
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, if open then OPEN else CLOSED),
			onPress = function()
				opened.tier = i
				AwakenTab.draw(view)
			end,
		}).face
		y += (if open then OPEN else CLOSED) + 3
		Kit.icon(card, if got then "STAR" else "STAR_EMPTY", {
			Name = "Star",
			Position = UDim2.fromOffset(10, 5),
			Size = UDim2.fromOffset(24, 24),
		})
		Kit.heading(card, tier.title, {
			Position = UDim2.fromOffset(42, 7),
			Size = UDim2.new(1, -84, 0, 20),
			TextSize = Theme.SMALL,
			TextColor3 = if bright then Theme.GOLD else Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		if open then
			Kit.body(card, tier.text, {
				Name = "Gives",
				Position = UDim2.fromOffset(42, 30),
				Size = UDim2.new(1, -54, 0, 38),
				TextSize = Theme.NOTE,
				TextColor3 = if bright then Theme.TEXT else Theme.MUTED,
				TextYAlignment = Enum.TextYAlignment.Top,
				fit = true,
			})
		end
		if got then
			Kit.icon(card, "CHECK", { Position = UDim2.new(1, -34, 0, 5), Size = UDim2.fromOffset(24, 24) })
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
	Parts.costs(area, 252, costs)
	local low = Upgrades.awakenLevel(unit)
	local short = Parts.short(costs)
	local before = Snapshot.unitPower(p, unitId)
	local after = Snapshot.unitPower(p, unitId, { awakening = unit.awakening + 1 })
	local go = Kit.hero(area, {
		Name = "Awaken",
		Position = UDim2.fromOffset(-4, 304),
		Size = UDim2.fromOffset(352, 92),
		kind = if low or short then "secondary" else "primary",
		text = if low then `LEVEL {low}` elseif short then "GET MORE" else "AWAKEN",
		textSize = Theme.HEADING,
		icon = if low then "LOCK" elseif short then short else "STAR",
		iconSize = 36,
		enabled = low == nil,
		note = if low
			then (if low > Upgrades.levelCap(p) then `Beat Chapter {capChapter(low)} for it` else "Reach it first")
			elseif short then "Ways to earn it"
			elseif after > before then `Power {Text.number(before)} > {Text.number(after)}`
			else `Star {unit.awakening + 1} of {#Economy.AWAKEN}`,
		onPress = function(button)
			if short then
				EarnGuide.open(short)
			elseif Act.run(button, "Roster.awaken", { unitId = unitId }).ok then
				view.cheer("awaken")
			end
		end,
	})
	Kit.anchor("Home.Units", go.root)
end

return AwakenTab
