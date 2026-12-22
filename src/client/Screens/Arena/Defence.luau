--!strict
-- The team that stands in for the player while others attack it. Until one is
-- picked here it is the active team.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Players = game:GetService("Players")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Lineup = require("../Team/Lineup")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Arena = require(ReplicatedStorage.Shared.Meta.Domains.Arena)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)

local Theme = Kit.Theme

local Defence = {}

local PITCH = Kit.UNIT_SIZE.X + 8

function Defence.draw(parent: Frame)
	local profile = Store.profile
	local own = #profile.arena.defence > 0 -- picked here, not just the active team
	local slots = Arena.defence(profile)
	local busy = false

	local function save(list: { string }, note: string?)
		if busy then
			return
		end
		busy = true
		Act.run(nil, "Arena.setDefence", { slots = list }, { good = note })
		busy = false
	end
	local function toggle(unitId: string)
		local list = table.clone(slots)
		local at = table.find(list, unitId)
		if at then
			if #list == 1 then
				Kit.toast("Your defence needs at least one unit.", "info")
				return
			end
			table.remove(list, at)
		elseif #list == Teams.SIZE then
			Kit.toast("Your defence is full. Tap one of its units to take it out first.", "info")
			return
		else
			table.insert(list, unitId)
		end
		task.spawn(save, list, nil)
	end

	for i = 1, Teams.SIZE do
		local unitId = slots[i]
		local at = UDim2.fromOffset(4 + (i - 1) * PITCH, 0)
		if unitId then
			local unit = profile.roster[unitId]
			Kit.unitTile(parent, {
				Name = "Guard" .. i,
				Position = at,
				unitId = unitId,
				level = unit.level,
				awakening = unit.awakening,
				skin = unit.skin,
				slot = i,
				onPress = function()
					toggle(unitId)
				end,
			})
		else
			local empty = Kit.panel(parent, {
				Name = "Guard" .. i,
				Position = at + UDim2.fromOffset(0, 8),
				Size = UDim2.fromOffset(Kit.UNIT_SIZE.X, Kit.UNIT_SIZE.Y - 8),
			})
			Kit.body(empty, "Tap a unit below", {
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, -20, 1, 0),
				TextColor3 = Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
		end
	end

	local side = Kit.panel(parent, {
		Name = "About",
		Position = UDim2.fromOffset(488, 8),
		Size = UDim2.fromOffset(184, 148),
	})
	Kit.heading(side, `POWER {Text.number(Snapshot.teamPower(profile, slots))}`, {
		Name = "Power",
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.new(1, -16, 0, 20),
		TextSize = Theme.SMALL,
		fit = true,
	})
	Kit.button(side, {
		Name = "Try",
		Position = UDim2.fromOffset(10, 34),
		Size = UDim2.new(1, -20, 0, 50),
		text = "TRY IT",
		icon = "WEAPON",
		kind = "primary",
		onPress = function()
			Router.open("Battle", { stageId = `arena-spar-{Players.LocalPlayer.UserId}` })
		end,
	})
	Kit.button(side, {
		Name = "Follow",
		Position = UDim2.fromOffset(10, 90),
		Size = UDim2.new(1, -20, 0, 48),
		text = if own then "USE MY TEAM" else "SAME AS TEAM",
		textSize = Theme.SMALL,
		kind = "quiet",
		enabled = own,
		onDenied = function()
			Kit.toast("Your defence is the team you play with. Tap a unit to change it.", "info")
		end,
		onPress = function()
			save({}, "Your defence is now the team you play with.")
		end,
	})

	local note = Kit.panel(parent, {
		Name = "Note",
		Position = UDim2.fromOffset(4, 162),
		Size = UDim2.fromOffset(668, 34),
	})
	Kit.body(note, "Rivals fight this team while you're away. They can never take your items, gold or gems.", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.grid(parent, {
		Position = UDim2.fromOffset(0, 198),
		Size = UDim2.fromOffset(672, 214),
		cell = Kit.UNIT_SIZE,
		gap = 8,
		columns = 5,
		items = Lineup.owned({}, "POWER"),
		render = function(grid: Instance, unitId: string)
			local unit = profile.roster[unitId]
			local place = table.find(slots, unitId)
			return Kit.unitTile(grid, {
				Name = "Unit_" .. unitId,
				unitId = unitId,
				level = unit.level,
				awakening = unit.awakening,
				skin = unit.skin,
				slot = place,
				selected = place ~= nil,
				onPress = function()
					toggle(unitId)
				end,
			}).root
		end,
	})
end

return Defence
