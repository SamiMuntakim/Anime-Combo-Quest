--!strict
-- Type a code, get a gift. Your own unit stands by and says how it went.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local CosmeticView = require("../UI/CosmeticView")
local Kit = require("../UI")
local Lead = require("../App/Lead")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Table = require(ReplicatedStorage.Shared.Meta.Table)

local Theme = Kit.Theme

local HELLO = "Got a code? Type it in and I'll fetch your gift!"
local SHOWN = 6 -- used codes listed

return {
	title = "CODES",
	tone = "violet",
	backdrop = "FESTIVAL",
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "Codes", Size = UDim2.fromScale(1, 1) })
		local unitId, skin = Lead.get()
		local feet = UDim2.fromOffset(200, 428)
		local figure = Kit.figure(root, {
			unitId = unitId,
			skin = skin,
			scale = 2,
			aura = Store.profile.equipped.AURA,
			Position = feet,
		})
		CosmeticView.stage(root, figure, Vector2.new(200, 248), feet)

		-- What the unit says.
		local bubble = Kit.panel(root, {
			Name = "Bubble",
			Position = UDim2.fromOffset(360, 28),
			Size = UDim2.fromOffset(560, 104),
			edge = Theme.tone("violet").light,
		})
		for i = 0, 2 do
			local tail = Instance.new("Frame")
			tail.Name = "Tail" .. i
			tail.AnchorPoint = Vector2.new(1, 0)
			tail.BackgroundColor3 = Theme.tone("violet").light
			tail.BorderSizePixel = 0
			tail.Position = UDim2.fromOffset(2 - i * 8, 58 + i * 6)
			tail.Size = UDim2.fromOffset(8, 18 - i * 6)
			tail.Parent = bubble
		end
		local face = Kit.icon(bubble, "CODES", {
			Name = "Mood",
			Position = UDim2.fromOffset(20, 28),
			Size = UDim2.fromOffset(48, 48),
		})
		local words = Kit.body(bubble, HELLO, {
			Name = "Says",
			Position = UDim2.fromOffset(86, 10),
			Size = UDim2.new(1, -106, 1, -20),
			TextSize = 22,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		local function say(text: string, icon: string, color: Color3)
			words.Text = text
			words.TextColor3 = color
			Kit.setIcon(face, icon)
			Kit.Motion.pop(face, 0.6)
		end

		local desk = Kit.panel(root, {
			Name = "Desk",
			title = "YOUR CODE",
			Position = UDim2.fromOffset(360, 152),
			Size = UDim2.fromOffset(560, 140),
		})
		local redeem: Kit.Button
		local input: any
		local function send()
			local code = input.text()
			if string.match(code, "^%s*$") then
				say("Type a code first, then tap Redeem.", "CODES", Theme.TEXT)
				return
			end
			local result = Act.run(redeem, "Codes.redeem", { code = code }, { quiet = true })
			if ctx.scope.closed then
				return
			elseif not result.ok then
				Kit.Sound.deny()
				say(Text.error(result.err), "INFO", Theme.BAD)
				return
			end
			input.clear()
			say(`{result.data.code} worked! Enjoy your gift.`, "CHECK", Theme.GOOD)
			figure:play("ULT")
			Kit.rewards(Kit.grantedEntries(result.data.granted, Store.profile.gear), { title = "CODE GIFT" })
		end
		input = Kit.textInput(desk, {
			placeholder = "Type it here",
			upper = true,
			limit = 30,
			Position = UDim2.fromOffset(18, 58),
			Size = UDim2.fromOffset(336, 58),
			onSubmit = send,
		})
		redeem = Kit.button(desk, {
			Name = "Redeem",
			Position = UDim2.fromOffset(368, 56),
			Size = UDim2.fromOffset(174, 62),
			text = "REDEEM",
			kind = "primary",
			onPress = send,
		})

		local past = Kit.panel(root, {
			Name = "Past",
			Position = UDim2.fromOffset(360, 312),
			Size = UDim2.fromOffset(560, 132),
		})
		ctx.scope:add(Store.watch({ "codes" }, function()
			for _, child in past:GetChildren() do
				if child.Name ~= "Box" then
					child:Destroy()
				end
			end
			local used = Table.sortedKeys(Store.profile.codes)
			table.sort(used, function(a: string, b: string)
				local x: number, y: number = Store.profile.codes[a], Store.profile.codes[b]
				return if x == y then a < b else x > y
			end)
			Kit.heading(past, if #used > 0 then "CODES YOU USED" else "WHERE TO FIND CODES", {
				Name = "Heading",
				Position = UDim2.fromOffset(18, 14),
				Size = UDim2.new(1, -36, 0, 20),
				TextSize = Theme.SMALL,
				TextColor3 = Theme.GOLD,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			if #used == 0 then
				Kit.body(past, "We share new ones on the game's page when there is an update. Each code works once.", {
					Name = "Where",
					Position = UDim2.fromOffset(18, 42),
					Size = UDim2.new(1, -36, 0, 70),
					TextYAlignment = Enum.TextYAlignment.Top,
				})
				return
			end
			local row = Kit.stack(past, {
				Name = "Used",
				Position = UDim2.fromOffset(18, 44),
				Size = UDim2.new(1, -36, 0, 72),
				across = true,
				wrap = true,
			})
			for i = 1, math.min(#used, SHOWN) do
				Kit.pill(row, { text = used[i], icon = "CHECK", LayoutOrder = i })
			end
		end))
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
