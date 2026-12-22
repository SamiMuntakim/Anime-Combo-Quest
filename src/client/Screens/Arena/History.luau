--!strict
-- The last battles, both ways: watch them again, or answer a lost defence.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleMode = require("./BattleMode")
local Faces = require("./Faces")
local Kit = require("../../UI")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Arena = require(ReplicatedStorage.Shared.Meta.Domains.Arena)
local State = require(ReplicatedStorage.Shared.Meta.State.Arena)

local Theme = Kit.Theme

local History = {}

local ROW = Vector2.new(644, 78)

local function ago(at: number): string
	local passed = Store.now() - at
	if passed < 60 then
		return "just now"
	end
	return `{string.match(Text.countdown(passed), "^%S+")} ago` -- only the biggest part
end

local function row(parent: Instance, record: State.Record): Frame
	local good = record.won
	local root = Kit.panel(parent, {
		Name = "Record",
		Size = UDim2.fromOffset(ROW.X, ROW.Y),
		edge = if good then Theme.GOOD else Theme.BAD,
	})
	Kit.icon(root, if record.attack then "WEAPON" else "SHIELD", {
		Name = "Side",
		Position = UDim2.fromOffset(12, 15),
		Size = UDim2.fromOffset(48, 48),
	})
	local name = record.rival.name
	Kit.heading(
		root,
		if record.attack
			then (if good then "YOU WON" else "YOU LOST")
			elseif good then "DEFENCE HELD"
			else "DEFENCE LOST",
		{
			Name = "Outcome",
			Position = UDim2.fromOffset(70, 10),
			Size = UDim2.fromOffset(160, 18),
			TextSize = Theme.SMALL,
			TextColor3 = if good then Theme.GOOD else Theme.BAD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		}
	)
	Kit.body(root, if record.attack then `against {name}` else `{name} attacked`, {
		Name = "Who",
		Position = UDim2.fromOffset(70, 29),
		Size = UDim2.fromOffset(160, 22),
		fit = true,
	})
	Kit.body(root, ago(record.at), {
		Name = "When",
		Position = UDim2.fromOffset(70, 51),
		Size = UDim2.fromOffset(160, 18),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
	})
	Faces.row(root, record.rival.team, 42, { Position = UDim2.fromOffset(236, 18) })
	Kit.heading(root, if record.change > 0 then `+{record.change}` else tostring(record.change), {
		Name = "Change",
		Position = UDim2.fromOffset(426, 26),
		Size = UDim2.fromOffset(56, 26),
		TextColor3 = if record.change > 0 then Theme.GOOD elseif record.change < 0 then Theme.BAD else Theme.MUTED,
		fit = true,
	})
	if record.inputs ~= "" then
		Kit.iconButton(root, "REPLAY", {
			Name = "Watch",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 14),
			Size = UDim2.fromOffset(52, 50),
			onPress = function()
				local stageId = `arena-replay-{record.id}`
				if BattleMode.tape(stageId) then
					Router.open("Battle", { stageId = stageId })
				else
					Kit.toast("Some units have changed since this fight, so it can't be shown anymore.", "info")
				end
			end,
		})
	end
	if Arena.canRevenge(record) then
		Kit.button(root, {
			Name = "Revenge",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -68, 0, 14),
			Size = UDim2.fromOffset(92, 50),
			text = "REVENGE",
			textSize = Theme.SMALL,
			kind = "danger",
			enabled = Arena.ticketsLeft(Store.profile, Store.ctx()) > 0 and not Store.profile.arena.battle,
			onDenied = function()
				Kit.toast(
					if Store.profile.arena.battle then "Finish your open fight first." else Text.error("NO_TICKETS"),
					"info"
				)
			end,
			onPress = function()
				Router.open("Battle", { stageId = `arena-revenge-{record.id}` })
			end,
		})
	end
	return root
end

function History.draw(parent: Frame, toRivals: () -> ())
	local list = Store.profile.arena.history
	if #list == 0 then
		local panel = Kit.panel(parent, { Name = "None", Size = UDim2.fromOffset(672, 406) })
		Kit.empty(panel, {
			icon = "CLOCK",
			title = "NO FIGHTS YET",
			text = "Your last 10 fights show up here, so you can watch them again.",
			button = "FIND A RIVAL",
			onPress = toRivals,
		})
		return
	end
	Kit.grid(parent, {
		Size = UDim2.fromOffset(672, 408),
		cell = ROW,
		gap = 6,
		columns = 1,
		items = list,
		render = row,
	})
end

return History
