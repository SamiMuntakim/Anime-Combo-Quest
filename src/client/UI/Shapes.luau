--!strict
-- The kit's painted shapes: bevelled boxes that stretch, slanted plates and
-- rarity card frames.

local Moods = require("./Scenes/Plaza/Moods")
local Paint = require("./Paint")
local Theme = require("./Theme")

local pack = Paint.pack
local INK = pack(Theme.INK)
-- Main buttons wear snow while it lies in town.
local SNOW: { light: number, shade: number }? = if Moods.now.snow
	then { light = pack(Color3.fromRGB(246, 251, 255)), shade = pack(Color3.fromRGB(176, 208, 230)) }
	else nil

local Shapes = {}

local PIXEL = Theme.PIXEL
local BORDER = 6 -- art pixels kept unstretched on each side of a box

-- How far in the outline starts on the rows near a corner.
local CORNER = { [0] = 2, [1] = 1 }

local function inset(y: number, height: number): number
	return CORNER[math.min(y, height - 1 - y)] or 0
end

local function paintBox(canvas: Paint.Canvas, name: string, lip: number, drop: number, edge: Color3?)
	local tone = Theme.tone(name)
	local w, h = canvas.width, canvas.height
	local base, light, deep = pack(tone.base), pack(edge or tone.light), pack(tone.deep)
	local shine = pack(tone.shine)
	local snow = if name == "main" and lip > 0 then SNOW else nil
	for y = drop, h - 1 do
		local row, tall = y - drop, h - drop
		local from = inset(row, tall)
		for x = from, w - 1 - from do
			local side = math.min(x - from, w - 1 - from - x)
			local bottom = tall - 1 - row
			local color = base
			if row == 0 or bottom == 0 or side == 0 then
				color = INK
			elseif lip > 0 and bottom <= lip then
				color = deep
			elseif row == 1 or side == 1 or (lip == 0 and bottom == 1) then
				color = light
			end
			-- One bright pixel in the top left catches the light.
			if row == 1 and x - from >= 2 and x - from <= 3 then
				color = shine
			end
			if snow and side > 0 and row > 0 and row <= 3 then
				color = if row == 3 then snow.shade else snow.light
			end
			Paint.set(canvas, x, y, color)
		end
	end
end

local function sliced(props: any, picture: Paint.Picture, fallback: Color3): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.ScaleType = Enum.ScaleType.Slice
	label.SliceCenter = Rect.new(BORDER, BORDER, picture.width - BORDER, picture.height - BORDER)
	label.SliceScale = PIXEL
	label.Size = UDim2.fromScale(1, 1)
	for key, value in props do
		(label :: any)[key] = value
	end
	Paint.apply(label, picture, fallback)
	return label
end

export type BoxStyle = {
	tone: string,
	lip: number?, -- art pixels of raised edge below; 0 is a flat panel
	drop: number?, -- art pixels pushed down (a pressed button)
	edge: Color3?, -- replaces the tone's light edge
}

local function boxPicture(style: BoxStyle): Paint.Picture
	local lip, drop, size = style.lip or 0, style.drop or 0, BORDER * 2 + 4
	local key = `box:{style.tone}:{lip}:{drop}:{if style.edge then style.edge:ToHex() else ""}`
	return Paint.picture(key, size, size, function(canvas)
		paintBox(canvas, style.tone, lip, drop, style.edge)
	end)
end

-- A bevelled box that fills `parent` and sits behind its other children.
function Shapes.box(parent: Instance, style: BoxStyle): ImageLabel
	local label = sliced({ Name = "Box", ZIndex = 0 }, boxPicture(style), Theme.tone(style.tone).base)
	label.Parent = parent
	return label
end

function Shapes.setBox(label: ImageLabel, style: BoxStyle)
	Paint.apply(label, boxPicture(style), Theme.tone(style.tone).base)
end

export type SlantStyle = {
	tone: string,
	width: number, -- canvas pixels
	height: number,
	lip: number?,
	drop: number?,
	flat: boolean?, -- no bevel or shine: for name plates and tab marks
	straight: ("left" | "right")?, -- keep this side upright
}

-- A plate with two leaning sides, one pixel over for every two up.
function Shapes.slantPicture(style: SlantStyle): Paint.Picture
	local w, h = math.round(style.width / PIXEL), math.round(style.height / PIXEL)
	local lip, drop = style.lip or 0, style.drop or 0
	local key = `slant:{style.tone}:{w}:{h}:{lip}:{drop}:{style.flat}:{style.straight}`
	return Paint.picture(key, w, h, function(canvas)
		local tone = Theme.tone(style.tone)
		local tall = h - drop
		local lean = (tall - 1) // 2
		local deep, light, shine = pack(tone.deep), pack(tone.light), pack(tone.shine)
		local face = tall - lip
		local steps = {}
		for i = 0, 5 do
			steps[i] = pack(tone.light:Lerp(tone.base, math.min(i / 3, 1)))
		end
		local base = pack(tone.base)
		for row = 0, tall - 1 do
			local shift = (tall - 1 - row) // 2
			local from = if style.straight == "left" then 0 else shift
			local to = w - 1 - (if style.straight == "right" then 0 else lean - shift)
			for x = from, to do
				local color
				if row == 0 or row == tall - 1 or x == from or x == to then
					color = INK
				elseif row >= face - 1 then
					color = if row == face - 1 then INK else deep
					if lip == 0 then
						color = deep
					end
				elseif style.flat then
					color = base
				elseif row == 1 then
					color = shine
				elseif x == from + 1 or row == 2 then
					color = light
				else
					-- Top light fades into the base in dithered bands.
					local level = row / face * 5
					local index = math.floor(level)
					if Paint.dither(x, row, level - index) then
						index += 1
					end
					color = steps[math.min(index, 5)]
				end
				Paint.set(canvas, x, row + drop, color)
			end
		end
		local snow = if style.tone == "main" and lip > 0 and not style.flat then SNOW else nil
		if snow then
			-- It lies on the top edge, uneven underneath.
			for x = 0, w - 1 do
				local thick = 3 + math.floor(1.4 + 1.6 * math.sin(x / 5) + 1.2 * math.sin(x / 2.3 + 2))
				for row = 1, math.min(thick, face - 4) do
					local shift = (tall - 1 - row) // 2
					if x > shift and x < w - 1 - (lean - shift) then
						Paint.set(canvas, x, row + drop, if row == thick then snow.shade else snow.light)
					end
				end
			end
		end
	end)
end

function Shapes.slant(parent: Instance, style: SlantStyle, props: { [string]: any }): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Size = UDim2.fromOffset(style.width, style.height)
	Paint.apply(label, Shapes.slantPicture(style), Theme.tone(style.tone).base)
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

-- Card frames. Every rarity has its own outline, so colour isn't the only sign:
-- Rare is square, Epic has cut corners, Legendary adds side studs and a double
-- edge, Mythic grows horns and a crest.
local CREST = 4 -- art pixels above every card, so all rarities line up

local function outline(rarity: string, x: number, y: number, w: number, h: number): boolean
	local left, right = x, w - 1 - x
	local side = math.min(left, right)
	local top, bottom = y - CREST, h - 1 - y
	if rarity == "MYTHIC" and top < 0 then
		local middle = math.abs(x - (w - 1) / 2)
		return middle <= (top + CREST) * 1.5 + 1 or (side >= 1 and side <= 1 + (top + CREST) // 2)
	end
	if top < 0 then
		return false
	end
	local edge = math.min(top, bottom)
	if rarity == "RARE" then
		return true
	elseif rarity == "EPIC" then
		return side + edge >= 4
	elseif rarity == "LEGENDARY" then
		return if edge < 2 then side >= 2 else true
	end
	return if bottom < 3 then side >= 3 - bottom else true
end

-- `tone` colours the inside behind the portrait (usually by element).
function Shapes.cardPicture(
	rarity: string,
	width: number,
	height: number,
	tone: Theme.Tone,
	lit: boolean
): Paint.Picture
	local w, h = width // PIXEL, height // PIXEL
	local key = `card:{rarity}:{w}:{h}:{tone.base:ToHex()}:{lit}`
	return Paint.picture(key, w, h, function(canvas)
		local frame = Theme.tone(rarity)
		local deep, base, light, shine = pack(frame.deep), pack(frame.base), pack(frame.light), pack(frame.shine)
		local inDeep, inBase, inLight = pack(tone.deep), pack(tone.base), pack(tone.light:Lerp(tone.base, 0.55))
		local thick = if rarity == "LEGENDARY" or rarity == "MYTHIC" then 4 else 3
		for y = 0, h - 1 do
			for x = 0, w - 1 do
				if not outline(rarity, x, y, w, h) then
					continue
				end
				local rim = false
				for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					local nx, ny = x + d[1], y + d[2]
					if nx < 0 or ny < 0 or nx >= w or ny >= h or not outline(rarity, nx, ny, w, h) then
						rim = true
					end
				end
				local top, bottom = y - CREST, h - 1 - y
				local depth = math.min(x, w - 1 - x, top, bottom)
				local color
				if rim or depth == thick then
					color = INK
				elseif depth < thick then
					color = if lit then shine elseif top <= 1 or x == 1 then light elseif bottom == 1 then deep else base
					if thick == 4 and depth == 3 then
						color = deep
					end
				else
					-- Slanted light and dots behind the portrait.
					local ramp = (x + y) / (w + h)
					color = if ramp < 0.36 then inBase else inDeep
					if ramp >= 0.36 and Paint.halftone(x, y, (0.72 - ramp) * 1.6, 5) then
						color = inBase
					end
					if (x + y) % 26 < 3 and ramp < 0.5 then
						color = inLight
					end
				end
				Paint.set(canvas, x, y, color)
			end
		end
		if rarity == "LEGENDARY" then
			-- Diamond studs halfway down each side and at the top.
			for _, at in { { 2, h // 2 }, { w - 3, h // 2 }, { w // 2, CREST + 1 } } do
				for dy = -3, 3 do
					for dx = -3, 3 do
						local d = math.abs(dx) + math.abs(dy)
						if d <= 3 then
							Paint.set(
								canvas,
								at[1] + dx,
								at[2] + dy,
								if d == 3 then INK elseif dx + dy < 0 then shine else light
							)
						end
					end
				end
			end
		elseif rarity == "MYTHIC" then
			-- A gem in the crest.
			for dy = -2, 2 do
				for dx = -2, 2 do
					local d = math.abs(dx) + math.abs(dy)
					if d <= 2 then
						Paint.set(canvas, w // 2 + dx, CREST + dy, if d == 2 then INK else shine)
					end
				end
			end
		end
	end)
end

Shapes.CREST = CREST * PIXEL

-- Gold corner brackets: gamepad selection and the guide's highlight.
function Shapes.brackets(parent: Instance, color: Color3, props: { [string]: any }): Frame
	local root = Instance.new("Frame")
	root.Name = "Brackets"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	for _, corner in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local ax, ay = corner[1], corner[2]
		for _, size in { { 18, 4 }, { 4, 18 } } do
			for layer = 1, 2 do
				local grow = if layer == 1 then 2 else 0
				local bar = Instance.new("Frame")
				bar.BorderSizePixel = 0
				bar.AnchorPoint = Vector2.new(ax, ay)
				bar.Position = UDim2.new(ax, (ax * 2 - 1) * (6 + grow), ay, (ay * 2 - 1) * (6 + grow))
				bar.Size = UDim2.fromOffset(size[1] + grow * 2, size[2] + grow * 2)
				bar.BackgroundColor3 = if layer == 1 then Theme.INK else color
				bar.ZIndex = layer
				bar.Parent = root
			end
		end
	end
	for key, value in props do
		(root :: any)[key] = value
	end
	root.Parent = parent
	return root
end

return Shapes
