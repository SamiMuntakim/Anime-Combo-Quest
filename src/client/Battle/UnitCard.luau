--!strict
-- Everything about one fighter in the middle of a battle: HP, moves with what they do and
-- when they can be used, chase and passive. Holding a fighter opens it (Controls); a tap
-- anywhere closes it.

local Actor = require("./Actor")
local Icons = require("./Icons")
local KeywordSpots = require("./KeywordSpots")
local Lettering = require("./Lettering")
local Manifests = require("./Manifests")
local MoveText = require("./MoveText")
local Stage = require("./Stage")
local Theme = require("./Theme")

local WIDTHS = { 460, 560, 700 } -- the next one when the text gets too long
local PAD, HEAD = 12, 60
local ICON = 40
local EDGE = 6 -- to the edge of the screen
local Z = 43 -- over the HUD, under the card that explains a keyword

local ORDER = { "ATTACK", "SKILL", "ULT", "CHASE", "PASSIVE" }

local UnitCard = {}
UnitCard.__index = UnitCard

export type UnitCard = typeof(setmetatable(
	{} :: {
		stage: Stage.Stage,
		catcher: Frame,
		card: Frame,
		id: string?, -- who it is about
		finger: InputObject?, -- what held the fighter
		spots: { Frame }, -- over the keywords in its texts
	},
	UnitCard
))

-- `keep` says whether a tap there is about something on the card, so it stays open.
function UnitCard.new(stage: Stage.Stage, keep: (point: Vector2) -> boolean): UnitCard
	local catcher = Theme.cover(stage.hud, {
		Name = "UnitCardCatcher",
		Active = true, -- taps don't reach the battle behind
		BackgroundColor3 = Theme.OUTLINE,
		BackgroundTransparency = 0.5,
		Visible = false,
		ZIndex = Z,
	})
	local self = setmetatable({
		stage = stage,
		catcher = catcher,
		card = Theme.frame(
			stage.hud,
			{ Name = "UnitCard", Visible = false, ZIndex = Z + 1, BackgroundTransparency = 1 }
		),
		id = nil :: string?,
		finger = nil :: InputObject?,
		spots = {},
	}, UnitCard)
	catcher.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement then
			return
		elseif kind == Enum.UserInputType.Touch and input == self.finger then
			return -- still the one that opened it, moving a little
		elseif not keep(Vector2.new(input.Position.X, input.Position.Y)) then
			self:close()
		end
	end)
	return self
end

function UnitCard.close(self: UnitCard)
	self.id = nil
	self.card.Visible, self.catcher.Visible = false, false
	table.clear(self.spots)
	self.card:ClearAllChildren()
end

-- When a move can be used, as of now.
local function when(unit: any, slot: string): (string, Color3)
	if slot == "CHASE" then
		return "BY ITSELF", Theme.GLANCE
	elseif slot == "PASSIVE" then
		return "ALWAYS ON", Theme.GLANCE
	end
	local rest = unit.cooldowns[slot] or 0
	if rest > 99 then
		return "NEVER USED", Theme.GLANCE
	elseif rest > 0 then
		return `IN {rest} TURN{if rest == 1 then "" else "S"}`, Theme.GLANCE
	elseif slot ~= "ATTACK" and unit.statuses.SILENCE then
		return "SILENCED", Theme.STATUS.SILENCE.color
	end
	return "CAN USE NOW", Theme.HEAL
end

type Part = { slot: string, name: string, text: string }

local function parts(unit: any): { Part }
	local out: { Part } = {}
	for _, slot in ORDER do
		local move = if slot == "PASSIVE" then unit.passive else unit.kit[slot]
		if move then
			local text = if slot == "PASSIVE" then move.text or "" else MoveText.describe(move)
			if slot == "CHASE" then
				text = `After {MoveText.waitsFor(move)}: {text}`
			end
			table.insert(out, { slot = slot, name = move.name or "", text = string.gsub(text, " +", " ") :: string })
		end
	end
	return out
end

local function heightOf(part: Part, width: number): number
	local lines = if part.text == "" then 0 else #Lettering.wrap(part.text, 15, width - PAD * 2 - ICON - 10)
	return math.max(ICON, 18 + lines * KeywordSpots.LINE) + 8
end

-- `unit` is from the battle's state; `actor` shows it, and knows the HP on screen.
function UnitCard.open(self: UnitCard, unit: any, actor: Actor.Actor)
	self:close()
	local safe = self.stage.safe
	local list = parts(unit)
	local width, height = 0, 0
	for _, wide in WIDTHS do
		width, height = wide, HEAD + PAD
		for _, part in list do
			height += heightOf(part, wide)
		end
		if height <= safe.Height - EDGE * 2 then
			break
		end
	end
	height = math.ceil(height / 2) * 2

	local color = if unit.side == "A" then Theme.HP else Theme.HP_ENEMY
	local card = self.card
	card.Size = UDim2.fromOffset(width, height)
	-- On the other side of the screen, so the fighter stays in view.
	local x = if unit.side == "A" then safe.Max.X - EDGE - width else safe.Min.X + EDGE
	card.Position = UDim2.fromOffset(
		math.floor(x / 2) * 2,
		math.floor(math.max(safe.Min.Y + EDGE, (safe.Min.Y + safe.Max.Y - height) / 2) / 2) * 2
	)
	local root = Theme.plaque(card, { Name = "Face", Size = UDim2.fromScale(1, 1) }, Theme.panelSkin(color)).root

	local backdrop = Icons.backdrop(unit.defId, unit.element)
	local box = Theme.tile(root, {
		Position = UDim2.fromOffset(PAD, 10),
		Size = UDim2.fromOffset(44, 44),
	}, color, backdrop)
	Icons.setPortrait(
		Icons.image(box, { Size = UDim2.fromScale(1, 1) }),
		Manifests.formOf(unit.defId, unit.formId),
		unit.element,
		1
	)
	Icons.glyph(root, unit.element, { Position = UDim2.fromOffset(PAD + 54, 13), Size = UDim2.fromOffset(16, 16) })
	Theme.label(root, {
		Name = "UnitName",
		Position = UDim2.fromOffset(PAD + 78, 14),
		Size = UDim2.fromOffset(width - PAD * 2 - 78, 14),
		Text = unit.name,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local shield = if actor.shield > 0 then ` +{actor.shield} Shield` else ""
	Theme.label(root, {
		Name = "Hp",
		Position = UDim2.fromOffset(PAD + 54, 36),
		Size = UDim2.fromOffset(width - PAD * 2 - 54, 14),
		Text = `HP {actor.hp}/{actor.maxHp}{shield}`,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local y = HEAD
	for _, part in list do
		local row = Theme.frame(root, {
			Name = part.slot,
			Position = UDim2.fromOffset(PAD, y),
			Size = UDim2.fromOffset(width - PAD * 2, heightOf(part, width) - 8),
			BackgroundTransparency = 1,
		})
		local inside = Theme.tile(row, { Size = UDim2.fromOffset(ICON, ICON) }, Theme.EDGE, backdrop)
		Icons.setMove(Icons.image(inside, { Size = UDim2.fromScale(1, 1) }), unit.defId, part.slot)
		local room = width - PAD * 2 - ICON - 10
		local note, tone = when(unit, part.slot)
		local kind = Lettering.measure(part.slot, 15) + 10
		Theme.label(row, {
			Name = "Kind",
			Position = UDim2.fromOffset(ICON + 10, 0),
			Size = UDim2.fromOffset(kind, 14),
			Text = part.slot,
			TextColor3 = Theme.MOVE[part.slot],
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Theme.label(row, {
			Name = "MoveName",
			Position = UDim2.fromOffset(ICON + 10 + kind, 0),
			Size = UDim2.fromOffset(room - kind - Lettering.measure(note, 15) - 8, 14),
			Text = part.name,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Theme.label(row, {
			Name = "When",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(Lettering.measure(note, 15) + 2, 14),
			Text = note,
			TextColor3 = tone,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		if part.text ~= "" then
			local does = Theme.label(row, {
				Name = "Does",
				Position = UDim2.fromOffset(ICON + 10, 18),
				Size = UDim2.new(0, room, 1, -18),
				RichText = true,
				Text = "",
				TextColor3 = Theme.TEXT,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
			})
			local spots =
				Theme.frame(does, { Name = "Spots", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
			KeywordSpots.write(does, spots, part.text, room, function()
				return 0
			end)
			table.insert(self.spots, spots)
		end
		y += heightOf(part, width)
	end
	self.id = unit.id
	card.Visible, self.catcher.Visible = true, true
end

return UnitCard
