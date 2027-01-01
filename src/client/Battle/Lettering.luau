--!strict
-- The words of the battle, in the same font as the menus (UI/Theme takes it from here).
--
-- The battle is laid out on a grid: a capital is 14 canvas pixels high per step of
-- `TextSize`, and lines are 18 apart. Real fonts keep room above and below their letters,
-- so the words are drawn by a label of their own, placed so that the letters sit where the
-- grid wants them. Set Text, TextColor3, TextTransparency or Size on the outer label as
-- usual and the words follow.

local TextService = game:GetService("TextService")

local Casing = require("../UI/Casing")

local FONT = Enum.Font.Oswald
local INK = Color3.fromRGB(10, 20, 38)
local CAPITAL = 14
local LINE = 18
local FONT_SIZE = 22 -- per step
local ABOVE, BELOW = 5, 4 -- empty room around a line of the font, per step
local MEASURED = 100 -- TextSize that letters are measured at: the bigger, the more exact

local Lettering = { FONT = FONT }

local widths: { [string]: number } = {}

local function lineOf(text: string): number
	return TextService:GetTextSize(text, MEASURED, FONT, Vector2.new(1000, 1000)).X / MEASURED
end

-- For TextSize 1. A space has a width only between two letters: at the end of a line it
-- can count as nothing.
local function widthOf(letter: string): number
	local width = widths[letter]
	if not width then
		width = if letter == " " then lineOf("n n") - lineOf("nn") else lineOf(letter)
		widths[letter] = width
	end
	return width
end

-- 15 is one step, 30 two, and so on.
local function stepsOf(textSize: number): number
	return math.max(1, math.round(textSize / 15))
end

-- Width of one line on the canvas.
function Lettering.measure(text: string, textSize: number): number
	local width = 0
	for letter in string.gmatch(Casing.title(text), utf8.charpattern) do
		width += widthOf(letter)
	end
	return math.ceil(width * stepsOf(textSize) * FONT_SIZE)
end

-- Splits text into lines no wider than `width` canvas pixels.
function Lettering.wrap(text: string, textSize: number, width: number): { string }
	local lines: { string } = {}
	local current = ""
	for word in string.gmatch(text, "%S+") do
		local longer = if current == "" then word else `{current} {word}`
		if current ~= "" and Lettering.measure(longer, textSize) > width then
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
function Lettering.height(count: number, textSize: number): number
	return ((count - 1) * LINE + CAPITAL) * stepsOf(textSize)
end

-- A label's width on the canvas, worked out from the size properties so it is
-- right at once and is not affected by the camera or by scaling.
local function widthOn(gui: GuiObject): number
	local size = gui.Size.X
	local parent = gui.Parent
	if size.Scale == 0 or not parent or not parent:IsA("GuiObject") then
		return size.Offset
	end
	return widthOn(parent) * size.Scale + size.Offset
end

-- Breaks the lines here instead of leaving it to the label, so that what is laid over the
-- words (KeywordSpots) knows where they are.
local function broken(label: TextLabel): string
	local text = string.gsub(label.Text, " +", " ")
	if not label.TextWrapped then
		return text
	end
	local plain = if label.RichText then string.gsub(text, "<[^>]+>", "") else text
	local breaks: { [number]: boolean } = {}
	local at = 0
	for _, line in Lettering.wrap(plain, label.TextSize, widthOn(label)) do
		at += #line + 1
		breaks[at] = true
	end
	local out = {}
	local count, inTag = 0, false
	for i = 1, #text do
		local letter = string.sub(text, i, i)
		if label.RichText and letter == "<" then
			inTag = true
		end
		if not inTag then
			count += 1
			if breaks[count] then
				letter = "\n"
			end
		elseif letter == ">" then
			inTag = false
		end
		out[i] = letter
	end
	return table.concat(out)
end

-- Takes over a label. Letters get a dark outline unless its stroke is off now.
function Lettering.attach(label: TextLabel)
	label.MaxVisibleGraphemes = 0
	local words = Instance.new("TextLabel")
	words.Name = "Letters"
	words.BackgroundTransparency = 1
	words.BorderSizePixel = 0
	words.Font = FONT
	words.TextStrokeColor3 = INK
	local plain = label.TextStrokeTransparency >= 1

	local function write()
		words.RichText = label.RichText
		local text = Casing.title(broken(label))
		words.LineHeight = if string.find(text, "\n", 1, true) then LINE / FONT_SIZE * label.LineHeight else 1
		words.Text = text
	end
	local function place()
		local steps = stepsOf(label.TextSize)
		words.TextSize = steps * FONT_SIZE
		words.Position = UDim2.fromOffset(0, -ABOVE * steps)
		words.Size = UDim2.new(1, 0, 1, (ABOVE + BELOW) * steps)
		words.TextXAlignment = label.TextXAlignment
		words.TextYAlignment = label.TextYAlignment
	end
	local function paint()
		words.TextColor3 = label.TextColor3
		words.TextTransparency = label.TextTransparency
		words.TextStrokeTransparency = if plain then 1 else label.TextTransparency
	end
	place()
	write()
	paint()
	words.Parent = label

	-- Several of these often change together, so write once per frame at most.
	local waiting = false
	local function refresh()
		if waiting then
			return
		end
		waiting = true
		task.defer(function()
			waiting = false
			if label.Parent then
				place()
				write()
			end
		end)
	end
	for _, property in { "Text", "TextSize", "Size", "TextXAlignment", "TextYAlignment", "RichText" } do
		label:GetPropertyChangedSignal(property):Connect(refresh)
	end
	for _, property in { "TextColor3", "TextTransparency" } do
		label:GetPropertyChangedSignal(property):Connect(paint)
	end
end

return Lettering
