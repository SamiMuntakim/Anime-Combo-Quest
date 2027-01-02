--!strict
-- For players without a guild: what one is good for, guilds to join, and making a new one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Design = require("./Design")
local Kit = require("../../UI")
local List = require("./List")
local Store = require("../../App/Store")

local Guild = require(ReplicatedStorage.Shared.Meta.Domains.Guild)
local Guilds = require(ReplicatedStorage.Shared.Data.Guilds)

local Theme = Kit.Theme

local Find = {}

local LEFT, GAP = 316, 12
local LINES = {
	{ icon = "CHEST", text = "Daily quests, raids and Arena battles fill one chest for everyone." },
	{ icon = "RAID", text = "A boss waits every week. One attack a day, and all damage adds up." },
	{ icon = "TEAM", text = `Up to {Guilds.SIZE} players. Joining is free, and you can leave any time.` },
}

function Find.new(page: Frame, size: Vector2)
	local side = Kit.panel(page, { Name = "About", title = "BETTER TOGETHER", Size = UDim2.fromOffset(LEFT, size.Y) })
	for i, line in LINES do
		local y = 48 + (i - 1) * 82
		Kit.icon(side, line.icon, { Position = UDim2.fromOffset(14, y + 12), Size = UDim2.fromOffset(48, 48) })
		Kit.body(side, line.text, {
			Name = "Line" .. i,
			Position = UDim2.fromOffset(74, y),
			Size = UDim2.new(1, -86, 0, 74),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	local p = Store.profile
	local wait = Guild.cooldown(p, Store.now())
	local y = size.Y - 148
	if p.guild.asked ~= "" then
		Kit.body(side, "You asked a guild to let you in. They will answer soon.", {
			Name = "Asked",
			Position = UDim2.fromOffset(16, y),
			Size = UDim2.new(1, -32, 0, 56),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextColor3 = Theme.GOLD,
			fit = true,
		})
		Kit.button(side, {
			Name = "Cancel",
			Position = UDim2.fromOffset(16, size.Y - 76),
			Size = UDim2.new(1, -32, 0, 60),
			text = "TAKE IT BACK",
			kind = "quiet",
			onPress = function(button)
				Act.run(button, "Guild.cancel")
			end,
		})
	else
		if wait > 0 then
			Kit.countdown(side, {
				Name = "Wait",
				Position = UDim2.fromOffset(16, y),
				Size = UDim2.new(1, -32, 0, 56),
				endsAt = Store.now() + wait,
				now = Store.now,
				prefix = "Next guild in ",
				doneText = "You can join one now!",
				TextColor3 = Theme.GOLD,
				fit = true,
			})
		end
		Kit.button(side, {
			Name = "Create",
			Position = UDim2.fromOffset(16, size.Y - 76),
			Size = UDim2.new(1, -32, 0, 60),
			text = "MAKE A GUILD",
			icon = "PLUS",
			kind = "secondary",
			onPress = function()
				Design.open(nil)
			end,
		})
	end

	local x, wide = LEFT + GAP, size.X - LEFT - GAP
	local spot = Kit.group(page, {
		Name = "Guilds",
		Position = UDim2.fromOffset(x, 56),
		Size = UDim2.fromOffset(wide, size.Y - 56),
	})
	local load = List.new(spot, Vector2.new(wide, size.Y - 56))
	local input: any
	local function search()
		load(input.text())
	end
	input = Kit.textInput(page, {
		Name = "Search",
		placeholder = "Type a guild's name",
		limit = Guilds.NAME_MAX,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(wide - 340, 48),
		onSubmit = search,
	})
	Kit.button(page, {
		Name = "Find",
		Position = UDim2.fromOffset(x + wide - 330, 0),
		Size = UDim2.fromOffset(160, 48),
		text = "FIND",
		kind = "secondary",
		onPress = search,
	})
	Kit.button(page, {
		Name = "All",
		Position = UDim2.fromOffset(x + wide - 160, 0),
		Size = UDim2.fromOffset(160, 48),
		text = "SHOW ALL",
		kind = "quiet",
		onPress = function()
			input.clear()
			load("")
		end,
	})
	load("")
end

return Find
