--!strict
-- Three boons, take one. Or none, for a bit of HP.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Pieces = require("./Pieces")

local Data = require(ReplicatedStorage.Shared.Data.Margins)
local State = require(ReplicatedStorage.Shared.Meta.State.Margins)

local Theme = Kit.Theme

local CARD = Vector2.new(296, 296)

local Offer = {}

-- One the run has that goes with it.
local function friend(run: State.Run, id: string): string?
	local theme = Data.boons.byId[id].theme
	for _, boon in run.boons do
		local def = Data.boons.byId[boon.id]
		if def and not def.bad and def.theme == theme then
			return def.name
		end
	end
	return nil
end

local function card(root: Frame, run: State.Run, id: string, at: number, x: number)
	local def, tone = Data.boons.byId[id], Pieces.tone(id)
	local face = Kit.panel(root, {
		Name = "Offer" .. at,
		tone = "raised",
		edge = Theme.tone(tone).light,
		Position = UDim2.fromOffset(x, 56),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
	})
	local top = Kit.slant(face, {
		tone = tone,
		width = CARD.X - 20,
		height = 72,
		halftone = true,
		lip = 2,
	}, { Name = "Top", Position = UDim2.fromOffset(10, 12) })
	Kit.icon(top, Pieces.icon(id), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -2),
		Size = UDim2.fromOffset(48, 48),
	})
	Kit.heading(face, string.upper(def.name), {
		Name = "BoonName",
		Position = UDim2.fromOffset(10, 90),
		Size = UDim2.new(1, -20, 0, 30),
		fit = true,
	})
	Kit.heading(face, Pieces.rarity(id), {
		Name = "Rarity",
		Position = UDim2.fromOffset(10, 118),
		Size = UDim2.new(1, -20, 0, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.tone(tone).light,
	})
	Kit.explained(face, def.texts[1], {
		Name = "What",
		Position = UDim2.fromOffset(16, 138),
		Size = UDim2.new(1, -32, 0, 72),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local with = friend(run, id)
	if with then
		Kit.body(face, `Goes well with {with}.`, {
			Name = "With",
			Position = UDim2.fromOffset(12, 212),
			Size = UDim2.new(1, -24, 0, 22),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.GOOD,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	local take = Kit.button(face, {
		Name = "Take" .. at,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(CARD.X - 40, 48),
		kind = "primary",
		text = "TAKE IT",
		onPress = function(button)
			Act.run(button, "Margins.pick", { at = at })
		end,
	})
	if at == 1 then
		Kit.focus(take.root)
	end
	if not Kit.Motion.reduced then
		Kit.Motion.slide(face, 0, 30 + at * 14, 0.2 + at * 0.06)
	end
end

function Offer.draw(root: Frame, run: State.Run)
	local offer = run.offer or {}
	Kit.heading(root, if run.won == 0 and run.row == 0 then "A BOON FOR THE ROAD" else "PICK A BOON", {
		Name = "Headline",
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 40),
		TextSize = Theme.HEADING,
		TextColor3 = Theme.GOLD,
		outline = 3,
	})
	local gap = 16
	local left = (960 - #offer * (CARD.X + gap) + gap) / 2
	for i, id in offer do
		if Data.boons.byId[id] then
			card(root, run, id, i, math.floor(left) + (i - 1) * (CARD.X + gap))
		end
	end
	local strip = Pieces.strip(root, run, 364)
	Kit.button(strip, {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(280, 56),
		kind = "quiet",
		icon = "HEART",
		text = `NONE, HEAL {Data.SKIP_HEAL * 100}%`,
		textSize = Theme.LABEL,
		onPress = function(button)
			Act.run(button, "Margins.pick", { at = 0 })
		end,
	})
end

return Offer
