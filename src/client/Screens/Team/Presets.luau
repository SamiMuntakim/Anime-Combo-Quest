--!strict
-- The row of saved teams, and picking a name for one. Names come from a list,
-- because typed text would need Roblox's filter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Draft = require("./Draft")
local Kit = require("../../UI")
local Store = require("../../App/Store")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)

local Theme = Kit.Theme

local Presets = {}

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
			kind = if name == draft.name then "primary" else "quiet",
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

-- Draws into `parent`, 556×44.
function Presets.draw(parent: Frame, draft: Draft.Draft)
	parent:ClearAllChildren()
	local x = 0
	for i = 1, Economy.TEAM_PRESETS do
		Kit.button(parent, {
			Name = "Preset" .. i,
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.fromOffset(52, 44),
			kind = if i == draft.index then "primary" else "quiet",
			text = tostring(i),
			onPress = function(button)
				if i ~= draft.index then
					draft.settle()
					Act.run(button, "Teams.setActive", { index = i })
				end
			end,
		})
		x += 56
	end
	Kit.button(parent, {
		Name = "Rename",
		Position = UDim2.fromOffset(x + 4, 0),
		Size = UDim2.fromOffset(556 - x - 4, 44),
		kind = "quiet",
		text = string.upper(draft.name),
		textSize = Theme.LABEL,
		onPress = function()
			pickName(draft)
		end,
	})
end

return Presets
