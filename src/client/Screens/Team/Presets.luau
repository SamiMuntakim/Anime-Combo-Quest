--!strict
-- The row of saved teams, and picking a name for one. Names come from a list,
-- because typed text would need Roblox's filter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Draft = require("./Draft")
local Kit = require("../../UI")
local ShopLink = require("../../App/ShopLink")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)

local Theme = Kit.Theme

local Presets = {}

local PASS = "PASS_PRESETS"

local function pickName(draft: Draft.Draft)
	local window = Kit.window({ title = "TEAM NAME", size = Vector2.new(640, 330) })
	for i, name in Economy.TEAM_NAMES do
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
	local limit = Teams.limit(Store.session.passes)
	local saved = Store.profile.teams.presets
	local forSale = ShopLink.can(PASS)
	local x = 0
	for i = 1, Economy.TEAM_PRESETS_FREE + Economy.TEAM_PRESETS_PASS do
		local locked = i > limit
		if not locked or saved[i] or forSale then
			local button: Kit.Button
			button = Kit.button(parent, {
				Name = "Preset" .. i,
				Position = UDim2.fromOffset(x, 0),
				Size = UDim2.fromOffset(52, 44),
				kind = if i == draft.index then "primary" elseif locked then nil else "quiet",
				tone = if locked then "panel" else nil,
				icon = if locked then "LOCK" else nil,
				iconSize = 22,
				text = if locked then nil else tostring(i),
				onPress = function()
					if locked then
						if not ShopLink.open(PASS, "team") then
							Kit.toast(Text.error("PRESET_LOCKED"), "info")
						end
					elseif i ~= draft.index then
						draft.settle()
						Act.run(button, "Teams.setActive", { index = i })
					end
				end,
			})
			x += 56
		end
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
