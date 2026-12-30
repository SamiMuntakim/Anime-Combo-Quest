--!strict
-- Writes a text in a battle label with its keywords coloured and underlined, and puts an
-- unseen frame over each one, named after it. StatusTips explains those on a hover or tap.

local Keywords = require("./Keywords")
local PixelText = require("./PixelText")
local Theme = require("./Theme")

local KeywordSpots = {}

KeywordSpots.LINE = 18 -- from one line of text to the next

-- `spots` lies over `label`, which is `width` wide with TextSize 15 and wraps. `top` is
-- where its first line starts, for a number of lines. Returns that number.
function KeywordSpots.write(
	label: TextLabel,
	spots: Frame,
	text: string,
	width: number,
	top: (lines: number) -> number
): number
	local marks = Keywords.find(text)
	local lines = PixelText.wrap(text, 15, width)
	local rich = Keywords.rich(text, marks, function(word, id)
		return Keywords.colored(word, Keywords.info(id).color)
	end)
	if rich == label.Text then
		return #lines
	end
	label.Text = rich
	spots:ClearAllChildren()
	local from = 1
	for i, line in lines do
		for _, mark in marks do
			local first, last = math.max(mark.from - from + 1, 1), math.min(mark.to - from + 1, #line)
			if first <= last then
				local wide = PixelText.measure(string.sub(line, first, last), 15)
				local spot = Theme.frame(spots, {
					Name = mark.id,
					Position = UDim2.fromOffset(
						PixelText.measure(string.sub(line, 1, last), 15) - wide,
						top(#lines) + (i - 1) * KeywordSpots.LINE
					),
					Size = UDim2.fromOffset(wide, KeywordSpots.LINE),
					BackgroundTransparency = 1,
				})
				Theme.frame(spot, {
					Name = "Under",
					Position = UDim2.new(0, 0, 1, -2),
					Size = UDim2.new(1, 0, 0, 2),
					BackgroundColor3 = Keywords.info(mark.id).color,
				})
			end
		end
		from += #line + 1
	end
	return #lines
end

return KeywordSpots
