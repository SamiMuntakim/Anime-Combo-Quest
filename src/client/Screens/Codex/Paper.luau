--!strict
-- The look of the book: two cream pages in a cover, ink instead of white letters, and a
-- column of text that grows as long as it needs.

local Kit = require("../../UI")
local Press = require("../../UI/Press")

local Theme = Kit.Theme

local Paper = {}

local rgb = Color3.fromRGB
Paper.PAGE = rgb(244, 236, 214)
Paper.SHADE = rgb(226, 214, 186)
Paper.LINE = rgb(203, 188, 158)
Paper.INK = rgb(52, 40, 62)
Paper.SOFT = rgb(112, 96, 104) -- notes; still dark enough on the page
Paper.RED = rgb(168, 40, 52)
Paper.BLUE = rgb(26, 92, 128)

local MARGIN = 8 -- of the cover around the pages
local EDGE = 14 -- inside a page
local SPINE = 12

function Paper.frame(parent: Instance, props: { [string]: any }): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	for key, value in props do
		(frame :: any)[key] = value
	end
	frame.Parent = parent
	return frame
end

-- One page. Returns the part inside its margins.
local function sheet(book: Frame, name: string, x: number, width: number, height: number, look: number): Frame
	local page = Paper.frame(book, {
		Name = name,
		BackgroundColor3 = Paper.PAGE,
		Position = UDim2.fromOffset(x, MARGIN),
		Size = UDim2.fromOffset(width, height),
	})
	-- The pages below it, and the bend at the spine.
	for i, shade in { Paper.LINE, Paper.SHADE, Paper.LINE } do
		Paper.frame(page, {
			Name = "Under" .. i,
			BackgroundColor3 = shade,
			Position = if look > 0 then UDim2.new(1, -i * 2, 0, 0) else UDim2.fromOffset(i * 2 - 2, 0),
			Size = UDim2.new(0, 2, 1, 0),
		})
	end
	for i = 1, 3 do
		Paper.frame(page, {
			Name = "Bend" .. i,
			BackgroundColor3 = Paper.LINE,
			BackgroundTransparency = 0.2 + i * 0.2,
			Position = if look > 0 then UDim2.fromOffset(i * 4 - 4, 0) else UDim2.new(1, -i * 4, 0, 0),
			Size = UDim2.new(0, 4, 1, 0),
		})
	end
	return Kit.group(page, {
		Name = "Inside",
		Position = UDim2.fromOffset(EDGE, EDGE - 4),
		Size = UDim2.new(1, -2 * EDGE, 1, -2 * EDGE + 8),
	})
end

export type Book = { root: Frame, left: Frame, right: Frame, size: Vector2 } -- `size` of the inside of a page

-- An open book of this size. `share` is the left page's part of the width.
function Paper.book(parent: Instance, position: UDim2, size: Vector2, share: number?): Book
	local root = Kit.panel(parent, {
		Name = "Book",
		tone = "teal",
		Position = position,
		Size = UDim2.fromOffset(size.X, size.Y),
	})
	local height = size.Y - 2 * MARGIN
	local room = size.X - 2 * MARGIN - SPINE
	local leftWidth = math.floor(room * (share or 0.5) / 2) * 2
	local left = sheet(root, "LeftPage", MARGIN, leftWidth, height, -1)
	local right = sheet(root, "RightPage", MARGIN + leftWidth + SPINE, room - leftWidth, height, 1)
	return {
		root = root,
		left = left,
		right = right,
		size = Vector2.new(room - leftWidth - 2 * EDGE, height - 2 * EDGE + 8),
	}
end

-- Words in ink.
function Paper.words(parent: Instance, text: string, props: { [string]: any }): TextLabel
	local all: { [string]: any } = { TextColor3 = Paper.INK }
	for key, value in props do
		all[key] = value
	end
	return Kit.body(parent, text, all)
end

function Paper.title(parent: Instance, text: string, props: { [string]: any }): TextLabel
	local all: { [string]: any } =
		{ TextColor3 = Paper.INK, outline = 0, TextXAlignment = Enum.TextXAlignment.Left, fit = true }
	for key, value in props do
		all[key] = value
	end
	return Kit.heading(parent, text, all)
end

-- A line that can be tapped, darker while a finger is on it.
function Paper.row(
	parent: Instance,
	name: string,
	props: { [string]: any },
	selected: boolean,
	press: (() -> ())?
): GuiObject
	local root: GuiObject
	if press then
		local button = Press.button(name)
		Press.bind(button, { press = press })
		root = button
	else
		root = Instance.new("Frame")
		root.Name = name
	end
	root.BackgroundColor3 = Paper.SHADE
	root.BackgroundTransparency = if selected then 0 else 1
	root.BorderSizePixel = 0
	for key, value in props do
		(root :: any)[key] = value
	end
	Paper.frame(root, {
		Name = "Rule",
		BackgroundColor3 = Paper.LINE,
		Position = UDim2.new(0, 0, 1, -2),
		Size = UDim2.new(1, 0, 0, 2),
	})
	root.Parent = parent
	return root
end

export type Flow = {
	root: ScrollingFrame,
	-- A heading with a line under it.
	section: (text: string, color: Color3?) -> (),
	text: (text: string, color: Color3?, size: number?) -> (),
	-- Small mark or icon in front, then a title and what it means.
	item: (icon: string?, title: string?, text: string, note: string?) -> (),
	-- An empty strip for a picture or button.
	box: (height: number) -> Frame,
}

-- A column that scrolls when it is longer than its place.
function Paper.flow(parent: Instance, position: UDim2, size: Vector2): Flow
	local root = Instance.new("ScrollingFrame")
	root.Name = "Flow"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Position = position
	root.Size = UDim2.fromOffset(size.X, size.Y)
	root.ScrollBarThickness = 8
	root.ScrollBarImageColor3 = Paper.SOFT
	root.ScrollingDirection = Enum.ScrollingDirection.Y
	root.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	root.CanvasSize = UDim2.new()
	root.AutomaticCanvasSize = Enum.AutomaticSize.Y
	root.Selectable = true -- so that a gamepad can scroll it
	root.Parent = parent
	local column = Kit.stack(root, {
		Name = "Column",
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromOffset(size.X - 14, 0),
		gap = 6,
	})
	local n = 0
	local function order(): number
		n += 1
		return n
	end
	local function paragraph(on: Instance, text: string, width: number, props: { [string]: any }): TextLabel
		local all: { [string]: any } = {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromOffset(width, 0),
			TextSize = Theme.NOTE,
			TextYAlignment = Enum.TextYAlignment.Top,
		}
		for key, value in props do
			all[key] = value
		end
		all.TextColor3 = all.TextColor3 or Paper.INK
		if all.Name == "ItemTitle" then
			return Paper.words(on, text, all)
		end
		all.ink = true
		return Kit.explained(on, text, all)
	end
	local width = size.X - 14
	return {
		root = root,
		section = function(text, color)
			local head =
				Kit.group(column, { Name = "Section", Size = UDim2.fromOffset(width, 28), LayoutOrder = order() })
			Paper.title(head, text, {
				Position = UDim2.fromOffset(0, 6),
				Size = UDim2.fromOffset(width, 18),
				TextSize = Theme.SMALL,
				TextColor3 = color or Paper.BLUE,
			})
			Paper.frame(head, {
				BackgroundColor3 = Paper.LINE,
				Position = UDim2.new(0, 0, 1, -2),
				Size = UDim2.new(1, 0, 0, 2),
			})
		end,
		text = function(text, color, textSize)
			paragraph(column, text, width, {
				LayoutOrder = order(),
				TextColor3 = color or Paper.INK,
				TextSize = textSize or Theme.NOTE,
			})
		end,
		item = function(icon, title, text, note)
			local row = Kit.group(column, {
				Name = "Item",
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.fromOffset(width, 0),
				LayoutOrder = order(),
			})
			local left = 14
			if icon then
				left = 40
				Kit.icon(row, icon, { Name = "Mark", Size = UDim2.fromOffset(32, 32) })
			else
				Paper.frame(row, {
					Name = "Mark",
					BackgroundColor3 = Paper.BLUE,
					Position = UDim2.fromOffset(2, 7),
					Size = UDim2.fromOffset(6, 6),
				})
			end
			local lines = Kit.stack(row, {
				Name = "Lines",
				AutomaticSize = Enum.AutomaticSize.Y,
				Position = UDim2.fromOffset(left, 0),
				Size = UDim2.fromOffset(width - left, 0),
				gap = 0,
			})
			if title then
				paragraph(lines, title, width - left, { Name = "ItemTitle", LayoutOrder = 1, TextSize = Theme.BODY })
			end
			paragraph(lines, text, width - left, { Name = "ItemText", LayoutOrder = 2 })
			if note then
				paragraph(lines, note, width - left, {
					Name = "ItemNote",
					LayoutOrder = 3,
					TextSize = Theme.NOTE,
					TextColor3 = Paper.SOFT,
				})
			end
		end,
		box = function(height)
			return Kit.group(column, { Name = "Box", Size = UDim2.fromOffset(width, height), LayoutOrder = order() })
		end,
	}
end

return Paper
