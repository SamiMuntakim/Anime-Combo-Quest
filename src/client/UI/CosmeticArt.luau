--!strict
-- Still pictures for cosmetics: portrait frames and nameplates. What moves
-- (auras, trails, light) is in CosmeticFx. A cosmetic's data only names its
-- colours; CosmeticLooks says which small drawing goes with it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticLooks = require("./CosmeticLooks")
local Icons = require("../Battle/Icons")
local Label = require("./Label")
local Motion = require("./Motion")
local Paint = require("./Paint")
local Props = require("./Props")
local Theme = require("./Theme")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)

local CosmeticArt = {}

local WHITE = Color3.new(1, 1, 1)

-- A cosmetic's two colours. The second falls back to a lighter first.
function CosmeticArt.colors(cosmeticId: string?): (Color3?, Color3?)
	local def = if cosmeticId then Cosmetics.byId[cosmeticId] else nil
	if not def or not def.color then
		return nil, nil
	end
	local main = Theme.toColor(def.color)
	return main, if def.color2 then Theme.toColor(def.color2) else main:Lerp(WHITE, 0.5)
end

local MARGIN = 5 -- art pixels a frame may stick out over the portrait's box

local function stamp(canvas: Paint.Canvas, name: string, cx: number, cy: number, colors: { [string]: number })
	local rows = string.split(CosmeticLooks.STAMPS[name], "\n")
	local width = #rows[1]
	for y, row in rows do
		for x = 1, #row do
			local color = colors[string.lower(string.sub(row, x, x))]
			if color then
				Paint.set(canvas, cx - width // 2 + x - 1, cy - #rows // 2 + y - 1, color)
			end
		end
	end
end

-- The two middle rows of a frame's edge, for the patterned ones. `along` runs
-- with the edge, `depth` is 2 or 3 from the outside.
local function border(
	line: string,
	along: number,
	depth: number,
	diagonal: number,
	body: number,
	inner: number,
	dark: number
): number
	if line == "wave" then
		return if (along // 3 + depth) % 2 == 0 then inner else body
	elseif line == "brick" then
		return if (along + depth % 2 * 4) % 8 == 0 then dark elseif depth == 3 then body else inner
	elseif line == "zigzag" then
		return if along % 4 == (depth - 2) * 2 or along % 4 == 1 and depth == 2 then inner else dark
	elseif line == "candy" then
		return if diagonal % 8 < 4 then inner else body
	elseif line == "holes" then
		return if along % 5 < 2 then inner else dark
	elseif line == "vine" then
		return if along % 7 == 0 then inner elseif (along // 2 + depth) % 3 == 0 then dark else body
	end
	return body
end

local function framePicture(cosmeticId: string, side: number): Paint.Picture
	local main, second = CosmeticArt.colors(cosmeticId)
	local look: CosmeticLooks.FrameLook = CosmeticLooks.FRAMES[cosmeticId] or {}
	local size = side + MARGIN * 2
	return Paint.picture(`frame:{cosmeticId}:{side}`, size, size, function(canvas)
		local base = main or Theme.GOLD
		local accent = second or WHITE
		local ink = Paint.pack(Theme.INK)
		local light, body, dark =
			Paint.pack(base:Lerp(WHITE, 0.35)), Paint.pack(base), Paint.pack(base:Lerp(Theme.INK, 0.4))
		local inner = Paint.pack(accent)
		for y = 0, side - 1 do
			for x = 0, side - 1 do
				local depth = math.min(x, y, side - 1 - x, side - 1 - y)
				if depth > 5 then
					continue
				end
				local along = if y == depth or y == side - 1 - depth then x else y
				local color: number?
				if depth == 0 or depth == 5 then
					color = ink
				elseif depth == 1 then
					color = if y == 1 or x == 1 then light else dark
				elseif depth <= 3 then
					color = body
					if look.line == "check" and (x // 2 + y // 2) % 2 == 0 then
						color = inner
					elseif look.line == "dash" and depth == 2 and along % 6 < 3 then
						color = dark
					elseif look.line == "tube" then
						color = if depth == 2 then inner else ink
					elseif look.line then
						color = border(look.line :: string, along, depth, x + y, body, inner, dark)
					end
				else
					color = if look.line == "tube" then body else inner
				end
				Paint.set(canvas, x + MARGIN, y + MARGIN, color)
			end
		end
		local colors = { c = body, l = inner, w = Paint.pack(WHITE), k = ink }
		local far = MARGIN + side - 3
		if look.corner then
			for _, at in { { MARGIN + 2, MARGIN + 2 }, { far, MARGIN + 2 }, { MARGIN + 2, far }, { far, far } } do
				stamp(canvas, look.corner, at[1], at[2], colors)
			end
		end
		if look.top then
			stamp(canvas, look.top, size // 2, MARGIN + 1, colors)
		end
	end)
end

-- Draws a frame around whatever fills `parent`'s box of `size` canvas pixels.
-- It sits on top and may stick out a little. Without a frame it is a plain
-- gold edge.
function CosmeticArt.frame(parent: Instance, cosmeticId: string?, size: number): ImageLabel
	local id = if cosmeticId and Cosmetics.byId[cosmeticId] then cosmeticId else "none"
	local label = Icons.image(parent, {
		Name = "PortraitFrame",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size + MARGIN * 4, size + MARGIN * 4),
		ZIndex = 3,
	})
	local picture = framePicture(id, size // 2)
	if picture.content then
		label.ImageContent = picture.content
	end
	return label
end

-- Whether a plate's pattern covers this pixel.
local function patterned(pattern: string, x: number, y: number): boolean
	if pattern == "stripes" then
		return (x + y) % 8 < 3
	elseif pattern == "waves" then
		return (y + math.floor(math.sin(x / 3) * 1.5 + 0.5)) % 5 == 0
	elseif pattern == "stars" then
		local row = y // 5
		local dx, dy = (x + row * 6) % 12 - 5, y % 5 - 2
		return math.abs(dx) + math.abs(dy) <= 1
	elseif pattern == "bricks" then
		return y % 4 == 0 or (x + y // 4 % 2 * 4) % 8 == 0
	elseif pattern == "rain" then
		return (x + y // 2) % 5 == 0 and (y + x * 3) % 6 < 4
	end
	return (x // 3 + y // 3) % 2 == 0
end

local function platePicture(
	color: Color3,
	accent: Color3,
	w: number,
	h: number,
	solid: boolean,
	pattern: string?
): Paint.Picture
	return Paint.picture(`nameplate:{color:ToHex()}:{w}:{h}:{solid}:{pattern}`, w, h, function(canvas)
		local ink, edge = Paint.pack(Theme.INK), Paint.pack(if solid then accent else color)
		local steps = {}
		for i = 0, 4 do
			steps[i] =
				Paint.pack(if solid then color:Lerp(Theme.INK, i * 0.09) else color:Lerp(Theme.INK, 0.62 + i * 0.05))
		end
		for y = 0, h - 1 do
			local lean = (h - 1 - y) // 2
			local from, to = lean, w - 1 - (h - 1) // 2 + lean
			for x = from, to do
				local side = math.min(x - from, to - x, y, h - 1 - y)
				local paint = if side == 0 then ink elseif side == 1 then edge else steps[y * 5 // h]
				if side > 1 and pattern then
					if patterned(pattern :: string, x, y) then
						paint = steps[math.max(0, y * 5 // h - 2)]
					end
				elseif side > 1 and Paint.halftone(x + y // 2, y, ((x - from) / (to - from) - 0.5) * 0.8, 4) then
					paint = steps[math.max(0, y * 5 // h - 2)]
				end
				Paint.set(canvas, x, y, paint)
			end
		end
	end)
end

-- A title on its own nameplate. Options: height (default 26), width (default:
-- as long as the words need). Some have a pattern and a stamp in front of the
-- name. The VIP plate is solid gold with a passing shine.
function CosmeticArt.nameplate(parent: Instance, cosmeticId: string, props: Props.Props): Frame
	local def = Cosmetics.byId[cosmeticId]
	local main, second = CosmeticArt.colors(cosmeticId)
	local color, accent = main or Theme.GOLD, second or WHITE
	local vip = cosmeticId == "title_vip"
	local look: CosmeticLooks.PlateLook = CosmeticLooks.PLATES[cosmeticId] or {}
	local height: number = props.height or 26
	-- On a small tile the words need all the room there is.
	local small = props.width ~= nil and props.width < 4 * height
	local emblem = if small then nil else look.emblem
	local inset = if small then height / 2 - 4 else height / 2 + 2
	local crown = if vip or emblem then height - 2 else 0
	local width: number = props.width or math.ceil((#def.name * height * 0.42 + height + 14 + crown) / 2) * 2
	local root = Instance.new("Frame")
	root.Name = "Nameplate"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(width, height)
	Props.apply(root, props, { "height", "width" })
	local plate = Icons.image(root, { Name = "Plate", Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	Paint.apply(
		plate,
		platePicture(color, accent, width // 2, height // 2, vip, look.pattern),
		color:Lerp(Theme.INK, 0.6)
	)
	if emblem then
		local rows = string.split(CosmeticLooks.STAMPS[emblem], "\n")
		local w, h = #rows[1], #rows
		-- A stamp taller than its plate sticks out a little, like a badge.
		Icons.image(root, {
			Name = "Emblem",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, height, 0.5, 0),
			Size = UDim2.fromOffset(w * 2, h * 2),
			ZIndex = 2,
		}).ImageContent = Paint.picture(
			`emblem:{emblem}:{color:ToHex()}`,
			w,
			h,
			function(canvas)
				stamp(canvas, emblem, w // 2, h // 2, {
					c = Paint.pack(color),
					l = Paint.pack(color:Lerp(WHITE, 0.6)),
					k = Paint.pack(Theme.INK),
					w = 0xFFFFFFFF,
				})
			end
		).content or Content.none
	end
	if vip then
		Icons.image(root, {
			Name = "Crown",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, height / 2, 0.5, 0),
			Size = UDim2.fromOffset(18, 14),
			ZIndex = 2,
		}).ImageContent =
			Paint.picture("vip-crown", 9, 7, function(canvas)
				local gold =
					{ c = Paint.pack(Color3.fromRGB(214, 48, 66)), l = Paint.pack(Color3.fromRGB(255, 240, 160)) }
				stamp(canvas, "crown", 4, 3, { c = gold.c, l = gold.l, k = Paint.pack(Theme.INK), w = 0xFFFFFFFF })
			end).content
		-- Three slim bars slide across every few seconds.
		local shine = Instance.new("Frame")
		shine.Name = "Shine"
		shine.BackgroundColor3 = WHITE
		shine.BackgroundTransparency = 0.45
		shine.BorderSizePixel = 0
		shine.Size = UDim2.new(0, 6, 1, -8)
		shine.Position = UDim2.fromOffset(0, 4)
		shine.Visible = false
		shine.ZIndex = 1
		shine.Parent = root
		Motion.loop(root, function(t)
			local at = t % 3.2 / 0.7
			shine.Visible = at > 0 and at < 1
			shine.Position = UDim2.fromOffset(height / 2 + math.floor((width - height) * at / 2) * 2, 4)
		end)
	end
	Label.body(root, def.name, {
		Name = "Title",
		Position = UDim2.fromOffset(inset + crown, 0),
		Size = UDim2.new(1, -2 * inset - crown, 1, 0),
		TextSize = math.max(14, height - 10),
		TextColor3 = if vip then Color3.fromRGB(70, 32, 8) else color:Lerp(WHITE, 0.35),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 2,
		fit = true,
	})
	root.Parent = parent
	return root
end

return CosmeticArt
