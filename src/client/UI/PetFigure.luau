--!strict
-- A pet: standing in a menu, waiting behind a team in battle, or hopping after
-- a player on the plaza. Art: tools/ui/draw_pets.py.

local Icons = require("../Battle/Icons")
local Motion = require("./Motion")
local PetData = require("./PetData")
local Props = require("./Props")
local Sprites = require("../Battle/Sprites")
local Theme = require("./Theme")

type Place = { row: number, faceX: number, faceY: number }

local PetFigure = {}
PetFigure.__index = PetFigure

export type PetFigure = typeof(setmetatable(
	{} :: {
		root: Frame, -- its position is where the feet are
		image: ImageLabel,
		row: number,
		scale: number,
		look: number,
		time: number,
		cell: number,
		hopAt: number?,
		behind: number?, -- how far to the side of its player it is now
		stop: (() -> ())?, -- ends its own animation
	},
	PetFigure
))

local FACE = 16
local FRAME_TIME = 0.18
local BLINK_EVERY, BLINK_TIME = 3.4, 0.14
local HOP_HEIGHT = 28
local WALK_HOP, WALK_HEIGHT = 0.4, 14
local BEHIND = 58 -- how far behind its player it stays

local FRAMES = PetData.frames
local COLUMNS = PetData.width // PetData.cell
local PLACES = PetData.pets :: { [string]: Place }

local sheet: any = nil

local function picture(parent: Instance, props: { [string]: any }): ImageLabel
	if sheet == nil then
		sheet = Sprites.image(PetData)
	end
	local label = Icons.image(parent, props)
	label.ImageContent = sheet
	return label
end

-- A pet's face as an icon. The art is 16x16: use sizes of 32 and 48.
function PetFigure.face(parent: Instance, petId: string, props: Props.Props): ImageLabel
	local label = picture(parent, { Name = "PetFace", Size = UDim2.fromOffset(32, 32) })
	Props.apply(label, props, {})
	local at = PLACES[petId]
	label.ImageRectOffset = Vector2.new(at.faceX, at.row * PetData.cell + at.faceY)
	label.ImageRectSize = Vector2.new(FACE, FACE)
	return label
end

local function shadow(root: Frame, scale: number)
	for i, part in { { 44, 4 }, { 32, 8 } } do
		local bar = Instance.new("Frame")
		bar.Name = "Shadow" .. i
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.BackgroundColor3 = Theme.INK
		bar.BackgroundTransparency = 0.6
		bar.BorderSizePixel = 0
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromOffset(part[1] * scale, part[2] * scale)
		bar.ZIndex = 0
		bar.Parent = root
	end
end

-- Options: petId, scale (1 = as big as in battle, 64 px; use halves so pixels
-- stay even), look (1 right, -1 left), still (one frame, until you call `draw`),
-- shadow (default true), locked (not found yet: only its outline).
function PetFigure.new(parent: Instance, props: Props.Props): PetFigure
	local scale = props.scale or 1
	local root = Instance.new("Frame")
	root.Name = "Pet"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(2, 2)
	Props.apply(root, props, { "petId", "scale", "look", "still", "shadow", "locked" })
	if props.shadow ~= false then
		shadow(root, scale)
	end
	local size = PetData.cell * 2 * scale
	local image = picture(root, {
		Name = "Sprite",
		AnchorPoint = Vector2.new(0.5, PetData.feetY / PetData.cell),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = 2,
	})
	if props.locked then
		image.ImageColor3 = Color3.fromRGB(44, 36, 74)
	end
	local self: PetFigure = setmetatable({
		root = root,
		image = image,
		row = PLACES[props.petId].row,
		scale = scale,
		look = props.look or 1,
		time = 0,
		cell = -1,
		hopAt = nil :: number?,
		behind = nil :: number?,
		stop = nil :: (() -> ())?,
	}, PetFigure)
	root.Parent = parent
	self:pose(0)
	if not props.still and not props.locked then
		-- Not everyone breathes in step.
		local offset = self.row * 0.37
		self.stop = Motion.loop(root, function(t)
			self:pose(t + offset)
		end, true)
	end
	return self
end

-- One moment of standing, blinking, hopping for joy or walking.
function PetFigure.pose(self: PetFigure, time: number, walking: boolean?)
	self.time = time
	local frame = FRAMES.idle + math.floor(time / FRAME_TIME) % 4
	local height = 0
	local hop = if self.hopAt then time - self.hopAt else nil
	if hop and hop >= 0 and hop < 1.1 then
		if hop < 0.1 or (hop > 0.46 and hop < 0.54) then
			frame = FRAMES.crouch
		elseif hop <= 0.46 then
			frame = FRAMES.air
			height = math.sin((hop - 0.1) / 0.36 * math.pi) * HOP_HEIGHT
		else
			frame = FRAMES.happy
		end
	elseif walking then
		local step = time % WALK_HOP / WALK_HOP
		height = math.sin(step * math.pi) * WALK_HEIGHT
		frame = if step < 0.12 or step > 0.88 then FRAMES.crouch else FRAMES.air
	elseif time % BLINK_EVERY < BLINK_TIME then
		frame = FRAMES.blink
	end
	if Motion.reduced then
		height = 0
	end
	-- Whole art pixels, so it never looks blurred.
	local pixel = 2 * self.scale
	self.image.Position = UDim2.new(0.5, 0, 0.5, -math.round(height * self.scale / pixel) * pixel)
	local cell = self.row * COLUMNS + frame
	if cell ~= self.cell then
		self.cell = cell
		Sprites.show(self.image, cell, PetData.cell, COLUMNS, self.look)
	end
end

-- For the plaza: call it every frame with a running time, whether its player
-- walks and which way they face. The pet's parent has to move with the player;
-- the pet keeps itself behind them, and hops along or sits. This replaces its
-- own animation.
function PetFigure.draw(self: PetFigure, seconds: number, walking: boolean, look: number)
	if self.stop then
		self.stop()
		self.stop = nil
	end
	if self.look ~= look then
		self.look, self.cell = look, -1
	end
	local target = -look * BEHIND
	local passed = math.clamp(seconds - self.time, 0, 0.25)
	local at = self.behind or target
	at += (target - at) * (1 - math.exp(-6 * passed))
	self.behind = at
	local crossing = math.abs(target - at) > 6
	self.root.Position = UDim2.new(0.5, math.round(at / 2) * 2, 0.5, 0)
	self:pose(seconds, walking or crossing)
end

-- A hop for joy, then a happy face for a moment.
function PetFigure.hop(self: PetFigure)
	self.hopAt = self.time
end

return PetFigure
