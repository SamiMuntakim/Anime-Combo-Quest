--!strict
-- Works out where every GuiObject lands, in screen pixels, following Roblox's
-- rules for UDim2, anchors, UIScale, padding, lists, grids, scrolling frames,
-- automatic sizes and scaled text. Rotation doesn't move anything, as in Roblox.

local Instances = require("./Instances")
local TextLayout = require("./TextLayout")

type Box = Instances.Box
type Area = { x: number, y: number, w: number, h: number, scale: number }

export type Device = {
	w: number,
	h: number,
	inset: { left: number, top: number, right: number, bottom: number }, -- notch and home bar
	topbar: { x: number, y: number, w: number, h: number }, -- Roblox's own buttons, top left
}

local Layout = {}

local stateOf = Instances.state
local GUI: { [string]: boolean } = {
	Frame = true,
	TextLabel = true,
	TextButton = true,
	TextBox = true,
	ImageLabel = true,
	ImageButton = true,
	ScrollingFrame = true,
	CanvasGroup = true,
	ViewportFrame = true,
}
local TEXT: { [string]: boolean } = { TextLabel = true, TextButton = true, TextBox = true }
Layout.GUI = GUI
Layout.TEXT = TEXT

local function item(value: any): string
	return string.match(tostring(value), "(%w+)$") or ""
end
Layout.item = item

local function child(node: any, class: string): any
	for _, c in stateOf(node).children do
		if stateOf(c).class == class then
			return c
		end
	end
	return nil
end
Layout.child = child

local function guiChildren(node: any): { any }
	local out = {}
	for _, c in stateOf(node).children do
		if GUI[stateOf(c).class] then
			table.insert(out, c)
		end
	end
	return out
end

local function udim(value: any, whole: number, scale: number): number
	return value.Scale * whole + value.Offset * scale
end

-- What is shown: a text box shows its placeholder while empty.
function Layout.textOf(node: any): string
	if node.MaxVisibleGraphemes == 0 then
		return "" -- drawn letter by letter instead (Battle/PixelText)
	end
	local text = node.Text
	if text == "" and stateOf(node).class == "TextBox" then
		return node.PlaceholderText
	end
	return text
end

local function padding(node: any, w: number, h: number, scale: number): (number, number, number, number)
	local pad = child(node, "UIPadding")
	if not pad then
		return 0, 0, 0, 0
	end
	return udim(pad.PaddingLeft, w, scale),
		udim(pad.PaddingTop, h, scale),
		udim(pad.PaddingRight, w, scale),
		udim(pad.PaddingBottom, h, scale)
end

local function layText(node: any, box: Box, w: number, h: number, scale: number)
	local font = TextLayout.fontName(node.Font)
	local text, rich, lineHeight = Layout.textOf(node), node.RichText, node.LineHeight
	local wrapped = node.TextWrapped or node.TextScaled
	local size = node.TextSize * scale
	if node.TextScaled then
		local limit = child(node, "UITextSizeConstraint")
		local most = math.min(100, if limit then limit.MaxTextSize else 100) * scale
		local least = (if limit then limit.MinTextSize else 1) * scale
		size = most
		while size > least do
			local laid = TextLayout.lay(text, font, size, w, rich, lineHeight)
			local longest = 0
			for word in string.gmatch(text, "%S+") do
				longest = math.max(longest, TextLayout.lay(word, font, size, nil, rich and false, 1).width)
			end
			if laid.height <= h + 0.01 and laid.width <= w + 0.01 and (rich or longest <= w + 0.01) then
				break
			end
			size -= 1 * scale
		end
		size = math.max(size, least)
	end
	local laid = TextLayout.lay(text, font, size, if wrapped then w else nil, rich, lineHeight)
	box.textSize, box.lines, box.textW, box.textH = size, laid.lines :: any, laid.width, laid.height
end

local place: (node: any, x: number, y: number, w: number, h: number, scale: number) -> ()

-- Final size of a node in `area`, before layouts move it.
local function sizeOf(node: any, area: Area): (number, number, number)
	local own = child(node, "UIScale")
	local ownScale = if own then own.Scale else 1
	local size = node.Size
	local w = udim(size.X, area.w, area.scale) * ownScale
	local h = udim(size.Y, area.h, area.scale) * ownScale
	local scale = area.scale * ownScale

	local auto = item(node.AutomaticSize)
	if auto ~= "None" then
		local autoX, autoY = auto == "X" or auto == "XY", auto == "Y" or auto == "XY"
		local needW, needH = 0, 0
		local left, top, right, bottom = padding(node, w, h, scale)
		if TEXT[stateOf(node).class] then
			local probe: any = {}
			local room = if autoX then 1e6 else w - left - right
			layText(node, probe, room, 1e6, scale)
			needW, needH = probe.textW + left + right, probe.textH + top + bottom
		end
		-- Lay the children out once at the size known so far and see how far they reach.
		place(node, 0, 0, w, h, scale)
		local box = stateOf(node).box :: Box
		needW = math.max(needW, (box.contentW or 0) + left + right)
		needH = math.max(needH, (box.contentH or 0) + top + bottom)
		if autoX then
			w = math.max(w, needW)
		end
		if autoY then
			h = math.max(h, needH)
		end
	end

	local aspect = child(node, "UIAspectRatioConstraint")
	if aspect then
		local ratio = aspect.AspectRatio
		if w / h > ratio then
			w = h * ratio
		else
			h = w / ratio
		end
	end
	local limit = child(node, "UISizeConstraint")
	if limit then
		w = math.clamp(w, limit.MinSize.X * scale, limit.MaxSize.X * scale)
		h = math.clamp(h, limit.MinSize.Y * scale, limit.MaxSize.Y * scale)
	end
	return w, h, scale
end

local ALONG: { [string]: number } = { Left = 0, Center = 0.5, Right = 1, Top = 0, Bottom = 1 }

local function sorted(node: any, layout: any): { any }
	local list = {}
	for i, c in guiChildren(node) do
		if c.Visible then
			table.insert(list, { node = c, index = i })
		end
	end
	local byName = item(layout.SortOrder) == "Name"
	table.sort(list, function(a: any, b: any): boolean
		local ka, kb = a.node.LayoutOrder, b.node.LayoutOrder
		if byName then
			ka, kb = a.node.Name, b.node.Name
		end
		if ka == kb then
			return a.index < b.index
		end
		return ka < kb
	end)
	return list
end

type Placed = { node: any, x: number, y: number, w: number, h: number, scale: number }

local function runList(layout: any, node: any, area: Area): ({ Placed }, number, number)
	for _, flex in { "HorizontalFlex", "VerticalFlex" } do
		assert(item(layout[flex]) == "None", `the preview doesn't support {flex}`)
	end
	local across = item(layout.FillDirection) == "Horizontal"
	local gap = udim(layout.Padding, if across then area.w else area.h, area.scale)
	local alongX, alongY = ALONG[item(layout.HorizontalAlignment)], ALONG[item(layout.VerticalAlignment)]
	local limit = if across then area.w else area.h

	local rows: { { items: { Placed }, main: number, cross: number } } = {}
	for _, entry in sorted(node, layout) do
		local w, h, scale = sizeOf(entry.node, area)
		local main, cross = if across then w else h, if across then h else w
		local row = rows[#rows]
		if not row or (layout.Wraps and #row.items > 0 and row.main + gap + main > limit + 0.01) then
			row = { items = {}, main = 0, cross = 0 }
			table.insert(rows, row)
		end
		row.main += main + (if #row.items > 0 then gap else 0)
		row.cross = math.max(row.cross, cross)
		table.insert(row.items, { node = entry.node, x = 0, y = 0, w = w, h = h, scale = scale })
	end

	local totalMain, totalCross = 0, gap * math.max(#rows - 1, 0)
	for _, row in rows do
		totalMain = math.max(totalMain, row.main)
		totalCross += row.cross
	end
	local out = {}
	local alignMain, alignCross = if across then alongX else alongY, if across then alongY else alongX
	local crossAt = ((if across then area.h else area.w) - totalCross) * alignCross
	for _, row in rows do
		local at = (limit - row.main) * alignMain
		for _, placed in row.items do
			local main, cross = if across then placed.w else placed.h, if across then placed.h else placed.w
			local offset = crossAt + (row.cross - cross) * alignCross
			placed.x = area.x + (if across then at else offset)
			placed.y = area.y + (if across then offset else at)
			at += main + gap
			table.insert(out, placed)
		end
		crossAt += row.cross + gap
	end
	return out, if across then totalMain else totalCross, if across then totalCross else totalMain
end

local function runGrid(layout: any, node: any, area: Area): ({ Placed }, number, number)
	local across = item(layout.FillDirection) == "Horizontal"
	local cellW, cellH = udim(layout.CellSize.X, area.w, area.scale), udim(layout.CellSize.Y, area.h, area.scale)
	local gapX, gapY = udim(layout.CellPadding.X, area.w, area.scale), udim(layout.CellPadding.Y, area.h, area.scale)
	local list = sorted(node, layout)
	local fits = if across
		then math.floor((area.w + gapX + 0.01) / (cellW + gapX))
		else math.floor((area.h + gapY + 0.01) / (cellH + gapY))
	local perLine = math.max(1, fits)
	if layout.FillDirectionMaxCells > 0 then
		perLine = math.min(perLine, layout.FillDirectionMaxCells)
	end
	local lines = math.ceil(#list / perLine)
	local longest = math.min(#list, perLine)
	local columns, rows = if across then longest else lines, if across then lines else longest
	local w, h = math.max(columns * (cellW + gapX) - gapX, 0), math.max(rows * (cellH + gapY) - gapY, 0)
	local left = area.x + (area.w - w) * ALONG[item(layout.HorizontalAlignment)]
	local top = area.y + (area.h - h) * ALONG[item(layout.VerticalAlignment)]
	local out = {}
	for i, entry in list do
		local line, slot = (i - 1) // perLine, (i - 1) % perLine
		local column, row = if across then slot else line, if across then line else slot
		local own = child(entry.node, "UIScale")
		local ownScale = if own then own.Scale else 1
		table.insert(out, {
			node = entry.node,
			x = left + column * (cellW + gapX),
			y = top + row * (cellH + gapY),
			w = cellW * ownScale,
			h = cellH * ownScale,
			scale = area.scale * ownScale,
		})
	end
	return out, w, h
end

function place(node: any, x: number, y: number, w: number, h: number, scale: number)
	local s = stateOf(node)
	local box: Box = { x = x, y = y, w = w, h = h, scale = scale }
	s.box = box
	local left, top, right, bottom = padding(node, w, h, scale)
	local area: Area = { x = x + left, y = y + top, w = w - left - right, h = h - top - bottom, scale = scale }
	if TEXT[s.class] then
		layText(node, box, area.w, area.h, scale)
	end

	local scrolls = s.class == "ScrollingFrame"
	if scrolls then
		area.w = math.max(area.w, udim(node.CanvasSize.X, w, scale) - left - right)
		area.h = math.max(area.h, udim(node.CanvasSize.Y, h, scale) - top - bottom)
	end

	local function run(shiftX: number, shiftY: number): (number, number)
		local inner: Area = { x = area.x - shiftX, y = area.y - shiftY, w = area.w, h = area.h, scale = scale }
		local list, grid = child(node, "UIListLayout"), child(node, "UIGridLayout")
		if list or grid then
			local layout = list or grid
			local placed, contentW, contentH
			if list then
				placed, contentW, contentH = runList(list, node, inner)
			else
				placed, contentW, contentH = runGrid(grid, node, inner)
			end
			stateOf(layout).box =
				{ x = inner.x, y = inner.y, w = 0, h = 0, scale = scale, contentW = contentW, contentH = contentH }
			for _, item in placed do
				place(item.node, item.x, item.y, item.w, item.h, item.scale)
			end
			return contentW, contentH
		end
		local reachX, reachY = 0, 0
		for _, c in guiChildren(node) do
			local cw, ch, cScale = sizeOf(c, inner)
			local position, anchor = c.Position, c.AnchorPoint
			local cx = inner.x + udim(position.X, inner.w, scale) - anchor.X * cw
			local cy = inner.y + udim(position.Y, inner.h, scale) - anchor.Y * ch
			place(c, cx, cy, cw, ch, cScale)
			if c.Visible then
				reachX = math.max(reachX, cx + cw - inner.x)
				reachY = math.max(reachY, cy + ch - inner.y)
			end
		end
		return reachX, reachY
	end

	if not scrolls then
		box.contentW, box.contentH = run(0, 0)
		return
	end
	local contentW, contentH = run(0, 0)
	local auto = item(node.AutomaticCanvasSize)
	local canvasW = udim(node.CanvasSize.X, w, scale)
	local canvasH = udim(node.CanvasSize.Y, h, scale)
	if auto == "X" or auto == "XY" then
		canvasW = math.max(canvasW, contentW + left + right)
	end
	if auto == "Y" or auto == "XY" then
		canvasH = math.max(canvasH, contentH + top + bottom)
	end
	box.canvasW, box.canvasH = math.max(canvasW, w), math.max(canvasH, h)
	local at = node.CanvasPosition
	local shiftX = math.clamp(at.X, 0, math.max(canvasW - w, 0))
	local shiftY = math.clamp(at.Y, 0, math.max(canvasH - h, 0))
	if shiftX > 0 or shiftY > 0 then
		run(shiftX, shiftY)
	end
	-- An automatic size never measures through a scrolling frame.
	box.contentW, box.contentH = 0, 0
end

function Layout.screen(gui: any, device: Device)
	local insets = item(gui.ScreenInsets)
	if gui.IgnoreGuiInset and insets == "CoreUISafeInsets" then
		insets = "DeviceSafeInsets"
	end
	local x, y, w, h = 0, 0, device.w, device.h
	if insets ~= "None" then
		local i = device.inset
		x, y, w, h = i.left, i.top, device.w - i.left - i.right, device.h - i.top - i.bottom
		if insets ~= "DeviceSafeInsets" then
			local bar = device.topbar.y + device.topbar.h
			y, h = math.max(y, bar), device.h - math.max(y, bar) - i.bottom
		end
	end
	stateOf(gui).box = { x = x, y = y, w = w, h = h, scale = 1 }
	local area: Area = { x = x, y = y, w = w, h = h, scale = 1 }
	for _, c in guiChildren(gui) do
		local cw, ch, scale = sizeOf(c, area)
		local position, anchor = c.Position, c.AnchorPoint
		place(c, x + udim(position.X, w, 1) - anchor.X * cw, y + udim(position.Y, h, 1) - anchor.Y * ch, cw, ch, scale)
	end
end

return Layout
