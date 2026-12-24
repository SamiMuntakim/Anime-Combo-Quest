--!strict
-- The TOWN tab of the quests: everybody who lives on the plaza, what they want and how
-- far it is, so nobody has to walk there. A person in a row is as good as a tap on them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Errand = require("./Errand")
local Kit = require("../../UI")
local TaskRow = require("./TaskRow")
local Town = require("../../App/Town")

local Rules = require(ReplicatedStorage.Shared.Meta.Domains.Town)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Store = require("../../App/Store")
local Townsfolk = require(ReplicatedStorage.Shared.Data.Townsfolk)

local Theme = Kit.Theme

local TownTab = {}

local function stageName(stageId: string): string
	local stage = StageData.get(stageId) :: StageData.StageDef
	return `Stage {stage.chapter}-{stage.index}`
end

-- What is there to do with somebody, and the line about it.
local function state(neighbor: Town.Neighbor): (string, string, boolean)
	local view, sign = neighbor.errand, Town.sign(neighbor)
	if not neighbor.here then
		return "", "Away for a while. Nobody knows where to.", false
	elseif view and view.task.ready then
		return "CLAIM", view.errand.text, true
	elseif view and view.taken then
		return if Errand.canGo(view.errand) then "GO" else "", view.errand.text, true
	elseif sign == "TALK" then
		return "TALK", "Has something to tell you", false
	elseif view then
		return "HELP", "Could use some help", false
	elseif neighbor.waitsFor then
		return "TALK", `Next errand after {stageName(neighbor.waitsFor)}`, false
	end
	return "TALK", "Every errand done. A friend for good!", false
end

local ORDER: { [string]: number } = { CLAIM = 1, GO = 2, HELP = 3, TALK = 4, [""] = 5 }

-- Rewards first, then errands under way, then whoever waves.
function TownTab.list(): { Town.Neighbor }
	local all = Town.neighbors()
	local rank: { [any]: number } = {}
	for i, neighbor in all do
		local kind = state(neighbor)
		local waves = Town.sign(neighbor) ~= nil
		rank[neighbor] = ORDER[kind] * 100 + (if kind == "TALK" and waves then -150 else 0) + i
	end
	table.sort(all, function(a, b)
		return rank[a] < rank[b]
	end)
	return all
end

function TownTab.row(parent: Instance, neighbor: Town.Neighbor, size: Vector2): Frame
	local person, view = neighbor.person, neighbor.errand
	local kind, text, shows = state(neighbor)
	local ready = kind == "CLAIM"
	local row = Kit.panel(parent, {
		Name = person.id,
		Size = UDim2.fromOffset(size.X, size.Y),
		tone = if neighbor.finished and Town.sign(neighbor) == nil then "panel" else "raised",
		edge = if ready then Theme.GOLD else nil,
	})
	Errand.face(row, person, 48, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(34, size.Y // 2),
		ImageTransparency = if neighbor.here then 0 else 0.6,
	})
	local right = 118
	local reward = if shows and view then view.errand.reward else {}
	local chips = #Kit.rewardEntries(reward) * 46
	local room = size.X - 66 - right - chips - 10
	Kit.heading(row, person.name, {
		Name = "Name",
		Position = UDim2.fromOffset(66, 8),
		Size = UDim2.fromOffset(if shows then room - 66 else room, 16),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	if shows and view then
		Kit.heading(row, `{math.min(view.task.progress, view.task.target)}/{view.task.target}`, {
			Name = "Progress",
			Position = UDim2.fromOffset(room, 8),
			Size = UDim2.fromOffset(60, 16),
			TextSize = Theme.SMALL,
			TextColor3 = if ready then Theme.GOOD else Theme.TEXT,
			TextXAlignment = Enum.TextXAlignment.Right,
			fit = true,
		})
		TaskRow.chips(row, reward, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -right, 0, size.Y // 2),
		})
	end
	Kit.body(row, text, {
		Name = "Text",
		Position = UDim2.fromOffset(66, 27),
		Size = UDim2.fromOffset(room, size.Y - 33),
		TextSize = Theme.NOTE,
		TextColor3 = if shows then Theme.TEXT else Theme.MUTED,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if kind ~= "" then
		Kit.button(row, {
			Name = "Act",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0, size.Y // 2),
			Size = UDim2.fromOffset(100, 48),
			text = kind,
			kind = if ready then "good" elseif Town.sign(neighbor) then "primary" else "quiet",
			onPress = function()
				if kind == "GO" and view then
					Errand.go(view.errand)
				else
					Town.visit(person.id, Errand.open)
				end
			end,
		})
	end
	return row
end

-- The card beside the list: how many live here, how many errands are done, who is next.
function TownTab.card(parent: Frame, position: UDim2, size: Vector2)
	local p = Store.profile
	local people, done = 0, 0
	local nextOne: Townsfolk.Person? = nil
	for _, id in Townsfolk.order do
		local person = Townsfolk.byId[id]
		if Rules.livesHere(p, person) then
			people += 1
		else
			nextOne = nextOne or person
		end
	end
	local all = 0
	for id in Townsfolk.errands do
		all += 1
		done += if Rules.isDone(p, id) then 1 else 0
	end
	local card = Kit.panel(parent, { Name = "Neighbors", Position = position, Size = UDim2.fromOffset(size.X, size.Y) })
	Kit.plate(card, {
		Name = "Heading",
		Position = UDim2.fromOffset(12, 10),
		width = size.X - 24,
		height = 38,
		tone = "teal",
		text = "NEIGHBORS",
	})
	for i, id in Townsfolk.order do
		local person = Townsfolk.byId[id]
		local lives = Rules.livesHere(p, person)
		local slot = Kit.panel(card, {
			Name = "Face" .. i,
			tone = "raised",
			Position = UDim2.fromOffset(20 + (i - 1) % 4 * 62, 58 + (i - 1) // 4 * 62),
			Size = UDim2.fromOffset(54, 54),
		})
		if lives then
			Errand.face(slot, person, 48, { Position = UDim2.fromOffset(3, 3) })
		else
			Kit.heading(slot, "?", { Size = UDim2.fromScale(1, 1), TextColor3 = Theme.MUTED })
		end
	end
	Kit.bar(card, {
		Position = UDim2.fromOffset(20, 262),
		Size = UDim2.fromOffset(size.X - 40, 24),
		value = done,
		max = all,
	})
	Kit.body(card, if nextOne then `Next to move in: after {stageName(nextOne.after)}` else "Everybody is home!", {
		Name = "Next",
		Position = UDim2.fromOffset(12, 296),
		Size = UDim2.new(1, -24, 0, 34),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
end

return TownTab
