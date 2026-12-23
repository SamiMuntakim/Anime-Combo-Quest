--!strict
-- Draws a label's text with the game's own pixel font (FontData), so letters use
-- the same pixel size as the art. Roblox's fonts are smooth and would not.
--
-- The TextLabel stays the source of truth: set Text, TextColor3, TextTransparency
-- or Size as usual and the letters follow. Its own text is only shown when there
-- is no image memory for the font.

local FontData = require("./FontData")
local Sprites = require("./Sprites")

local PIXEL = 2 -- canvas pixels per art pixel
local CAPITAL = 7 -- height of a capital, in art pixels
local LINE = 9
local GAP = 1

type Run = { letter: string, color: Color3? }
-- One letter on screen and what it shows. A counter that goes up changes one or two.
type Letter = {
	image: ImageLabel,
	cell: number,
	x: number,
	y: number,
	unit: number,
	color: Color3?,
	clear: number,
	on: boolean,
}

local PixelText = {}

local function widthOf(letter: string): number
	return (FontData.letters[letter] or FontData.letters["?"])[2]
end

-- How many art pixels wide each font pixel is drawn, from the label's TextSize.
local function scaleOf(textSize: number): number
	return math.max(1, math.round(textSize / 15))
end

-- Width of one line on the canvas.
function PixelText.measure(text: string, textSize: number): number
	local width = 0
	for letter in string.gmatch(text, ".") do
		width += widthOf(letter) + GAP
	end
	return math.max(0, width - GAP) * scaleOf(textSize) * PIXEL
end

-- Splits text into lines no wider than `width` canvas pixels.
function PixelText.wrap(text: string, textSize: number, width: number): { string }
	local lines: { string } = {}
	local current = ""
	for word in string.gmatch(text, "%S+") do
		local longer = if current == "" then word else `{current} {word}`
		if current ~= "" and PixelText.measure(longer, textSize) > width then
			table.insert(lines, current)
			current = word
		else
			current = longer
		end
	end
	table.insert(lines, current)
	return lines
end

-- Canvas height of `count` lines.
function PixelText.height(count: number, textSize: number): number
	return ((count - 1) * LINE + CAPITAL) * scaleOf(textSize) * PIXEL
end

-- Reads <font color="#rrggbb"> tags, the only rich text the battle uses.
local function parse(text: string, rich: boolean): { Run }
	local runs: { Run } = {}
	local color: Color3? = nil
	local at = 1
	while at <= #text do
		if rich and string.sub(text, at, at) == "<" then
			local close = string.find(text, ">", at, true) or #text
			local hex = string.match(string.sub(text, at, close), "#(%x+)")
			color = if hex then Color3.fromHex(hex) else nil
			at = close + 1
		else
			table.insert(runs, { letter = string.sub(text, at, at), color = color })
			at += 1
		end
	end
	return runs
end

-- A label's size on the canvas, worked out from the size properties so it is
-- right at once and is not affected by the camera or by scaling.
local function extent(gui: GuiObject, axis: "X" | "Y"): number
	local size = if axis == "X" then gui.Size.X else gui.Size.Y
	local parent = gui.Parent
	if size.Scale == 0 or not parent or not parent:IsA("GuiObject") then
		return size.Offset
	end
	return extent(parent, axis) * size.Scale + size.Offset
end

local function draw(label: TextLabel, holder: Frame, plain: boolean, letters: { Letter })
	local scale = scaleOf(label.TextSize)
	local unit = scale * PIXEL
	local width, height = extent(label, "X"), extent(label, "Y")
	local runs = parse(label.Text, label.RichText)

	-- Break into lines at spaces.
	local lines: { { Run } } = { {} }
	if label.TextWrapped then
		local plainText = {}
		for i, run in runs do
			plainText[i] = run.letter
		end
		local at = 1
		for i, text in PixelText.wrap(table.concat(plainText), label.TextSize, width) do
			lines[i] = {}
			while runs[at] and runs[at].letter == " " do
				at += 1
			end
			for _ = 1, #text do
				table.insert(lines[i], runs[at])
				-- Wrapping keeps one space between words.
				if runs[at].letter == " " then
					while runs[at + 1] and runs[at + 1].letter == " " do
						at += 1
					end
				end
				at += 1
			end
		end
	else
		lines[1] = runs
	end

	local pitch = math.round(LINE * label.LineHeight)
	local tall = ((#lines - 1) * pitch + CAPITAL) * unit
	local y = 0
	if label.TextYAlignment == Enum.TextYAlignment.Center then
		y = (height - tall) / 2
	elseif label.TextYAlignment == Enum.TextYAlignment.Bottom then
		y = height - tall
	end
	y = math.floor(y / PIXEL) * PIXEL

	local ink, clear = label.TextColor3, label.TextTransparency
	local used = 0
	for _, line in lines do
		local long = -GAP
		for _, run in line do
			long += widthOf(run.letter) + GAP
		end
		local x = 0
		if label.TextXAlignment == Enum.TextXAlignment.Center then
			x = (width - long * unit) / 2
		elseif label.TextXAlignment == Enum.TextXAlignment.Right then
			x = width - long * unit
		end
		x = math.floor(x / PIXEL) * PIXEL
		for _, run in line do
			if run.letter ~= " " then
				used += 1
				local shown = letters[used]
				if not shown then
					local image = Instance.new("ImageLabel")
					image.BackgroundTransparency = 1
					image.ResampleMode = Enum.ResamplerMode.Pixelated
					image.ImageContent = (Sprites.shared(FontData))
					image.ImageRectSize = Vector2.new(FontData.cellWidth, FontData.cellHeight)
					image.Parent = holder
					shown =
						{ image = image, cell = -1, x = 0, y = 0, unit = 0, color = nil, clear = 0, on = true } :: Letter
					letters[used] = shown
				end
				local image = shown.image
				local cell = (FontData.letters[run.letter] or FontData.letters["?"])[1]
				if plain then
					cell += FontData.count
				end
				if cell ~= shown.cell then
					shown.cell = cell
					image.ImageRectOffset = Vector2.new(
						cell % FontData.columns * FontData.cellWidth,
						cell // FontData.columns * FontData.cellHeight
					)
				end
				if x ~= shown.x or y ~= shown.y or unit ~= shown.unit then
					-- Cells have a pixel of outline around the letter.
					image.Position = UDim2.fromOffset(x - unit, y - unit)
					if unit ~= shown.unit then
						image.Size = UDim2.fromOffset(FontData.cellWidth * unit, FontData.cellHeight * unit)
					end
					shown.x, shown.y, shown.unit = x, y, unit
				end
				local color = run.color or ink
				if color ~= shown.color then
					shown.color = color
					image.ImageColor3 = color
				end
				if clear ~= shown.clear then
					shown.clear = clear
					image.ImageTransparency = clear
				end
				if not shown.on then
					shown.on = true
					image.Visible = true
				end
			end
			x += (widthOf(run.letter) + GAP) * unit
		end
		y += pitch * unit
	end
	for i = used + 1, #letters do
		if letters[i].on then
			letters[i].on = false
			letters[i].image.Visible = false
		end
	end
end

-- False without image memory for the font.
function PixelText.load(): boolean
	local _, ok = Sprites.shared(FontData)
	return ok
end

-- Takes over a label. Letters get a dark outline unless its stroke is off now.
function PixelText.attach(label: TextLabel)
	if not PixelText.load() then
		return
	end
	local plain = label.TextStrokeTransparency >= 1
	label.MaxVisibleGraphemes = 0
	local holder = Instance.new("Frame")
	holder.Name = "Letters"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = label

	local letters: { Letter } = {}

	-- Several properties often change together, so draw once per frame at most.
	local waiting = false
	local function refresh()
		if waiting then
			return
		end
		waiting = true
		task.defer(function()
			waiting = false
			if label.Parent then
				draw(label, holder, plain, letters)
			end
		end)
	end
	for _, property in { "Text", "TextColor3", "TextSize", "Size", "TextXAlignment", "RichText" } do
		label:GetPropertyChangedSignal(property):Connect(refresh)
	end
	label:GetPropertyChangedSignal("TextTransparency"):Connect(function()
		local clear = label.TextTransparency
		for _, letter in letters do
			if letter.on and letter.clear ~= clear then
				letter.clear = clear
				letter.image.ImageTransparency = clear
			end
		end
	end)
	refresh()
end

return PixelText
