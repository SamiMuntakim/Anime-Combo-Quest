--!strict
-- The colosseum behind the Arena's menus: the same picture its battles are
-- fought in, in the colour of the season, with a restless crowd, sparks and two
-- searchlights.

local Arenas = require("../../Battle/Arenas")
local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local Sprites = require("../../Battle/Sprites")

local Theme = Kit.Theme

local Grounds = {}

local SPARKS = 26
local MORE = 50 -- art rows of floor added below the picture
local TOP = -96 -- canvas row where the picture starts: the crowd is at the height of the title

-- Fills the canvas and past its edges. The pictures go when `scope` is cleaned.
-- `place` is another battle's backdrop, by the first part of its stage ids.
function Grounds.new(parent: Frame, tint: { number }, scope: Kit.Scope, place: string?): Frame
	local arena = Arenas.load(Arenas.PLACES[place or "arena"])
	local color = Theme.toColor(tint)
	local root = Kit.group(parent, { Name = "Grounds", Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	local function image(data: any): any
		local ok, content = pcall(Sprites.image, data)
		if not ok then
			return nil -- out of image memory: the plain backdrop stays
		end
		scope:add(function()
			content.Object:Destroy()
		end)
		return content
	end
	local art = image(arena)
	if not art then
		return root
	end
	local size = Vector2.new(arena.width, arena.height) * Theme.PIXEL
	local light = color:Lerp(Color3.new(1, 1, 1), 0.35)
	local strip = arena.strip
	local moving = if strip
		then image({ width = strip.width, height = strip.height, palette = arena.palette, pixels = strip.pixels })
		else nil
	local crowds: { ImageLabel } = {}
	for side = -1, 1 do
		local mirrored = side ~= 0
		local piece = Icons.image(root, {
			Name = "Art",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, side * (size.X - 2), 0, TOP),
			Size = UDim2.fromOffset(size.X, size.Y),
			ImageContent = art,
			ImageColor3 = light,
			ImageRectOffset = Vector2.new(if mirrored then arena.width else 0, 0),
			ImageRectSize = Vector2.new(if mirrored then -arena.width else arena.width, arena.height),
			ZIndex = if mirrored then 1 else 2,
		})
		-- More floor for square screens: its last rows once more, upside down.
		Icons.image(piece, {
			Name = "Floor",
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromScale(1, MORE / arena.height),
			ImageContent = art,
			ImageColor3 = light,
			ImageRectOffset = Vector2.new(if mirrored then arena.width else 0, arena.height),
			ImageRectSize = Vector2.new(if mirrored then -arena.width else arena.width, -MORE),
		})
		if strip and moving then
			local x = if mirrored then arena.width - strip.x - strip.width else strip.x
			local tall = strip.height / strip.frames
			table.insert(
				crowds,
				Icons.image(piece, {
					Name = "Crowd",
					Position = UDim2.fromScale(x / arena.width, strip.y / arena.height),
					Size = UDim2.fromScale(strip.width / arena.width, tall / arena.height),
					ImageContent = moving,
					ImageColor3 = light,
					ImageRectOffset = Vector2.new(if mirrored then strip.width else 0, 0),
					ImageRectSize = Vector2.new(if mirrored then -strip.width else strip.width, tall),
					Visible = false,
				})
			)
		end
	end
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.AnchorPoint = Vector2.new(0.5, 0.5)
	shade.BackgroundColor3 = Theme.INK:Lerp(color, 0.12)
	shade.BackgroundTransparency = 0.6
	shade.BorderSizePixel = 0
	shade.Position = UDim2.fromScale(0.5, 0.5)
	shade.Size = UDim2.fromScale(3, 3)
	shade.ZIndex = 3
	shade.Parent = root
	local beams = {}
	for i = 1, if place then 0 else 2 do
		local beam = Instance.new("Frame")
		beam.Name = "Beam"
		beam.AnchorPoint = Vector2.new(0.5, 0.5)
		beam.BackgroundColor3 = light:Lerp(Color3.new(1, 1, 1), 0.5)
		beam.BackgroundTransparency = 0.88
		beam.BorderSizePixel = 0
		beam.Position = UDim2.fromOffset(if i == 1 then 250 else 710, 260)
		beam.Size = UDim2.fromOffset(90, 1200)
		beam.ZIndex = 4
		beam.Parent = root
		beams[i] = beam
	end
	local sparks: { Frame } = {}
	for i = 1, SPARKS do
		local spark = Instance.new("Frame")
		spark.Name = "Spark"
		spark.BackgroundColor3 = if i % 3 == 0 then Theme.GOLD else light
		spark.BackgroundTransparency = 0.25
		spark.BorderSizePixel = 0
		spark.Size = UDim2.fromOffset(if i % 4 == 0 then 6 else 4, if i % 4 == 0 then 6 else 4)
		spark.ZIndex = 5
		spark.Parent = root
		sparks[i] = spark
	end
	Kit.Motion.loop(root, function(t)
		for i, spark in sparks do
			local x = (i * 283 + math.sin(t * 0.9 + i) * 24) % 1160 - 100
			local y = 620 - (i * 179 + t * (26 + i * 13 % 20)) % 700
			spark.Position = UDim2.fromOffset(x // 2 * 2, y // 2 * 2)
		end
		for i, beam in beams do
			beam.Rotation = (if i == 1 then 24 else -24) + math.sin(t * 0.5 + i * 2) * 12
		end
		for _, crowd in crowds do
			crowd.Visible = t * 1000 // (strip :: any).ms % ((strip :: any).frames + 1) > 0
		end
	end)
	return root
end

return Grounds
