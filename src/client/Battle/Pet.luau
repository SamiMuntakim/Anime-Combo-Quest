--!strict
-- A team's pet in battle: it waits behind the team, hops when it does its thing,
-- and has a small plate at the top that says how it helps.

local Clock = require("./Clock")
local PetFigure = require("../UI/PetFigure")
local PetText = require("./PetText")
local PixelText = require("./PixelText")
local Stage = require("./Stage")
local Theme = require("./Theme")

-- What the BATTLE_START event says about a pet (a BattleSim PetSnapshot).
export type Info = { id: string, name: string, level: number, element: string }

local Pet = {}
Pet.__index = Pet

export type Pet = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		info: Info,
		figure: PetFigure.PetFigure,
		plate: Frame,
		pos: Vector2, -- its feet
	},
	Pet
))

local MARGIN = 6
local BESIDE = 206 -- from the middle of the screen: next to the turn order (Hud.PLATE)
local CORNER = 158 -- what the buttons at the top right take
local UNDER = 112 -- below the battlefield chip, when there is no room beside the turn order
local PLATE_HEIGHT = 48

local function makePlate(hud: Frame, side: string, info: Info): Frame
	local lines = PetText.team(info.id, info.level)
	local text = 0
	for _, line in lines do
		text = math.max(text, PixelText.measure(line, 15))
	end
	local plate = Theme.plaque(hud, {
		Name = "Pet" .. side,
		AnchorPoint = Vector2.new(if side == "A" then 1 else 0, 0),
		Size = UDim2.fromOffset(math.ceil(text / 2) * 2 + 56, PLATE_HEIGHT),
	}, Theme.panelSkin(Theme.ELEMENT_COLOR[info.element]))
	PetFigure.face(plate.root, info.id, { Position = UDim2.fromOffset(8, 7), ZIndex = 2 })
	local top = (PLATE_HEIGHT - 2 - #lines * 17) / 2 + 1
	for i, line in lines do
		Theme.label(plate.root, {
			Name = "Bonus" .. i,
			Position = UDim2.fromOffset(46, math.floor(top / 2) * 2 + (i - 1) * 18),
			Size = UDim2.new(1, -52, 0, 14),
			Text = line,
			TextColor3 = Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		})
	end
	return plate.root
end

function Pet.new(clock: Clock.Clock, stage: Stage.Stage, hud: Frame, side: string, info: Info): Pet
	local self = setmetatable({
		clock = clock,
		info = info,
		figure = PetFigure.new(stage.world, {
			petId = info.id,
			look = if side == "A" then 1 else -1,
			still = true,
		}),
		plate = makePlate(hud, side, info),
		pos = Vector2.zero,
	}, Pet)
	self:place(stage, side)
	return self
end

-- Behind everyone: as far back as slot 4, on the ground of the front row.
function Pet.place(self: Pet, stage: Stage.Stage, side: string)
	self.pos = Vector2.new(stage:home(side, 4).X, Theme.GROUND_Y + 8)
	self.figure.root.Position = UDim2.fromOffset(self.pos.X, self.pos.Y)
	self.figure.root.ZIndex = 10 + math.floor(self.pos.Y / 8) -- among the units, as Actor does
	local x, y = Theme.CANVAS.X / 2 + (if side == "A" then -BESIDE else BESIDE), MARGIN
	if side == "B" and x + self.plate.Size.X.Offset > stage.safe.Max.X - CORNER - MARGIN then
		x, y = Theme.CANVAS.X / 2 + 138, UNDER + MARGIN -- right of AUTO
	end
	self.plate.Position = UDim2.fromOffset(x, math.floor(stage.safe.Min.Y / 2) * 2 + y)
end

-- Where callouts over it go, as for a unit.
function Pet.labelTop(self: Pet): Vector2
	return self.pos - Vector2.new(0, 72)
end

function Pet.update(self: Pet)
	self.figure:pose(self.clock.now)
end

function Pet.hop(self: Pet)
	self.figure:hop()
end

function Pet.destroy(self: Pet)
	self.figure.root:Destroy()
	self.plate:Destroy()
end

return Pet
