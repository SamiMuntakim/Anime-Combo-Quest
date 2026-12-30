--!strict
-- A scrolling grid of tiles. Only the rows on screen exist, so a bag of 400
-- items costs the same as a bag of 20. Works with touch, wheel and gamepad.

local Press = require("./Press")
local Props = require("./Props")
local Theme = require("./Theme")

local Grid = {}

export type Grid = {
	root: ScrollingFrame,
	set: (items: { any }, keepPlace: boolean?) -> (), -- shows a new list
	refresh: () -> (), -- draws the visible tiles again
	scrollTo: (index: number) -> (),
	count: () -> number,
}

local BAR = 8
local EDGE = 8 -- room for the selection frame and ready dots

-- How much bigger than its tiles a grid must be, so that nothing is cut off.
Grid.INSET = Vector2.new(EDGE * 2 + BAR, EDGE * 2)

-- Options: cell (Vector2, the tile size), gap, items, columns (default: as many
-- as fit), render(parent, item, index) -> the tile's root GuiObject.
function Grid.new(parent: Instance, props: Props.Props): Grid
	local cell: Vector2 = props.cell
	local gap: number = props.gap or 10
	local root = Instance.new("ScrollingFrame")
	root.Name = "Grid"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.ScrollBarThickness = BAR
	root.ScrollBarImageColor3 = Theme.tone("quiet").shine
	root.ScrollingDirection = Enum.ScrollingDirection.Y
	root.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	root.Selectable = false
	root.Size = UDim2.fromScale(1, 1)
	Props.apply(root, props, { "cell", "gap", "items", "columns", "render" })
	root.Parent = parent

	local items: { any } = props.items or {}
	local alive: { [number]: GuiObject } = {}
	local canvasHeight = 1
	local first = true
	local drawnSize = Vector2.zero

	-- Screen pixels per canvas pixel. The canvas is scaled with a UIScale.
	local function scale(): number
		return if canvasHeight > 0 then root.AbsoluteCanvasSize.Y / canvasHeight else 1
	end

	local function measure(): (number, number)
		local ratio = root.AbsoluteCanvasSize.Y / math.max(canvasHeight, 1)
		if ratio <= 0 then
			ratio = 1
		end
		local width = root.AbsoluteSize.X / ratio - EDGE * 2 - BAR
		local columns = props.columns or math.max(1, math.floor((width + gap) / (cell.X + gap)))
		return columns, root.AbsoluteSize.Y / ratio
	end

	local function draw()
		local columns, height = measure()
		local pitch = cell.Y + gap
		local top = root.CanvasPosition.Y / scale()
		local firstRow = math.max(0, math.floor((top - EDGE) / pitch) - 1)
		local lastRow = math.floor((top + height) / pitch) + 1
		local from, to = firstRow * columns + 1, math.min((lastRow + 1) * columns, #items)
		for index, tile in alive do
			if index < from or index > to then
				tile:Destroy()
				alive[index] = nil
			end
		end
		for index = from, to do
			if not alive[index] then
				local tile: GuiObject = props.render(root, items[index], index)
				local column, row = (index - 1) % columns, (index - 1) // columns
				tile.Position = UDim2.fromOffset(EDGE + column * (cell.X + gap), EDGE + row * pitch)
				tile.LayoutOrder = index
				alive[index] = tile
			end
		end
		if first and alive[1] then
			first = false
			Press.focus(alive[1])
		end
	end

	local function resize()
		drawnSize = root.AbsoluteSize
		-- The canvas must be known before `scale` means anything.
		root.CanvasSize = UDim2.fromOffset(0, canvasHeight)
		local columns = measure()
		local rows = math.ceil(#items / columns)
		canvasHeight = math.max(rows * (cell.Y + gap) - gap + EDGE * 2, 1)
		root.CanvasSize = UDim2.fromOffset(0, canvasHeight)
	end

	local function clear()
		for index, tile in alive do
			tile:Destroy()
			alive[index] = nil
		end
	end

	local grid: Grid = {
		root = root,
		set = function(list, keepPlace)
			items = list
			clear()
			if not keepPlace then
				root.CanvasPosition = Vector2.zero
			end
			resize()
			draw()
		end,
		refresh = function()
			clear()
			draw()
		end,
		scrollTo = function(index)
			local columns, height = measure()
			local row = (index - 1) // columns
			local y = EDGE + row * (cell.Y + gap) - (height - cell.Y) / 2
			root.CanvasPosition = Vector2.new(0, math.max(0, y) * scale())
		end,
		count = function()
			return #items
		end,
	}
	root:GetPropertyChangedSignal("CanvasPosition"):Connect(draw)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if root.AbsoluteSize == drawnSize then
			return
		end
		clear()
		resize()
		draw()
	end)
	resize()
	draw()
	return grid
end

return Grid
