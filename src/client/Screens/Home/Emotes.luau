--!strict
-- The little pictures people can say on the plaza, drawn in code.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Paint = require("../../UI/Paint")
local Pen = require("../../UI/Scenes/Plaza/Pen")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)

local Emotes = {}

local SIZE = 16 -- art pixels

local rgb, rect = Pen.rgb, Paint.rect
local INK = Pen.INK
local WHITE = rgb(255, 255, 255)

local function face(c: Paint.Canvas)
	Pen.disc(c, 7, 7, 6, rgb(255, 206, 58))
	Pen.disc(c, 6, 6, 4, rgb(255, 224, 96))
end

local HEART = [[
..rr...rr..
.rwwr.rrrr.
rwwrrrrrrrd
rwrrrrrrrrd
rrrrrrrrrrd
.rrrrrrrrd.
..rrrrrrd..
...rrrrd...
....rrd....
.....d.....]]

local FLAME = [[
.....r.....
....rr.....
...rro..r..
..rroor.rr.
.rrooorrrr.
.roooooror.
rrooyyooorr
rooyyyyoorr
rooywwyyorr
.royywyyor.
..rooyyor..]]

local GG = [[
.ggg...ggg.
gg....gg...
gg....gg...
gg.gg.gg.gg
gg..g.gg..g
gg..g.gg..g
.ggg...ggg.]]

local PAINT: { [string]: (Paint.Canvas) -> () } = {
	SMILE = function(c)
		face(c)
		rect(c, 4, 4, 2, 3, INK)
		rect(c, 9, 4, 2, 3, INK)
		rect(c, 4, 9, 7, 1, INK)
		rect(c, 5, 10, 5, 1, INK)
	end,
	LAUGH = function(c)
		face(c)
		for _, x in { 3, 9 } do
			rect(c, x, 5, 3, 1, INK)
			rect(c, x + 1, 4, 1, 1, INK)
		end
		rect(c, 3, 8, 9, 2, INK)
		rect(c, 4, 10, 7, 1, rgb(214, 48, 66))
		rect(c, 5, 11, 5, 1, INK)
		rect(c, 4, 8, 7, 1, WHITE)
		rect(c, 1, 6, 2, 3, rgb(110, 190, 255))
		rect(c, 12, 6, 2, 3, rgb(110, 190, 255))
	end,
	LOVE = function(c)
		Pen.stamp(c, 2, 3, HEART, { r = rgb(255, 82, 120), w = rgb(255, 200, 214), d = rgb(190, 32, 84) })
	end,
	WOW = function(c)
		face(c)
		rect(c, 3, 4, 3, 3, WHITE)
		rect(c, 9, 4, 3, 3, WHITE)
		rect(c, 4, 5, 1, 2, INK)
		rect(c, 10, 5, 1, 2, INK)
		Pen.disc(c, 7, 10, 1, INK)
		rect(c, 6, 9, 3, 3, INK)
	end,
	FIRE = function(c)
		Pen.stamp(c, 2, 2, FLAME, {
			r = rgb(236, 60, 48),
			o = rgb(255, 140, 40),
			y = rgb(255, 214, 64),
			w = WHITE,
		})
	end,
	GG = function(c)
		Pen.stamp(c, 2, 4, GG, { g = rgb(76, 214, 120) })
	end,
}

function Emotes.show(parent: Instance, id: string, props: { [string]: any }): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = "Emote"
	label.BackgroundTransparency = 1
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Size = UDim2.fromOffset(SIZE * 2, SIZE * 2)
	for key, value in props do
		(label :: any)[key] = value
	end
	Emotes.set(label, id)
	label.Parent = parent
	return label
end

function Emotes.set(label: ImageLabel, id: string)
	local picture = Paint.picture("emote:" .. id, SIZE, SIZE, function(canvas)
		PAINT[id](canvas)
		Pen.outline(canvas)
	end)
	if picture.content then
		label.ImageContent = picture.content
	end
end

local BUTTON = Vector2.new(64, 56)
local GAP = 10

-- Asks which picture to say.
function Emotes.open(say: (string) -> ())
	local wide = #PlazaData.EMOTES * (BUTTON.X + GAP) - GAP
	local window = Kit.window({ title = "EMOTES", size = Vector2.new(wide + 40, BUTTON.Y + 92) })
	local row = Kit.group(window.body, {
		Name = "Emotes",
		Position = UDim2.fromOffset(0, 4),
		Size = UDim2.fromOffset(wide, BUTTON.Y),
	})
	for i, id in PlazaData.EMOTES do
		local button = Kit.button(row, {
			Name = id,
			Position = UDim2.fromOffset((i - 1) * (BUTTON.X + GAP), 0),
			Size = UDim2.fromOffset(BUTTON.X, BUTTON.Y),
			kind = "quiet",
			onPress = function()
				window.close()
				say(id)
			end,
		})
		Emotes.show(button.face, id, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		})
	end
end

return Emotes
