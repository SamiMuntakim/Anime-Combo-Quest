--!strict
-- The team's longest chain as a line of faces: who starts, who jumps in on
-- which state, and how many hits it all makes. Played out by BattleSim
-- (Meta/TeamChain), so it is what really happens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTheme = require("../../Battle/Theme")
local Guide = require("../Codex/Guide")
local Kit = require("../../UI")
local Store = require("../../App/Store")

local Moves = require(ReplicatedStorage.Shared.Data.Moves)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local TeamChain = require(ReplicatedStorage.Shared.Meta.TeamChain)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local ChainStrip = {}

ChainStrip.SIZE = Vector2.new(556, 116)

local FACE, STATE = 52, 28
local LEFT, RIGHT = 14, 116 -- RIGHT is the room for the hit count

local function face(parent: Frame, unitId: string, x: number, number: number, title: string, text: string)
	local button = Instance.new("TextButton")
	button.Name = "Face"
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.Position = UDim2.fromOffset(x, 44)
	button.Size = UDim2.fromOffset(FACE, FACE)
	button.Text = ""
	button.Parent = parent
	Kit.panel(button, {
		Name = "Back",
		tone = "raised",
		edge = Theme.elementTone(Units.byId[unitId].element).light,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
	})
	Kit.portrait(button, unitId, {
		Position = UDim2.fromOffset(4, 3),
		Size = UDim2.fromOffset(FACE - 8, FACE - 8),
	}, Kit.skin(Store.profile.roster[unitId].skin))
	Kit.heading(button, tostring(number), {
		Name = "Slot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.fromOffset(20, 20),
		TextColor3 = Theme.GOLD,
		TextSize = Theme.SMALL,
		outline = 1,
		ZIndex = 3,
	})
	button.Activated:Connect(function()
		Kit.tip(button, title, text)
	end)
	return button
end

-- Draws the chain of `slots` (may have "" gaps). Tapping the state it ends on
-- calls `onWanted(state)`: who could go on from there?
function ChainStrip.draw(parent: Frame, slots: { string }, onWanted: (state: string) -> ()): number
	parent:ClearAllChildren()
	local card = Kit.panel(parent, { Name = "Chain", Size = UDim2.fromScale(1, 1) })
	local filled: { { unitId: string, slot: number } } = {} -- the team as the battle sees it: gaps closed up
	for i, unitId in slots do
		if unitId ~= "" then
			table.insert(filled, { unitId = unitId, slot = i })
		end
	end
	local play = TeamChain.best(Snapshot.teamFromProfile(Store.profile, slots))
	if not play or #play.links == 0 then
		Kit.heading(card, "NO CHAIN YET", {
			Name = "Title",
			Position = UDim2.fromOffset(16, 14),
			Size = UDim2.new(1, -32, 0, 24),
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Kit.body(
			card,
			if #filled < 2
				then "Add more units. They jump in after each other's hits!"
				else "Nobody follows up yet. Swap the order, or tap Build a Chain.",
			{
				Name = "Hint",
				Position = UDim2.fromOffset(16, 46),
				Size = UDim2.new(1, -88, 0, 50),
				TextYAlignment = Enum.TextYAlignment.Top,
			}
		)
		Kit.button(card, {
			Name = "HowChases",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(44, 44),
			icon = "INFO",
			kind = "secondary",
			onPress = function()
				Guide.window("CHASES")
			end,
		})
		return 0
	end

	local first = filled[play.slot]
	Kit.heading(card, `{string.upper(Units.byId[first.unitId].name)} STARTS`, {
		Name = "Title",
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.new(1, -RIGHT - 24, 0, 22),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local parts: { GuiObject } = {}
	local leaves = play.leaves
	local steps = #play.links + (if leaves then 0.5 else 0)
	local pitch = math.min(FACE + STATE + 8, (ChainStrip.SIZE.X - LEFT - RIGHT - FACE) / steps)
	table.insert(
		parts,
		face(
			card,
			first.unitId,
			LEFT,
			first.slot,
			Moves[play.moveId].name,
			`{Units.byId[first.unitId].name} opens with this move.`
		)
	)
	local function state(name: string, x: number, onPress: (() -> ())?)
		-- Icon in the gap between two faces, or on their edge when it is narrow.
		local spot = Kit.group(card, {
			Name = "State_" .. name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, 70),
			Size = UDim2.fromOffset(STATE, STATE),
			ZIndex = 4,
		})
		Kit.icon(spot, name, { Size = UDim2.fromScale(1, 1) })
		table.insert(parts, spot)
		if onPress then
			local button = Kit.button(card, {
				Name = "Next",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(x, 70),
				Size = UDim2.fromOffset(44, 44),
				kind = "quiet",
				ZIndex = 2,
				onPress = onPress,
			})
			table.insert(parts, button.root)
		end
	end
	for i, link in play.links do
		local who = filled[link.slot]
		local x = LEFT + i * pitch
		state(link.trigger, x - (pitch - FACE) / 2)
		table.insert(
			parts,
			face(
				card,
				who.unitId,
				x,
				who.slot,
				Moves[link.moveId].name,
				`{Units.byId[who.unitId].name} jumps in on {BattleTheme.STATE_LABEL[link.trigger]}.`
			)
		)
	end
	if leaves then
		local ends: string = leaves
		Kit.heading(card, "NEXT?", {
			Name = "NextWord",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(LEFT + #play.links * pitch + FACE + 28, 93),
			Size = UDim2.fromOffset(60, 16),
			TextSize = 16,
			TextColor3 = Theme.MUTED,
		})
		state(ends, LEFT + #play.links * pitch + FACE + 28, function()
			onWanted(ends)
		end)
	end
	for i, part in parts do
		Kit.Motion.slide(part, 0, 14, 0.1 + i * 0.04)
	end
	local hits = Kit.heading(card, tostring(play.hits), {
		Name = "Hits",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -RIGHT / 2, 0, 48),
		Size = UDim2.fromOffset(RIGHT - 8, 56),
		TextSize = Theme.TITLE,
		TextColor3 = Theme.GOLD,
		outline = 2,
	})
	Kit.heading(card, "HITS", {
		Name = "HitsWord",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(1, -RIGHT / 2, 0, 76),
		Size = UDim2.fromOffset(RIGHT - 8, 22),
		TextSize = Theme.LABEL,
	})
	Kit.Motion.pop(hits, 1.5, 0.25)
	return play.hits
end

return ChainStrip
