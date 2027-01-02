--!strict
-- Guilds in a list: those with room, one found by its name, or the best of the week.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Emblem = require("./Emblem")
local Kit = require("../../UI")
local Net = require("../../App/Net")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Guilds = require(ReplicatedStorage.Shared.Data.Guilds)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

local Theme = Kit.Theme

local List = {}

local ROW = 64

type Card = Protocol.GuildCard

local function row(parent: Instance, card: Card, place: number?, width: number): GuiObject
	local mine = card.id == Store.profile.guild.id
	local line = Kit.panel(parent, {
		Name = "Guild" .. (place or ""),
		tone = if mine then "blue" else "raised",
		Size = UDim2.fromOffset(width, ROW - 4),
	})
	local x = 8
	if place then
		Kit.heading(line, tostring(place), {
			Name = "Place",
			Position = UDim2.fromOffset(4, 0),
			Size = UDim2.new(0, 44, 1, 0),
			TextColor3 = if place <= 3 then Theme.GOLD else Theme.MUTED,
			fit = true,
		})
		x = 52
	end
	Emblem.new(line, card.emblem, 46, { Position = UDim2.fromOffset(x, 7), ZIndex = 2 })
	Kit.heading(line, card.name, {
		raw = true,
		Name = "GuildName",
		Position = UDim2.fromOffset(x + 56, 8),
		Size = UDim2.new(1, -x - 56 - 250, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.body(line, `Level {card.level}, {card.members} of {Guilds.SIZE} members`, {
		Name = "About",
		Position = UDim2.fromOffset(x + 56, 34),
		Size = UDim2.new(1, -x - 56 - 250, 0, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		fit = true,
	})
	local right = if place then -12 else -136
	Kit.icon(line, "CHEST", { Name = "Chest", Position = UDim2.new(1, right - 106, 0, 14) })
	Kit.heading(line, Text.short(card.points), {
		Name = "Points",
		Position = UDim2.new(1, right - 70, 0, 0),
		Size = UDim2.new(0, 70, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.GOLD,
		fit = true,
	})
	if not place and not mine then
		local full = card.members >= Guilds.SIZE
		Kit.button(line, {
			Name = "Join",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(120, 48),
			text = if full then "FULL" elseif card.door == "OPEN" then "JOIN" else "ASK",
			kind = if card.door == "OPEN" then "primary" else "secondary",
			enabled = not full,
			onPress = function(button)
				local result = Act.run(button, "Guild.join", { guildId = card.id })
				if result.ok and not result.data.joined then
					Kit.toast("You asked them! You're in as soon as they say yes.", "good")
				end
			end,
		})
	end
	return line
end

-- Fills `parent` (`size` big). Returns a function that loads it: with the name of a
-- guild, "" for all with room, or nothing for the board of the week.
function List.new(parent: Frame, size: Vector2): (query: string?) -> ()
	local loads = 0 -- a late answer is dropped
	return function(query)
		loads += 1
		local mine = loads
		parent:ClearAllChildren()
		Kit.loading(parent, { text = "LOOKING FOR GUILDS" })
		task.spawn(function()
			local result = if query
				then Net.request("Guild.browse", { query = query })
				else Net.request("Guild.top", {})
			if mine ~= loads or not parent.Parent then
				return
			end
			parent:ClearAllChildren()
			local cards: { Card } = if result.ok then result.data.cards else {}
			if #cards == 0 then
				Kit.empty(parent, {
					icon = "GUILD",
					title = if not result.ok
						then "THAT DIDN'T WORK"
						elseif not query then "NO POINTS YET"
						elseif query == "" then "NO OPEN GUILDS YET"
						else "NOT FOUND",
					text = if not result.ok
						then Text.error(result.err)
						elseif not query then "A new week has begun. Be the first on the board!"
						elseif query == "" then "Make the first one and bring your friends!"
						else "Names must be exact. Check how your friend writes it.",
				})
				return
			end
			Kit.grid(parent, {
				Size = UDim2.fromScale(1, 1),
				cell = Vector2.new(size.X - 24, ROW - 4),
				gap = 6,
				columns = 1,
				items = cards,
				render = function(holder, card: Card, index: number)
					return row(holder, card, if query then nil else index, size.X - 24)
				end,
			})
		end)
	end
end

return List
