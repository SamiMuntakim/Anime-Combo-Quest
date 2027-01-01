--!strict
-- The saved teams: one button with the team that is on, a window with all six, and
-- picking a name for one. Names come from a list, because typed text would need
-- Roblox's filter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Draft = require("./Draft")
local Kit = require("../../UI")
local Store = require("../../App/Store")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)

local Theme = Kit.Theme

local Presets = {}

local ROW = Vector2.new(286, 88)
local GAP = 10
local FACE = 48

local function pickName(draft: Draft.Draft)
	local window = Kit.window({ title = "TEAM NAME", size = Vector2.new(640, 330) })
	local names = table.clone(Economy.TEAM_NAMES)
	if not Store.flag("EVENTS") then
		table.remove(names, table.find(names, "Event"))
	end
	for i, name in names do
		Kit.button(window.body, {
			Name = "Name" .. i,
			Position = UDim2.fromOffset((i - 1) % 4 * 150, (i - 1) // 4 * 58),
			Size = UDim2.fromOffset(144, 52),
			kind = if name == draft.name then "picked" else "quiet",
			text = string.upper(name),
			textSize = Theme.SMALL,
			onPress = function()
				draft.name = name
				window.close()
				draft.save()
			end,
		})
	end
end

local function open(draft: Draft.Draft)
	local rows = math.ceil(Economy.TEAM_PRESETS / 2)
	local window = Kit.window({
		title = "YOUR TEAMS",
		size = Vector2.new(2 * (ROW.X + GAP) - GAP + 40, rows * (ROW.Y + GAP) + 52 + 84),
	})
	for i = 1, Economy.TEAM_PRESETS do
		local saved = Store.profile.teams.presets[i]
		local on = i == draft.index
		local slots = if on then draft.slots elseif saved then saved.slots else {}
		local name = if on then draft.name elseif saved then saved.name else `Team {i}`
		local card: Kit.Button
		card = Kit.button(window.body, {
			Name = "Preset" .. i,
			Position = UDim2.fromOffset((i - 1) % 2 * (ROW.X + GAP), (i - 1) // 2 * (ROW.Y + GAP)),
			Size = UDim2.fromOffset(ROW.X, ROW.Y),
			kind = if on then "picked" else "quiet",
			onPress = function(button)
				if on then
					window.close()
					return
				end
				draft.settle()
				if Act.run(button, "Teams.setActive", { index = i }).ok then
					window.close()
				end
			end,
		})
		Kit.heading(card.face, tostring(i), {
			Name = "Number",
			TextColor3 = Theme.inkOn(if on then "snow" else "quiet"),
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(0, 28, 1, 0),
		})
		Kit.heading(card.face, string.upper(name), {
			Name = "TeamName",
			TextColor3 = Theme.inkOn(if on then "snow" else "quiet"),
			Position = UDim2.fromOffset(46, 4),
			Size = UDim2.new(1, -54, 0, 20),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
			title = true,
		})
		local x = 46
		for _, unitId in slots do
			if unitId ~= "" then
				Kit.portrait(card.face, unitId, {
					Name = "Face" .. x,
					Position = UDim2.fromOffset(x, 25),
					Size = UDim2.fromOffset(FACE, FACE),
				})
				x += FACE + 8
			end
		end
		if x == 46 then
			Kit.body(card.face, "Empty", {
				Name = "Empty",
				Position = UDim2.fromOffset(46, 30),
				Size = UDim2.fromOffset(120, 36),
				TextColor3 = Theme.MUTED,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
		end
	end
	Kit.button(window.body, {
		Name = "Rename",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(300, 48),
		kind = "secondary",
		text = `NEW NAME FOR TEAM {draft.index}`,
		textSize = Theme.SMALL,
		onPress = function()
			window.close()
			pickName(draft)
		end,
	})
end

-- Draws into `parent`, 556×44.
function Presets.draw(parent: Frame, draft: Draft.Draft)
	parent:ClearAllChildren()
	local own = string.upper(draft.name)
	local plain = `TEAM {draft.index}`
	local button = Kit.button(parent, {
		Name = "Teams",
		Size = UDim2.fromOffset(300, 44),
		kind = "quiet",
		icon = "TEAM",
		iconSize = 24,
		text = if own == plain then plain else `{plain}: {own}`,
		textSize = Theme.SMALL,
		onPress = function()
			open(draft)
		end,
	})
	Kit.icon(button.face, "ARROW_DOWN", {
		Name = "Opens",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
	})
end

return Presets
