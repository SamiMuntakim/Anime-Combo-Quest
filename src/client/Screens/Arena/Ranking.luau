--!strict
-- The best ratings of all servers.

local Badge = require("./Badge")
local Kit = require("../../UI")
local Net = require("../../App/Net")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(ReplicatedStorage.Shared.Data.Arena)

local Theme = Kit.Theme

local Ranking = {}

local ROW = Vector2.new(644, 44)
local MEDALS = { "gold", "blue", "violet" }

type Row = { userId: number, name: string, score: number }

local function row(parent: Instance, item: Row, place: number): Frame
	local me = item.userId == Players.LocalPlayer.UserId
	local root = Kit.panel(parent, {
		Name = "Place" .. place,
		Size = UDim2.fromOffset(ROW.X, ROW.Y),
		tone = if me then "raised" else "panel",
		edge = if me then Theme.GOLD else nil,
	})
	if place <= 3 then
		Kit.plate(root, {
			Name = "Medal",
			Position = UDim2.fromOffset(6, 5),
			width = 66,
			height = 34,
			tone = MEDALS[place],
			text = tostring(place),
		})
	else
		Kit.heading(
			root,
			tostring(place),
			{ Name = "Number", Size = UDim2.fromOffset(78, ROW.Y), TextSize = Theme.SMALL }
		)
	end
	Badge.new(root, Data.tier(item.score), 38, { Position = UDim2.fromOffset(82, 4) })
	Kit.body(root, item.name, {
		Name = "Player",
		Position = UDim2.fromOffset(132, 0),
		Size = UDim2.fromOffset(350, ROW.Y),
		TextSize = 20,
		TextColor3 = if me then Theme.GOLD else Theme.TEXT,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.heading(root, Text.number(item.score), {
		Name = "Score",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 0),
		Size = UDim2.fromOffset(130, ROW.Y),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	return root
end

function Ranking.draw(parent: Frame)
	local panel = Kit.group(parent, { Name = "Ranking", Size = UDim2.fromOffset(672, 408) })
	local function load()
		panel:ClearAllChildren()
		local waiting = Kit.panel(panel, { Name = "Waiting", Size = UDim2.fromScale(1, 1) })
		Kit.loading(waiting, { text = "LOADING RANKING" })
		local result = Net.request("Leaders.top", { board = "arena" })
		if not panel.Parent then
			return
		elseif result.ok and #result.data.rows > 0 then
			waiting:Destroy()
			Kit.grid(panel, { cell = ROW, gap = 4, columns = 1, items = result.data.rows, render = row })
			return
		end
		waiting:ClearAllChildren()
		local body = Kit.panel(panel, { Name = "Nobody", Size = UDim2.fromScale(1, 1) })
		waiting:Destroy()
		Kit.empty(body, {
			icon = "TROPHY",
			title = if result.ok then "NOBODY HERE YET" else "NO RANKING RIGHT NOW",
			text = if result.ok
				then `Win a fight and your rating of {Text.number(Store.profile.arena.rating)} could be the first!`
				else Text.error(result.err),
			button = if result.ok then nil else "TRY AGAIN",
			onPress = load,
		})
	end
	task.spawn(load)
end

return Ranking
