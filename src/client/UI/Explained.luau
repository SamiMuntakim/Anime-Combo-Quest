--!strict
-- Sentences about moves, passives and items. Their keywords (Battle/Keywords) are coloured
-- and underlined; hover one, or tap it, to read what it does.
--
-- Roblox doesn't say where a word ends up, so the lines are broken here: the label never
-- wraps by itself, and every keyword's place follows from the widths of the words before it.

local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Keywords = require("../Battle/Keywords")
local Label = require("./Label")
local Overlay = require("./Overlay")
local Press = require("./Press")
local Props = require("./Props")
local Theme = require("./Theme")

local Explained = {}

local SMALLEST = 8
local MEASURED = 100 -- TextSize that words are measured at: the bigger, the more exact
local SPARE = 0.98 -- of the width, as letters on screen are rounded to whole pixels
local REACH = 4 -- how far outside a word still counts

type Line = { from: number, to: number }

local widths: { [string]: number } = {}

-- For TextSize 1.
local function widthOf(text: string, font: Enum.Font): number
	local key = `{font.Name}:{text}`
	local width = widths[key]
	if not width then
		width = TextService:GetTextSize(text, MEASURED, font, Vector2.new(100000, 1000)).X / MEASURED
		widths[key] = width
	end
	return width
end

-- Where the lines of a text start and end, at most `width` wide.
local function wrap(text: string, font: Enum.Font, size: number, width: number): { Line }
	local lines: { Line } = {}
	local space = widthOf("a a", font) - 2 * widthOf("a", font)
	local line: Line? = nil
	local used = 0
	local at = 1
	while true do
		local from, to = string.find(text, "[^ \n]+", at)
		if not from or not to then
			break
		end
		local wide = widthOf(string.sub(text, from, to), font) * size
		local broken = string.find(string.sub(text, at, from - 1), "\n", 1, true) ~= nil
		if line and not broken and used + space * size + wide <= width then
			line.to = to
			used += space * size + wide
		else
			local new = { from = from, to = to }
			table.insert(lines, new)
			line = new
			used = wide
		end
		at = to + 1
	end
	return lines
end

-- A size on the canvas, worked out from the size properties, so it is known at once.
local function extent(gui: Instance?, axis: "X" | "Y"): number
	if not gui or not gui:IsA("GuiObject") then
		return 0
	end
	local size = if axis == "X" then gui.Size.X else gui.Size.Y
	return if size.Scale == 0 then size.Offset else extent(gui.Parent, axis) * size.Scale + size.Offset
end

local function escape(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end

local function hotspot(label: TextLabel, id: string, x: number, y: number, width: number, height: number)
	local info = Keywords.info(id)
	local spot = Press.button("Keyword_" .. id)
	spot.Position = UDim2.fromOffset(x - REACH, y - REACH)
	spot.Size = UDim2.fromOffset(width + 2 * REACH, height + 2 * REACH)
	spot.Selectable = false -- a gamepad reads them where the whole text is explained
	spot.ZIndex = 5
	spot.Parent = label
	Press.bind(spot, {
		hover = function(on)
			if not on then
				Overlay.unhint(spot)
			elseif UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
				Overlay.hint(spot, info.title, info.text)
			end
		end,
		press = function()
			Overlay.unhint(spot)
			Overlay.tip(spot, info.title, info.text)
		end,
	})
end

-- Like Label.body. `ink` is for pages: darker colours that read well on paper.
function Explained.body(parent: Instance, text: string, props: Props.Props): TextLabel
	local all: Props.Props = {}
	for key, value in props do
		if key ~= "ink" then
			all[key] = value
		end
	end
	text = string.gsub(text, " +", " ")
	if #Keywords.find(text) == 0 then
		return Label.body(parent, text, all)
	end

	local box: UDim2 = props.Size or UDim2.new()
	local width = extent(parent, "X") * box.X.Scale + box.X.Offset
	local height = extent(parent, "Y") * box.Y.Scale + box.Y.Offset
	local font: Enum.Font = props.Font or Theme.FONT_BODY
	local size: number = props.TextSize or Theme.BODY
	local lines = wrap(text, font, size, width * SPARE)
	if props.fit then
		local function spills(): boolean
			if #lines * size > height then
				return true
			end
			for _, line in lines do
				if widthOf(string.sub(text, line.from, line.to), font) * size > width then
					return true
				end
			end
			return false
		end
		while size > SMALLEST and spills() do
			size -= 1
			lines = wrap(text, font, size, width * SPARE)
		end
	end

	local rows = {}
	local found: { { id: string, line: number, x: number, width: number } } = {}
	local longs = {}
	for i, line in lines do
		local words = string.sub(text, line.from, line.to)
		longs[i] = widthOf(words, font) * size
		-- Looked for in the whole text, so one that is broken over two lines still counts.
		local marks: { Keywords.Mark } = {}
		for _, mark in Keywords.find(text) do
			local from, to = math.max(mark.from, line.from), math.min(mark.to, line.to)
			if from <= to then
				local part = { from = from - line.from + 1, to = to - line.from + 1, id = mark.id }
				table.insert(marks, part)
				local wide = widthOf(string.sub(words, part.from, part.to), font) * size
				local before = widthOf(string.sub(words, 1, part.to), font) * size - wide
				table.insert(found, { id = mark.id, line = i, x = before, width = wide })
			end
		end
		rows[i] = Keywords.rich(words, marks, function(word, id)
			local color = Keywords.info(id).color
			return `<u>{Keywords.colored(word, if props.ink then color:Lerp(Color3.new(), 0.6) else color)}</u>`
		end, escape)
	end

	all.fit = nil
	all.RichText = true
	all.TextSize = size
	all.TextWrapped = false
	local label = Label.body(parent, table.concat(rows, "\n"), all)
	local top = if props.AutomaticSize or label.TextYAlignment == Enum.TextYAlignment.Top
		then 0
		elseif label.TextYAlignment == Enum.TextYAlignment.Bottom then height - #lines * size
		else (height - #lines * size) / 2
	for _, at in found do
		local left = if label.TextXAlignment == Enum.TextXAlignment.Left
			then 0
			elseif label.TextXAlignment == Enum.TextXAlignment.Right then width - longs[at.line]
			else (width - longs[at.line]) / 2
		hotspot(label, at.id, left + at.x, top + (at.line - 1) * size, at.width, size)
	end
	return label
end

return Explained
