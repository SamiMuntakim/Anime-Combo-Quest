--!strict
-- What you see when you tap someone on the plaza: who they are, what they have
-- done, and what you can do together.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local CosmeticArt = require("../../UI/CosmeticArt")
local Emblem = require("../Guild/Emblem")
local Kit = require("../../UI")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local LEFT = 200 -- the unit's half

local function row(parent: Instance, icon: string, name: string, value: string, y: number)
	local line = Kit.panel(parent, {
		Name = name,
		tone = "raised",
		Position = UDim2.fromOffset(LEFT + 16, y),
		Size = UDim2.new(1, -LEFT - 16, 0, 44),
	})
	Kit.icon(line, icon, { Position = UDim2.fromOffset(8, 6) })
	Kit.body(line, name, {
		Position = UDim2.fromOffset(48, 0),
		Size = UDim2.new(1, -140, 1, 0),
		TextColor3 = Theme.MUTED,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.heading(line, value, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 0),
		Size = UDim2.new(0, 100, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Theme.GOLD,
		fit = true,
	})
end

local Card = {}

function Card.open(look: Protocol.PlazaLook)
	local window = Kit.window({ title = "PLAYER", size = Vector2.new(560, 380) })
	local body = window.body
	local stage = Kit.panel(body, { Name = "Stage", tone = "raised", Size = UDim2.fromOffset(LEFT, 224) })
	local unit = Units.byId[look.unit]
	Kit.figure(stage, {
		unitId = look.unit,
		skin = look.skin,
		aura = look.aura,
		trail = look.trail,
		Position = UDim2.fromOffset(LEFT / 2 + (if look.trail then 20 else 0), 176),
		ZIndex = 2,
	})
	Kit.body(stage, unit.name, {
		Name = "UnitName",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -6),
		Size = UDim2.new(1, -16, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
		fit = true,
	})

	local x = LEFT + 16
	if look.vip then
		Kit.icon(body, "CROWN", { Name = "Vip", Position = UDim2.fromOffset(x, 2) })
		x += 40
	end
	Kit.body(body, look.name, {
		Name = "PlayerName",
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.new(1, -x, 0, 36),
		TextSize = 26,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if look.title then
		CosmeticArt.nameplate(
			body,
			look.title,
			{ Position = UDim2.fromOffset(LEFT + 12, 42), height = 30, width = 270 }
		)
	end
	row(body, "WAVES", "Best wave", Text.number(look.best), 84)
	row(body, "STAR", "Story stars", Text.number(look.stars), 134)
	if look.guild then
		local line = Kit.panel(body, {
			Name = "Guild",
			tone = "raised",
			Position = UDim2.fromOffset(LEFT + 16, 184),
			Size = UDim2.new(1, -LEFT + 16, 0, 40),
		})
		Emblem.new(line, look.guild.emblem, 32, { Position = UDim2.fromOffset(8, 4) })
		Kit.body(line, look.guild.name, {
			Name = "GuildName",
			Position = UDim2.fromOffset(48, 0),
			Size = UDim2.new(1, -56, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end

	local actions = Kit.stack(body, {
		Name = "Actions",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 52),
		across = true,
		alignX = "Right",
		gap = 12,
	})
	local count = 0
	if Protocol.SERVER_REQUESTS["Arena.spar"] and Screens.canOpen("Arena") then
		count += 1
		Kit.button(actions, {
			Name = "Spar",
			text = "SPAR",
			icon = "WEAPON",
			kind = "primary",
			Size = UDim2.fromOffset(180, 52),
			LayoutOrder = 2,
			onPress = function(button)
				local result = Act.run(button, "Arena.spar", { userId = look.userId })
				if result.ok and not window.closed then
					Router.open("Battle", { stageId = result.data.stageId })
				end
			end,
		})
	end
	if Store.flag("GIFTS") and look.gifts and Screens.canOpen("Shop") then
		count += 1
		Kit.button(actions, {
			Name = "Gift",
			text = "GIVE A GIFT",
			icon = "GIFT",
			Size = UDim2.fromOffset(230, 52),
			LayoutOrder = 1,
			onPress = function()
				Router.open("Shop", { friend = { userId = look.userId, name = look.name } })
			end,
		})
	end
	if count == 0 then
		Kit.button(actions, {
			Name = "Bye",
			text = "NICE TEAM!",
			kind = "primary",
			Size = UDim2.fromOffset(200, 52),
			onPress = window.close,
		})
	end
end

return Card
