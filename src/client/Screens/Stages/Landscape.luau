--!strict
-- The place behind a chapter's map: one painter per world in Worlds/, painted
-- the first time it is shown. A new chapter is a new line here.

local Paint = require("../../UI/Paint")

local PAINTERS: { (canvas: Paint.Canvas) -> () } = {
	require("./Worlds/Harbor"),
	require("./Worlds/Village"),
	require("./Worlds/PalebellCourt"),
	require("./Worlds/MidnightRailway"),
	require("./Worlds/CurseboundAcademy"),
	require("./Worlds/LastRampart"),
	require("./Worlds/CapelineCity"),
	require("./Worlds/CloudpeakTournament"),
	require("./Worlds/EclipseKeep"),
	require("./Worlds/BlankPage"),
}

local Landscape = {}

Landscape.SIZE = Vector2.new(588, 336) -- canvas pixels

local W, H = 294, 168 -- art pixels
local rgb, pack = Color3.fromRGB, Paint.pack

local HARD = rgb(255, 150, 170) -- the same place in an angry light

local function frame(canvas: Paint.Canvas)
	local ink, rim = pack(rgb(18, 14, 34)), pack(rgb(255, 214, 70))
	for layer, color in { ink, rim, ink } do
		local i = layer - 1
		Paint.rect(canvas, i, i, W - i * 2, 1, color)
		Paint.rect(canvas, i, H - 1 - i, W - i * 2, 1, color)
		Paint.rect(canvas, i, i, 1, H - i * 2, color)
		Paint.rect(canvas, W - 1 - i, i, 1, H - i * 2, color)
	end
end

function Landscape.draw(parent: Instance, position: UDim2, chapter: number, hard: boolean)
	local label = Instance.new("ImageLabel")
	label.Name = "Landscape"
	label.BorderSizePixel = 0
	label.ImageColor3 = if hard then HARD else Color3.new(1, 1, 1)
	label.Position = position
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Size = UDim2.fromOffset(Landscape.SIZE.X, Landscape.SIZE.Y)
	label.ZIndex = 0
	Paint.apply(
		label,
		Paint.picture(`map:{chapter}`, W, H, function(canvas)
			PAINTERS[chapter](canvas)
			frame(canvas)
		end),
		rgb(66, 50, 124)
	)
	label.Parent = parent
end

return Landscape
