--!strict
-- Turns a laid-out instance tree into HTML that a browser draws the way Roblox
-- would: same boxes, strokes, gradients, pixel images and text.

local process = require("@lune/process")

local FontMetrics = require("./FontMetrics")
local Instances = require("./Instances")
local Layout = require("./Layout")
local Png = require("./Png")
local TextLayout = require("./TextLayout")

-- On Windows set FONTS (…/Roblox/Versions/<version>/content/fonts/) and CHROME (chrome.exe).
local FONTS = process.env.FONTS or "/Applications/RobloxStudio.app/Contents/Resources/content/fonts/"
local SLASH = if string.sub(FONTS, 1, 1) == "/" then "" else "/"

local Html = {}

local stateOf, item, child = Instances.state, Layout.item, Layout.child

local function n(value: number): string
	return string.format("%.3f", value)
end

local function rgba(color: any, alpha: number): string
	return string.format(
		"rgba(%d,%d,%d,%.3f)",
		math.round(color.R * 255),
		math.round(color.G * 255),
		math.round(color.B * 255),
		alpha
	)
end

local function mix(points: { any }, at: number): any
	local before = points[1]
	for _, point in points do
		if point.Time >= at then
			if point.Time == before.Time then
				return point.Value
			end
			local a = (at - before.Time) / (point.Time - before.Time)
			return if type(point.Value) == "number"
				then before.Value + (point.Value - before.Value) * a
				else before.Value:Lerp(point.Value, a)
		end
		before = point
	end
	return before.Value
end

-- A UIGradient multiplies the colour and opacity of what it is on.
local function gradientCss(gradient: any, color: any, alpha: number): string
	local colors, fades = gradient.Color.Keypoints, gradient.Transparency.Keypoints
	local times: { number } = {}
	for _, list in { colors, fades } do
		for _, point in list do
			if not table.find(times, point.Time) then
				table.insert(times, point.Time)
			end
		end
	end
	table.sort(times)
	local rotation = math.rad(gradient.Rotation)
	local shift = gradient.Offset.X * math.cos(rotation) + gradient.Offset.Y * math.sin(rotation)
	local stops = {}
	for _, at in times do
		local tint = mix(colors, at)
		local value = { R = color.R * tint.R, G = color.G * tint.G, B = color.B * tint.B }
		table.insert(stops, `{rgba(value, alpha * (1 - mix(fades, at)))} {n((at + shift) * 100)}%`)
	end
	return `linear-gradient({n(90 + gradient.Rotation)}deg,{table.concat(stops, ",")})`
end

local function escape(text: string): string
	return (string.gsub(text, "[&<>]", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;" }))
end

type Pixels = { width: number, height: number, data: buffer }
local images: { [string]: string } = {}
local ids: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
local idCount = 0

-- The part of a sheet a label shows, tinted, as a data URI. Negative sizes mirror.
local function crop(source: Pixels, x: number, y: number, w: number, h: number, tint: any): string
	if not ids[source] then
		idCount += 1
		ids[source] = idCount
	end
	local key = `{ids[source]}:{x}:{y}:{w}:{h}:{tint:ToHex()}`
	if images[key] then
		return images[key]
	end
	local width, height = math.floor(math.abs(w)), math.floor(math.abs(h))
	local out = buffer.create(width * height * 4)
	local left, top = if w < 0 then x + w else x, if h < 0 then y + h else y
	local r, g, b = tint.R, tint.G, tint.B
	for row = 0, height - 1 do
		local sy = math.floor(top) + (if h < 0 then height - 1 - row else row)
		if sy >= 0 and sy < source.height then
			for column = 0, width - 1 do
				local sx = math.floor(left) + (if w < 0 then width - 1 - column else column)
				if sx >= 0 and sx < source.width then
					local from, to = (sy * source.width + sx) * 4, (row * width + column) * 4
					buffer.writeu8(out, to, math.round(buffer.readu8(source.data, from) * r))
					buffer.writeu8(out, to + 1, math.round(buffer.readu8(source.data, from + 1) * g))
					buffer.writeu8(out, to + 2, math.round(buffer.readu8(source.data, from + 2) * b))
					buffer.writeu8(out, to + 3, buffer.readu8(source.data, from + 3))
				end
			end
		end
	end
	images[key] = "data:image/png;base64," .. Png.base64(Png.encode(width, height, out))
	return images[key]
end

local function imageCss(node: any, box: Instances.Box): string?
	local content = node.ImageContent
	local object = type(content) == "table" and content.object
	if not object or node.ImageTransparency >= 1 then
		return nil
	end
	local source: Pixels = stateOf(object).pixels
	local offset, size = node.ImageRectOffset, node.ImageRectSize
	local x, y, w, h = offset.X, offset.Y, size.X, size.Y
	if w == 0 or h == 0 then
		x, y, w, h = 0, 0, source.width, source.height
	end
	local uri = crop(source, x, y, w, h, node.ImageColor3)
	local css = `opacity:{n(1 - node.ImageTransparency)};`
	if item(node.ResampleMode) == "Pixelated" then
		css ..= "image-rendering:pixelated;"
	end
	local kind = item(node.ScaleType)
	if kind == "Slice" then
		local center, scale = node.SliceCenter, node.SliceScale * box.scale
		local top, right = center.Min.Y, math.abs(w) - center.Max.X
		local bottom, left = math.abs(h) - center.Max.Y, center.Min.X
		return css
			.. `border-style:solid;box-sizing:border-box;border-width:{n(top * scale)}px {n(right * scale)}px {n(
				bottom * scale
			)}px {n(left * scale)}px;border-image:url({uri}) {top} {right} {bottom} {left} fill stretch;`
	end
	css ..= `background-image:url({uri});`
	if kind == "Tile" then
		assert(size.X == 0, "ScaleType.Tile ignores ImageRect in Roblox: give the pattern its own image")
		local tile = node.TileSize
		local tw = tile.X.Scale * box.w + tile.X.Offset * box.scale
		local th = tile.Y.Scale * box.h + tile.Y.Offset * box.scale
		return css .. `background-size:{n(tw)}px {n(th)}px;`
	elseif kind == "Fit" or kind == "Crop" then
		return css
			.. `background-size:{if kind == "Fit" then "contain" else "cover"};background-position:center;background-repeat:no-repeat;`
	end
	return css .. "background-size:100% 100%;"
end

-- The first `count` letters of `text`, and the rest.
local function cut(text: string, count: number): (string, string)
	local at = if count <= 0 then 1 elseif count >= (utf8.len(text) or #text) then nil else utf8.offset(text, count + 1)
	return if at then string.sub(text, 1, at - 1) else text, if at then string.sub(text, at) else ""
end

-- `shown`: how many letters are visible (MaxVisibleGraphemes); the others keep their place.
local function lineHtml(line: TextLayout.Line, font: string, scale: number, plain: boolean, shown: number): string
	local parts = {}
	for _, run in line.runs do
		local css = ""
		if run.color and not plain then
			css ..= `color:{run.color};`
		end
		if run.size then
			css ..= `font-size:{n(run.size * scale / FontMetrics[font].line)}px;`
		end
		if run.bold then
			css ..= "font-weight:700;"
		end
		if run.italic then
			css ..= "font-style:italic;"
		end
		if run.underlined and not plain then
			css ..= "text-decoration:underline;"
		end
		local seen, hidden = cut(run.text, shown)
		shown -= utf8.len(run.text) or #run.text
		local html = escape(seen)
		if hidden ~= "" then
			html ..= `<span style="visibility:hidden">{escape(hidden)}</span>`
		end
		table.insert(parts, if css == "" then html else `<span style="{css}">{html}</span>`)
	end
	return table.concat(parts)
end

local function textHtml(node: any, box: Instances.Box, out: { string })
	local text = Layout.textOf(node)
	local alpha = 1 - node.TextTransparency
	if text == "" or (alpha <= 0 and node.TextStrokeTransparency >= 1) then
		return
	end
	local font = TextLayout.fontOf(node)
	local size = box.textSize :: number
	local lines = box.lines :: { TextLayout.Line }
	local pitch = (box.textH :: number) / #lines
	local pad = child(node, "UIPadding")
	local left, top, w, h = 0, 0, box.w, box.h
	if pad then
		left = pad.PaddingLeft.Scale * box.w + pad.PaddingLeft.Offset * box.scale
		top = pad.PaddingTop.Scale * box.h + pad.PaddingTop.Offset * box.scale
		w -= left + pad.PaddingRight.Scale * box.w + pad.PaddingRight.Offset * box.scale
		h -= top + pad.PaddingBottom.Scale * box.h + pad.PaddingBottom.Offset * box.scale
	end
	local alignX, alignY = item(node.TextXAlignment), item(node.TextYAlignment)
	local y = top + (h - (box.textH :: number)) * (if alignY == "Top" then 0 elseif alignY == "Bottom" then 1 else 0.5)
	local color = if text ~= node.Text and stateOf(node).class == "TextBox"
		then node.PlaceholderColor3
		else node.TextColor3

	local stroke: any = nil
	for _, c in stateOf(node).children do
		if stateOf(c).class == "UIStroke" and item(c.ApplyStrokeMode) == "Contextual" and c.Enabled then
			stroke = c
		end
	end
	local gradient = child(node, "UIGradient")
	local clip = if item(node.TextTruncate) == "AtEnd" then "overflow:hidden;text-overflow:ellipsis;" else ""
	local base = `position:absolute;white-space:pre;left:{n(left)}px;width:{n(w)}px;height:{n(pitch)}px;line-height:{n(
		pitch
	)}px;font-family:'{font}';font-size:{n(size / FontMetrics[font].line)}px;text-align:{string.lower(alignX)};{clip}`

	local function draw(css: string, plain: boolean)
		local shown = if node.MaxVisibleGraphemes < 0 then math.huge else node.MaxVisibleGraphemes
		for i, line in lines do
			-- Centre wide lines by hand: CSS pushes overflowing text to the right.
			local shift = ""
			if line.width > w and clip == "" then
				local over = line.width - w
				local dx = if alignX == "Left" then 0 elseif alignX == "Right" then -over else -over / 2
				shift = `text-align:left;margin-left:{n(dx)}px;`
			end
			table.insert(
				out,
				`<div style="{base}top:{n(y + (i - 1) * pitch)}px;{shift}{css}">{lineHtml(
					line,
					font,
					box.scale,
					plain,
					shown
				)}</div>`
			)
			for _, run in line.runs do
				shown -= utf8.len(run.text) or #run.text
			end
			shown -= 1 -- the space where the line broke
		end
	end
	if node.TextStrokeTransparency < 1 then
		local shade = rgba(node.TextStrokeColor3, (1 - node.TextStrokeTransparency) * math.max(alpha, 0))
		local shadows = {}
		for dx = -1, 1 do
			for dy = -1, 1 do
				if dx ~= 0 or dy ~= 0 then
					table.insert(shadows, `{dx}px {dy}px 0 {shade}`)
				end
			end
		end
		draw(`color:transparent;text-shadow:{table.concat(shadows, ",")};`, true)
	end
	if stroke then
		local paint = rgba(stroke.Color, 1 - stroke.Transparency)
		draw(`color:{paint};-webkit-text-stroke:{n(stroke.Thickness * 2)}px {paint};`, true)
	end
	if gradient then
		draw(`background:{gradientCss(gradient, color, alpha)};-webkit-background-clip:text;color:transparent;`, true)
	else
		draw(`color:{rgba(color, alpha)};`, false)
	end
end

local function drawNode(node: any, parent: Instances.Box, out: { string })
	local s = stateOf(node)
	local box = s.box
	if not node.Visible or not box then
		return
	end
	local css = `left:{n(box.x - parent.x)}px;top:{n(box.y - parent.y)}px;width:{n(box.w)}px;height:{n(box.h)}px;`
	if node.Rotation ~= 0 then
		css ..= `transform:rotate({n(node.Rotation)}deg);`
	end
	if node.ClipsDescendants or s.class == "ScrollingFrame" then
		css ..= "overflow:hidden;"
	end
	if s.class == "CanvasGroup" then
		css ..= `opacity:{n(1 - node.GroupTransparency)};overflow:hidden;`
	end
	local gradient = child(node, "UIGradient")
	local alpha = 1 - node.BackgroundTransparency
	if alpha > 0 then
		if gradient and not Layout.TEXT[s.class] then
			css ..= `background:{gradientCss(gradient, node.BackgroundColor3, alpha)};`
		else
			css ..= `background:{rgba(node.BackgroundColor3, alpha)};`
		end
	end
	local corner = child(node, "UICorner")
	if corner then
		local radius = corner.CornerRadius.Scale * math.min(box.w, box.h) + corner.CornerRadius.Offset * box.scale
		css ..= `border-radius:{n(math.min(radius, box.w / 2, box.h / 2))}px;`
	end
	local shadows = {}
	if node.BorderSizePixel > 0 and alpha > 0 then
		table.insert(shadows, `0 0 0 {node.BorderSizePixel}px {rgba(node.BorderColor3, alpha)}`)
	end
	for _, c in s.children do
		if
			stateOf(c).class == "UIStroke"
			and c.Enabled
			and (item(c.ApplyStrokeMode) == "Border" or not Layout.TEXT[s.class])
		then
			table.insert(shadows, `0 0 0 {n(c.Thickness)}px {rgba(c.Color, 1 - c.Transparency)}`)
		end
	end
	if #shadows > 0 then
		css ..= `box-shadow:{table.concat(shadows, ",")};`
	end
	table.insert(out, `<div title="{escape(node.Name)}" style="{css}">`)
	if s.class == "ImageLabel" or s.class == "ImageButton" then
		local picture = imageCss(node, box)
		if picture then
			table.insert(out, `<div style="width:100%;height:100%;{picture}"></div>`)
		end
	end
	if Layout.TEXT[s.class] then
		textHtml(node, box, out)
	end

	local children = {}
	for i, c in s.children do
		if Layout.GUI[stateOf(c).class] then
			table.insert(children, { node = c, z = c.ZIndex, index = i })
		end
	end
	table.sort(children, function(a, b)
		return if a.z == b.z then a.index < b.index else a.z < b.z
	end)
	for _, entry in children do
		drawNode(entry.node, box, out)
	end

	if s.class == "ScrollingFrame" and node.ScrollBarThickness > 0 and (box.canvasH or 0) > box.h + 0.5 then
		local thick = node.ScrollBarThickness
		local length = math.max(box.h * box.h / (box.canvasH :: number), 16)
		local travel = node.CanvasPosition.Y / ((box.canvasH :: number) - box.h)
		table.insert(
			out,
			`<div style="right:0;top:{n(travel * (box.h - length))}px;width:{thick}px;height:{n(length)}px;background:{rgba(
				node.ScrollBarImageColor3,
				1 - node.ScrollBarImageTransparency
			)}"></div>`
		)
	end
	table.insert(out, "</div>")
end

-- `gui` is the PlayerGui. Roblox's own top-left button and the notch are drawn
-- on top, so overlaps show.
function Html.page(gui: any, device: Layout.Device): string
	local faces = {}
	for name, metrics in FontMetrics do
		-- Studio has no file of a Creator Store font, so that comes from the web.
		local url = if metrics.asset then metrics.file else `file://{SLASH}{FONTS}{metrics.file}`
		table.insert(faces, `@font-face\{font-family:'{name}';src:url('{url}'),local('Arial');}`)
	end
	local out = {
		`<!doctype html><meta charset="utf-8"><style>{table.concat(faces)}html,body\{margin:0;background:#000;overflow:hidden}div\{position:absolute;box-sizing:border-box}</style>`,
		`<div style="left:0;top:0;width:{device.w}px;height:{device.h}px;overflow:hidden">`,
	}
	local screens = {}
	for _, screen in gui:GetChildren() do
		if screen:IsA("ScreenGui") and screen.Enabled then
			table.insert(screens, screen)
		end
	end
	table.sort(screens, function(a: any, b: any): boolean
		return a.DisplayOrder < b.DisplayOrder
	end)
	for _, screen in screens do
		assert(item(screen.ZIndexBehavior) == "Sibling", `{screen.Name} must use ZIndexBehavior.Sibling`)
		local box = stateOf(screen).box :: Instances.Box
		table.insert(out, `<div style="left:{n(box.x)}px;top:{n(box.y)}px;width:{n(box.w)}px;height:{n(box.h)}px">`)
		local children = {}
		for i, c in stateOf(screen).children do
			if Layout.GUI[stateOf(c).class] then
				table.insert(children, { node = c, z = c.ZIndex, index = i })
			end
		end
		table.sort(children, function(a, b)
			return if a.z == b.z then a.index < b.index else a.z < b.z
		end)
		for _, entry in children do
			drawNode(entry.node, box, out)
		end
		table.insert(out, "</div>")
	end
	local bar = device.topbar
	table.insert(
		out,
		`<div style="left:{bar.x}px;top:{bar.y}px;width:{bar.w}px;height:{bar.h}px;border-radius:99px;background:rgba(18,18,21,.6);border:2px solid rgba(255,255,255,.35)"></div>`
	)
	if device.inset.left > 0 then
		table.insert(
			out,
			`<div style="left:11px;top:{device.h / 2 - 62}px;width:36px;height:124px;border-radius:18px;background:#000"></div><div style="left:50%;margin-left:-90px;bottom:7px;width:180px;height:5px;border-radius:3px;background:#fff"></div>`
		)
	end
	table.insert(out, "</div>")
	return table.concat(out, "\n")
end

return Html
