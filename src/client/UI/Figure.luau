--!strict
-- A unit standing in a menu: its idle animation, its own attacks on request,
-- an optional skin, and the glow of an aura. Without its art (or image memory
-- for it) a unit is its element.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleSprites = require("../Battle/Sprites")
local CosmeticArt = require("./CosmeticArt")
local CosmeticFx = require("./CosmeticFx")
local Icon = require("./Icon")
local Icons = require("../Battle/Icons")
local Idle = require("../Battle/Idle")
local Motion = require("./Motion")
local MoveClip = require("../Battle/MoveClip")
local Props = require("./Props")
local Theme = require("./Theme")
local Tiles = require("./Tiles")

local Fighters = require(ReplicatedStorage.Shared.Data.Fighters)

local Figure = {}
Figure.__index = Figure

export type Figure = typeof(setmetatable(
	{} :: {
		root: Frame, -- its position is where the feet are
		image: ImageLabel?,
		sheet: BattleSprites.Sheet?,
		unitId: string,
		skin: BattleSprites.Skin?,
		look: number,
		stance: string, -- the pose it holds between moves: "IDLE" or "DASH"
		idle: Idle.Rhythm?,
		clip: MoveClip.Clip?,
		clipAt: number,
		time: number,
		cell: number,
		onDone: (() -> ())?,
		letGo: (() -> ())?, -- of the sheet
	},
	Figure
))

local function shadow(root: Frame, width: number)
	-- Three stacked bars make a pixel ellipse.
	for i, part in { { 1, 4 }, { 0.8, 8 }, { 0.5, 12 } } do
		local bar = Instance.new("Frame")
		bar.Name = "Shadow" .. i
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.BackgroundColor3 = Theme.INK
		bar.BackgroundTransparency = 0.6
		bar.BorderSizePixel = 0
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromOffset(math.round(width * part[1] / 4) * 4, part[2])
		bar.ZIndex = 0
		bar.Parent = root
	end
end

-- A quiet light in two colours, breathing slowly.
local function glow(root: Frame, size: number, inner: Color3, outer: Color3)
	local label = CosmeticFx.glow(root, size, inner, outer)
	if label then
		Motion.loop(label, function(t)
			label.ImageTransparency = 0.2 + math.sin(t * 2.4) * 0.15
		end)
	end
end

-- Options: unitId, skin (cosmetic id), scale (1 = as big as in battle, about
-- 118 px tall; use halves so pixels stay even), look (1 right, -1 left), aura
-- (a cosmetic id, or a Color3 for a plain glow), trail (cosmetic id), still
-- (one frame, until you call `draw`), shadow (default true), glow (default true:
-- false leaves a skin's own light out), whole (load all its poses now, for callers
-- that use `sheet` themselves).
-- An edition or showpiece skin brings its own light, unless an aura is on.
function Figure.new(parent: Instance, props: Props.Props): Figure
	local def = Fighters.get(props.unitId)
	local scale = props.scale or 1
	local root = Instance.new("Frame")
	root.Name = "Figure"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Size = UDim2.fromOffset(2, 2)
	Props.apply(root, props, { "unitId", "skin", "scale", "look", "aura", "trail", "still", "shadow", "glow", "whole" })
	if props.shadow ~= false then
		shadow(root, 84 * scale)
	end
	if props.trail then
		CosmeticFx.trail(root, props.trail, scale, props.look or 1)
	end
	local skinGlow, skinEdge = CosmeticArt.colors(props.skin)
	if type(props.aura) == "string" then
		CosmeticFx.aura(root, props.aura, scale)
	elseif props.aura then
		glow(root, 220 * scale, props.aura, props.aura)
	elseif skinGlow and skinEdge and props.glow ~= false then
		glow(root, 200 * scale, skinGlow, skinEdge)
	end
	local skin = Tiles.skin(props.skin)
	local sheet = if props.whole then BattleSprites.get(props.unitId, skin) else BattleSprites.small(props.unitId, skin)
	local self: Figure = setmetatable({
		root = root,
		image = nil :: ImageLabel?,
		sheet = sheet,
		unitId = props.unitId,
		skin = skin,
		look = props.look or 1,
		stance = "IDLE",
		idle = nil :: Idle.Rhythm?,
		clip = nil :: MoveClip.Clip?,
		clipAt = 0,
		time = 0,
		cell = -1,
		onDone = nil :: (() -> ())?,
		letGo = if sheet then BattleSprites.holdSheet(sheet) else nil,
	}, Figure)
	root.Destroying:Once(function()
		if self.letGo then
			self.letGo()
		end
	end)
	root.Parent = parent

	if not sheet then
		Icon.new(root, def.element, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -56 * scale),
			Size = UDim2.fromOffset(64 * scale, 64 * scale),
			ZIndex = 3,
		})
		return self
	end
	local size = sheet.displaySize * scale
	local image = Icons.image(root, {
		Name = "Sprite",
		AnchorPoint = Vector2.new(0.5, sheet.feetY / sheet.cell),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = 2,
	})
	image.ImageContent = sheet.content
	self.image = image
	if props.still then
		self:draw(0) -- the first frame, before it has a rhythm of its own
	end
	self.idle = Idle.rhythm(props.unitId, sheet.poses.IDLE)
	if not props.still then
		Motion.loop(root, function(t)
			self:draw(t)
		end, true)
	end
	return self
end

function Figure.draw(self: Figure, time: number)
	local sheet, image = self.sheet, self.image
	if not sheet or not image then
		return
	end
	self.time = time
	local clip = self.clip
	local t = time - self.clipAt
	if clip and t >= MoveClip.duration(clip) then
		self.clip, clip = nil, nil
		local done = self.onDone
		self.onDone = nil
		if done then
			task.spawn(done)
		end
	end
	local shown = clip or sheet.poses[self.stance] or sheet.poses.IDLE
	local elapsed = if clip then t else time
	if shown == sheet.poses.IDLE and self.idle then
		elapsed = Idle.at(self.idle, time)
	end
	local cell = shown.start + MoveClip.frameAt(shown, elapsed) - 1
	if cell ~= self.cell then
		self.cell = cell
		BattleSprites.showBody(image, cell, sheet, self.look)
	end
end

-- Most figures only stand there, so they start with a small sheet. This swaps it for
-- the one with every pose.
local function needAll(self: Figure)
	local sheet, image = self.sheet, self.image
	local all = if sheet and image and sheet.small then BattleSprites.get(self.unitId, self.skin) else nil
	if all and image then
		self.sheet, self.clip, self.cell = all, nil, -1
		BattleSprites.changeSheet(image, all)
		if self.letGo then
			self.letGo()
		end
		self.letGo = BattleSprites.holdSheet(all)
		self:draw(self.time)
	end
end

-- How it stands from now on, and which way it looks.
function Figure.setStance(self: Figure, stance: string, look: number)
	if self.look ~= look then
		self.look, self.cell = look, -1
	end
	local sheet = self.sheet
	if stance ~= self.stance and sheet and not sheet.poses[stance] and stance ~= "DASH" then
		needAll(self)
	end
	self.stance = stance
end

-- Plays one of the unit's moves ("ATTACK", "SKILL", "ULT", "CHASE") once.
function Figure.play(self: Figure, slot: string, done: (() -> ())?)
	local sheet = self.sheet
	if sheet and not (sheet.moves[slot] or sheet.poses[slot]) then
		needAll(self)
		sheet = self.sheet
	end
	local clip = if sheet then sheet.moves[slot] or sheet.poses[slot] else nil
	if clip then
		self.clip, self.clipAt, self.onDone = clip, self.time, done
	elseif done then
		done()
	end
end

return Figure
