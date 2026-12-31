--!strict
-- Training: pick how many levels, see what they do, level up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local EarnGuide = require("../../App/EarnGuide")
local Kit = require("../../UI")
local Parts = require("./Parts")
local Store = require("../../App/Store")
local TrainTeam = require("./TrainTeam")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Types = require(ReplicatedStorage.Shared.Meta.Types)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local LevelTab = {}

-- The amount picked last, for every unit: "ONE", "FIVE" or "MAX".
local picked = "ONE"

-- For a unit at the top: what raises the top.
local function whatNext(p: Types.Profile, cap: number): string
	local chapter, gain = Upgrades.nextCap(p)
	if not chapter then
		return "Nobody can go higher. Gear and awakening still make this unit stronger."
	end
	return `Beat the boss of Chapter {chapter}, {StageData.chapters[chapter].name}, and the top goes up to {cap + gain}!`
end

function LevelTab.draw(view: Parts.View)
	local area, unitId, p = view.area, view.unitId, Store.profile
	area:ClearAllChildren()
	if not Ftue.unlocked(p, "LEVELING") then
		Parts.closed(area, "TRAINING", "Win Stage 1-1 to start leveling up.")
		return
	end
	local unit = p.roster[unitId]
	local cap = Upgrades.levelCap(p)
	local room = cap - unit.level
	local now = Snapshot.fromProfile(p, unitId).stats
	local amounts = {
		ONE = 1,
		FIVE = math.min(5, room),
		MAX = math.max(1, Upgrades.affordableLevels(p, unitId)),
	}
	local levels = math.min((amounts :: any)[picked], room)

	Kit.heading(area, `LEVEL {unit.level}`, {
		Name = "Level",
		Size = UDim2.fromOffset(170, 34),
		TextSize = Theme.HEADING,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	if room > 0 then
		Kit.icon(area, "ARROW_RIGHT", { Position = UDim2.fromOffset(178, 5), Size = UDim2.fromOffset(24, 24) })
		Kit.heading(area, tostring(unit.level + levels), {
			Name = "NewLevel",
			Position = UDim2.fromOffset(210, 0),
			Size = UDim2.fromOffset(60, 34),
			TextSize = Theme.HEADING,
			TextColor3 = Theme.GOOD,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end
	Kit.heading(area, `TOP {cap}`, {
		Position = UDim2.new(1, -74, 0, 0),
		Size = UDim2.fromOffset(74, 34),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local after = if room > 0 then Snapshot.fromProfile(p, unitId, { level = unit.level + levels }).stats else nil
	if room > 0 then
		Kit.bar(area, {
			Name = "FightXp",
			Position = UDim2.fromOffset(0, 31),
			Size = UDim2.new(1, 0, 0, 22),
			value = unit.xp or 0,
			max = Upgrades.levelXp(unit.level),
			tone = "green",
			text = `FIGHT XP {unit.xp or 0} / {Upgrades.levelXp(unit.level)}`,
		})
	end
	Parts.stats(area, if room > 0 then 54 else 40, now, after)
	if room == 0 then
		local done = Kit.panel(area, {
			Name = "Top",
			tone = "raised",
			edge = Theme.GOLD,
			Position = UDim2.fromOffset(0, 200),
			Size = UDim2.new(1, 0, 0, 150),
		})
		Kit.empty(done, { icon = "CROWN", title = "TOP LEVEL!", text = whatNext(p, cap) })
		TrainTeam.button(area, view.cheer, {
			Position = UDim2.fromOffset(0, 356),
			Size = UDim2.new(1, 0, 0, 50),
			text = "TRAIN TEAM",
		})
		return
	end

	Kit.cycle(area, {
		Name = "Amount",
		Position = UDim2.fromOffset(0, 204),
		Size = UDim2.fromOffset(344, 46),
		icon = "SWAP",
		options = {
			{ id = "ONE", text = "+1 LEVEL" },
			{ id = "FIVE", text = `+{amounts.FIVE} LEVELS` },
			{ id = "MAX", text = `MAX: +{amounts.MAX} LEVELS` },
		},
		selected = picked,
		onPick = function(id: string)
			picked = id
			LevelTab.draw(view)
		end,
	})
	local costs = Upgrades.levelCost(unit.level, levels, unit.xp)
	Parts.costs(area, 256, costs)
	local short = Parts.short(costs)
	local atTop = unit.level + levels >= Upgrades.levelCap(Store.profile)
	local team = TrainTeam.button(area, view.cheer, {
		Position = UDim2.fromOffset(230, 314),
		Size = UDim2.fromOffset(114, 78),
		text = "TEAM",
		note = "Level all",
	})
	local go = Kit.hero(area, {
		Name = "LevelUp",
		Position = UDim2.fromOffset(-4, 308),
		Size = UDim2.fromOffset(if team then 230 else 352, 92),
		kind = if short then "secondary" else "primary",
		text = if short then "GET MORE" else "LEVEL UP",
		textSize = if team then Theme.LABEL else Theme.HEADING,
		icon = if short then short else "ARROW_UP",
		iconSize = 36,
		note = if short then "Ways to earn it" else `To level {unit.level + levels}`,
		onPress = function(button)
			if short then
				EarnGuide.open(short)
			elseif Act.run(button, "Roster.levelUp", { unitId = unitId, levels = levels }).ok then
				view.cheer(if atTop then "levelcap" else "levelup")
			end
		end,
	})
	Kit.anchor("Home.Units", go.root) -- the guide goes on from the hub's button
end

return LevelTab
