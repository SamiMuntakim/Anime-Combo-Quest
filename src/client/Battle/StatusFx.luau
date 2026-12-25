--!strict
-- What a status looks like on the body itself: flames on a burning unit, stars
-- round a stunned one, a bubble round a shielded one. Lives inside the unit's
-- root frame, so it moves, hides and falls with the unit.

local Icons = require("./Icons")
local Theme = require("./Theme")

type Piece = { gui: GuiObject, seed: number }
-- Places piece `i` of `n` at time `t`. `height` is the unit's standing height, `lying` is true on the ground.
type Look = {
	count: number,
	make: (parent: Frame) -> GuiObject,
	place: (gui: any, i: number, n: number, t: number, height: number, lying: boolean) -> (),
}

local CENTERED = { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4 }

local function mini(name: string): (parent: Frame) -> GuiObject
	return function(parent)
		return Icons.mini(parent, name, CENTERED)
	end
end

-- How much wider than usual a unit of this height is; 1 for all but giants.
local function giant(height: number): number
	return math.max(1, height / 130)
end

local wide = 1 -- of the unit being drawn

-- `x` from the middle of the body, `y` up from the feet. This runs for every piece in
-- every frame, so it sets each position once and makes nothing else.
local function at(gui: GuiObject, x: number, y: number)
	gui.Position = UDim2.new(0.5, x * wide, 1, -y)
end

-- Pieces that drift up (or down) beside the body and fade.
local function drift(name: string, count: number, direction: number, period: number): Look
	return {
		count = count,
		make = mini(name),
		place = function(gui, i, n, t, height, lying)
			local phase = (t / period + i / n) % 1
			local side = if i % 2 == 0 then -1 else 1
			local along = if direction > 0 then phase else 1 - phase
			local reach = if lying then 40 else height * 0.75
			at(gui, side * (30 + i * 3), 14 + along * reach)
			gui.ImageTransparency = math.clamp((phase - 0.55) / 0.45, 0, 1)
		end,
	}
end

local FLAME_X = { -26, -9, 10, 27, -18, 19 }

local ICE = Color3.fromRGB(150, 215, 255)

local LOOKS: { [string]: Look } = {
	BURN = {
		count = 6,
		make = mini("BURN"),
		place = function(gui, i, _, t, height, lying)
			local flicker = math.sin(t * 13 + i * 2.1)
			-- Four at the feet, two licking up the body.
			local y = if i <= 4 then 10 elseif lying then 22 else height * 0.42 + math.sin(t * 5 + i) * 8
			at(gui, FLAME_X[i], y + flicker * 2)
			gui.ImageTransparency = 0.08 + 0.12 * math.abs(flicker)
		end,
	},
	POISON = drift("POISON", 4, 1, 1.3),
	REGEN = drift("REGEN", 3, 1, 1.5),
	ATTACK_UP = drift("ATTACK_UP", 2, 1, 1.6),
	DEFENSE_UP = drift("DEFENSE_UP", 2, 1, 1.6),
	ATTACK_DOWN = drift("ATTACK_DOWN", 2, -1, 1.6),
	DEFENSE_DOWN = drift("DEFENSE_DOWN", 2, -1, 1.6),
	STUN = {
		count = 3,
		make = mini("STUN"),
		place = function(gui, i, n, t, height, lying)
			local angle = t * 4 + i / n * math.pi * 2
			at(gui, math.cos(angle) * 26, (if lying then 34 else height - 4) + math.sin(angle) * 7)
			gui.ZIndex = if math.sin(angle) < 0 then 4 else 0 -- behind the head on the far side
		end,
	},
	CHARM = {
		count = 3,
		make = mini("CHARM"),
		place = function(gui, i, n, t, height, lying)
			local angle = t * 2.5 + i / n * math.pi * 2
			at(gui, math.cos(angle) * 30, (if lying then 34 else height - 8) + math.sin(angle) * 9)
			gui.ZIndex = if math.sin(angle) < 0 then 4 else 0
		end,
	},
	-- A block of ice with cut corners and lit edges, and a glint that runs down it.
	FREEZE = {
		count = 1,
		make = function(parent)
			local block = Theme.frame(parent, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				ZIndex = 4,
			})
			local function part(name: string, position: UDim2, size: UDim2, color: Color3, clear: number)
				Theme.frame(block, {
					Name = name,
					Position = position,
					Size = size,
					BackgroundColor3 = color,
					BackgroundTransparency = clear,
				})
			end
			local white = Color3.new(1, 1, 1)
			part("Ice", UDim2.fromOffset(6, 0), UDim2.new(1, -12, 1, 0), ICE, 0.6)
			part("Left", UDim2.fromOffset(0, 6), UDim2.new(0, 6, 1, -12), white, 0.35)
			part("Right", UDim2.new(1, -6, 0, 6), UDim2.new(0, 6, 1, -12), ICE, 0.35)
			part("Top", UDim2.fromOffset(6, 0), UDim2.new(1, -12, 0, 4), white, 0.35)
			part("Bottom", UDim2.new(0, 6, 1, -4), UDim2.new(1, -12, 0, 4), ICE, 0.35)
			part("Streak", UDim2.new(1, -20, 0, 12), UDim2.new(0, 4, 0.3, 0), white, 0.45)
			part("Glint", UDim2.fromOffset(12, 12), UDim2.fromOffset(12, 6), white, 0.3)
			return block
		end,
		place = function(gui, _, _, t, height, lying)
			local tall = if lying then 48 else height + 8
			gui.Size = UDim2.fromOffset(80 * wide, tall)
			gui.Glint.Position = UDim2.fromOffset(12, 10 + t * 0.6 % 1 * (tall - 26))
			at(gui, 0, tall / 2 - 4)
		end,
	},
	SLEEP = {
		count = 2,
		make = mini("SLEEP"),
		place = function(gui, i, n, t, height, lying)
			local phase = (t / 2 + i / n) % 1
			at(gui, 16 + phase * 18, (if lying then 34 else height - 12) + phase * 26)
			gui.ImageTransparency = math.clamp((phase - 0.6) / 0.4, 0, 1)
		end,
	},
	MARK = {
		count = 1,
		make = function(parent)
			return Icons.glyph(parent, "MARK", { AnchorPoint = Vector2.new(0.5, 0.5), Size = Icons.GLYPH, ZIndex = 4 })
		end,
		place = function(gui, _, _, t, height, lying)
			at(gui, 0, if lying then 20 else height * 0.55)
			gui.ImageTransparency = 0.3 + 0.2 * math.sin(t * 5)
		end,
	},
	LIFELINE = {
		count = 1,
		make = mini("LIFELINE"),
		place = function(gui, _, _, t, height, lying)
			at(gui, -32, (if lying then 40 else height - 8) + math.sin(t * 3) * 2)
		end,
	},
	SILENCE = {
		count = 1,
		make = mini("SILENCE"),
		place = function(gui, _, _, t, height, lying)
			at(gui, 32, (if lying then 40 else height - 8) + math.sin(t * 3) * 2)
		end,
	},
	SHIELD = {
		count = 1,
		make = function(parent)
			local bubble = Theme.frame(parent, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Theme.SHIELD,
				ZIndex = 3,
			})
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = bubble
			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.fromRGB(200, 232, 255)
			stroke.Thickness = 2
			stroke.Transparency = 0.25
			stroke.Parent = bubble
			return bubble
		end,
		place = function(gui, _, _, t, height, lying)
			local pulse = math.sin(t * 2.5)
			local tall = if lying then 50 * wide else height + 14
			gui.Size = UDim2.fromOffset(82 * wide + pulse * 2, tall + pulse * 2)
			gui.BackgroundTransparency = 0.84 - pulse * 0.04
			at(gui, 0, tall / 2 - 6)
		end,
	},
}

local TINT: { [string]: Color3 } = {
	BURN = Color3.fromRGB(255, 150, 110),
	POISON = Color3.fromRGB(205, 150, 255),
	STUN = Color3.fromRGB(190, 190, 205),
	CHARM = Color3.fromRGB(255, 170, 205),
	FREEZE = Color3.fromRGB(140, 205, 255),
	SLEEP = Color3.fromRGB(165, 160, 215),
}

local StatusFx = {}
StatusFx.__index = StatusFx

export type StatusFx = typeof(setmetatable(
	{} :: {
		parent: Frame,
		pieces: { [string]: { Piece } },
	},
	StatusFx
))

function StatusFx.new(parent: Frame): StatusFx
	return setmetatable({ parent = parent, pieces = {} }, StatusFx)
end

function StatusFx.set(self: StatusFx, status: string, on: boolean)
	local look = LOOKS[status]
	local current = self.pieces[status]
	if not look or on == (current ~= nil) then
		return
	end
	if not on then
		for _, piece in current do
			piece.gui:Destroy()
		end
		self.pieces[status] = nil
		return
	end
	local pieces = {}
	for i = 1, look.count do
		pieces[i] = { gui = look.make(self.parent), seed = i }
	end
	self.pieces[status] = pieces
end

function StatusFx.clear(self: StatusFx)
	for status in table.clone(self.pieces) do
		self:set(status, false)
	end
end

-- Called every frame.
function StatusFx.update(self: StatusFx, t: number, height: number, lying: boolean)
	wide = giant(height)
	for status, pieces in self.pieces do
		local place, count = LOOKS[status].place, #pieces
		for i, piece in pieces do
			place(piece.gui, i, count, t, height, lying)
		end
	end
end

local WHITE = Color3.new(1, 1, 1)
local WORST = { "STUN", "FREEZE", "SLEEP", "CHARM", "BURN", "POISON" }

-- Body colour for the worst status, pulsing; white if there is none.
function StatusFx.tint(self: StatusFx, t: number): Color3
	if next(self.pieces) then
		for _, status in WORST do
			if self.pieces[status] then
				return WHITE:Lerp(TINT[status], 0.65 + 0.35 * math.sin(t * 6))
			end
		end
	end
	return WHITE
end

return StatusFx
