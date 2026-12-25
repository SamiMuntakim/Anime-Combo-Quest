--!strict
-- The picture behind a banner: a portal, stone steps, and the banner's Legendary
-- and Mythic units taking turns in the middle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleSprites = require("../../Battle/Sprites")
local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local Paint = require("../../UI/Paint")

local Banners = require(ReplicatedStorage.Shared.Data.Banners)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Altar = {}

local W, H = 340, 184 -- art pixels
Altar.SIZE = Vector2.new(W * 2, H * 2)
local FLOOR = 146 -- art row the units stand on
local TURN = 6 -- seconds in the middle

local rgb = Color3.fromRGB
local pack = Paint.pack

-- The gate's colours: pink for summons with Gems, gold for the paid one.
type Look = {
	rim: { Color3 }, -- middle, light, dark
	light: { Color3 }, -- the swirl, from deep to its core
	crystal: { Color3 }, -- dark, middle, bright
	sparks: { Color3 },
}
local LOOKS: { [string]: Look } = {
	FREE_GEMS = {
		rim = { rgb(214, 74, 190), rgb(255, 176, 240), rgb(110, 26, 128) },
		light = { rgb(34, 10, 66), rgb(92, 26, 142), rgb(196, 72, 214), rgb(255, 190, 246) },
		crystal = { rgb(150, 44, 170), rgb(232, 96, 210), rgb(255, 214, 250) },
		sparks = { rgb(255, 214, 110), rgb(255, 226, 250) },
	},
	PAID_GEMS = {
		rim = { rgb(255, 176, 44), rgb(255, 240, 160), rgb(160, 74, 18) },
		light = { rgb(48, 12, 40), rgb(136, 40, 48), rgb(240, 132, 40), rgb(255, 244, 180) },
		crystal = { rgb(190, 92, 20), rgb(255, 190, 60), rgb(255, 250, 206) },
		sparks = { rgb(255, 250, 206), rgb(255, 196, 70) },
	},
}

local function crystal(canvas: Paint.Canvas, x: number, y: number, tall: number, look: Look)
	local ink, dark = pack(Theme.INK), pack(look.crystal[1])
	local mid, bright = pack(look.crystal[2]), pack(look.crystal[3])
	for row = -tall, tall do
		local half = math.floor((1 - math.abs(row) / (tall + 1)) * tall * 0.55 + 0.5)
		for dx = -half - 1, half + 1 do
			local color = if math.abs(dx) > half
				then ink
				elseif dx < -half * 0.3 then bright
				elseif dx < half * 0.4 then mid
				else dark
			Paint.set(canvas, x + dx, y + row, color)
		end
	end
end

local function paint(canvas: Paint.Canvas, look: Look)
	local cx, cy, radius = W // 2, 76, 72
	local ink = pack(Theme.INK)
	local rim, rimLight, rimDark = pack(look.rim[1]), pack(look.rim[2]), pack(look.rim[3])
	local deep, mid, hot, core = pack(look.light[1]), pack(look.light[2]), pack(look.light[3]), pack(look.light[4])
	for y = 0, cy + radius do
		for x = cx - radius - 12, cx + radius + 12 do
			local dx, dy = x - cx + 0.5, y - cy + 0.5
			local d = math.sqrt(dx * dx + dy * dy)
			local turn = math.atan2(dy, dx) / (math.pi * 2)
			if d > radius + 10 then
				continue
			elseif d > radius then
				-- Light leaking out of the ring, in dots.
				if Paint.halftone(x, y, (1 - (d - radius) / 10) * 0.8, 5) then
					Paint.set(canvas, x, y, rim)
				end
			elseif d > radius - 1.4 or (d > radius - 9 and d < radius - 7.6) then
				Paint.set(canvas, x, y, ink)
			elseif d > radius - 9 then
				local rune = math.floor(turn * 48) % 4 == 0 and d < radius - 3 and d > radius - 6
				Paint.set(canvas, x, y, if rune then core elseif dy + dx < 0 then rimLight else rimDark)
				if not rune and d < radius - 3 then
					Paint.set(canvas, x, y, rim)
				end
			else
				-- Three arms of light turning into the middle.
				local arm = (turn * 3 + d / 34) % 1
				local near = 1 - d / (radius - 9)
				local level = near * 1.5 + (if arm < 0.42 then 0.42 - arm else 0) * 1.7
				local color = deep
				if level > 1.35 or (level > 1.1 and Paint.dither(x, y, (level - 1.1) * 4)) then
					color = core
				elseif level > 0.85 or (level > 0.6 and Paint.dither(x, y, (level - 0.6) * 4)) then
					color = hot
				elseif level > 0.35 or (level > 0.12 and Paint.dither(x, y, (level - 0.12) * 4)) then
					color = mid
				end
				Paint.set(canvas, x, y, color)
			end
		end
	end

	-- Steps, each wider than the one above, with light on every edge.
	local y = FLOOR - 6
	for i, step in { { 104, 14 }, { 132, 12 }, { 160, 12 } } do
		local half, tall = step[1], step[2]
		local top, face = rgb(124, 74, 158), rgb(74, 40, 108)
		Paint.rect(canvas, cx - half, y, half * 2, tall, pack(face))
		Paint.rect(canvas, cx - half, y, half * 2, 2, rimLight)
		Paint.rect(canvas, cx - half, y + 2, half * 2, if i == 1 then 5 else 3, pack(top))
		for block = -6, 6 do
			local x = cx + math.floor((block + (i % 2) * 0.5) * 30)
			if math.abs(x - cx) < half - 3 then
				Paint.rect(canvas, x, y + 6, 1, tall - 6, pack(rgb(48, 24, 78)))
			end
		end
		Paint.rect(canvas, cx - half - 1, y - 1, half * 2 + 2, 1, ink)
		Paint.rect(canvas, cx - half - 1, y, 1, tall, ink)
		Paint.rect(canvas, cx + half, y, 1, tall, ink)
		y += tall
	end
	Paint.rect(canvas, cx - 161, y, 322, 1, ink)

	-- A pillar on each side carries a crystal.
	for side = -1, 1, 2 do
		local x = cx + side * 146
		Paint.rect(canvas, x - 10, 96, 20, 60, ink)
		Paint.rect(canvas, x - 9, 97, 18, 58, pack(rgb(86, 48, 120)))
		Paint.rect(canvas, x - 9, 97, 5, 58, pack(rgb(140, 88, 176)))
		Paint.rect(canvas, x - 13, 90, 26, 7, ink)
		Paint.rect(canvas, x - 12, 91, 24, 5, pack(rgb(160, 104, 196)))
		crystal(canvas, x, 70, 16, look)
		crystal(canvas, x - side * 8, 82, 7, look)
	end
end

-- Where they stand, middle first: across from the centre, down from the floor.
local SPOTS = {
	{ x = 0, y = 26, scale = 2, z = 6 },
	{ x = -128, y = 12, scale = 1.5, z = 4 },
	{ x = 132, y = 12, scale = 1.5, z = 4 },
	{ x = -222, y = 34, scale = 1, z = 5 },
	{ x = 226, y = 34, scale = 1, z = 5 },
}

-- Best first, featured before everything; only Legendary and Mythic units with
-- finished art.
local function cast(banner: Banners.Banner): { string }
	local out = {}
	for _, id in banner.units do
		local rarity = Units.byId[id].rarity
		if (rarity == "LEGENDARY" or rarity == "MYTHIC") and BattleSprites.has(id) then
			table.insert(out, id)
		end
	end
	local rank: { [string]: number } = { MYTHIC = 1, LEGENDARY = 2 }
	local order = table.clone(out)
	table.sort(out, function(a: string, b: string)
		if (a == banner.featured) ~= (b == banner.featured) then
			return a == banner.featured
		end
		local x, y = rank[Units.byId[a].rarity], rank[Units.byId[b].rarity]
		return if x == y then (table.find(order, a) :: number) < (table.find(order, b) :: number) else x < y
	end)
	return out
end

-- Draws the altar at `position` (its top left corner) in `parent`.
function Altar.new(parent: Instance, banner: Banners.Banner, position: UDim2): Frame
	local root = Kit.group(parent, {
		Name = "Altar",
		Position = position,
		Size = UDim2.fromOffset(Altar.SIZE.X, Altar.SIZE.Y),
	})
	local scene = Icons.image(root, { Name = "Scene", Size = UDim2.fromScale(1, 1), ZIndex = 1 })
	local look = LOOKS[banner.currency]
	local picture = Paint.picture("altar:" .. banner.currency, W, H, function(canvas)
		paint(canvas, look)
	end)
	if picture.content then
		scene.ImageContent = picture.content
	end
	-- Lights running round the ring.
	local sparks = {}
	for i = 1, 14 do
		local spark = Instance.new("Frame")
		spark.Name = "Light" .. i
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.BackgroundColor3 = look.sparks[i % 2 + 1]
		spark.BorderSizePixel = 0
		spark.Size = UDim2.fromOffset(if i % 3 == 0 then 8 else 6, if i % 3 == 0 then 8 else 6)
		spark.ZIndex = 2
		spark.Parent = root
		sparks[i] = spark
	end
	Kit.Motion.loop(scene, function(t)
		for i, spark in sparks do
			local angle = t * (0.35 + i % 3 * 0.1) + i / 14 * math.pi * 2
			local far = 128 + math.sin(t * 1.6 + i * 1.3) * 12
			local x, y = Altar.SIZE.X / 2 + math.cos(angle) * far, 152 + math.sin(angle) * far
			spark.Position = UDim2.fromOffset(math.floor(x / 2) * 2, math.floor(y / 2) * 2)
			spark.BackgroundTransparency = 0.25 + math.abs(math.sin(t * 2 + i)) * 0.5
		end
	end)

	local units = cast(banner)
	local group: Frame? = nil
	local first = 0
	local function show(moving: boolean)
		if group then
			group:Destroy()
			-- People stay on this screen for long, so it can't wait for the next one.
			BattleSprites.sweep(root:FindFirstAncestorWhichIsA("ScreenGui") or root)
		end
		local fresh = Kit.group(root, { Name = "Cast", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
		group = fresh
		for i, spot in SPOTS do
			if i > #units then
				break
			end
			local unitId = units[(first + i - 1) % #units + 1]
			BattleSprites.ready(unitId, false, root)
			Kit.figure(fresh, {
				unitId = unitId,
				scale = spot.scale,
				look = if spot.x > 0 then -1 else 1,
				Position = UDim2.fromOffset(Altar.SIZE.X / 2 + spot.x, FLOOR * 2 + spot.y),
				ZIndex = spot.z,
			})
		end
		local star = Units.byId[units[first % #units + 1]]
		local name = Kit.group(fresh, {
			Name = "Star",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(Altar.SIZE.X / 2, FLOOR * 2 + 34),
			Size = UDim2.fromOffset(320, 40),
			ZIndex = 9,
		})
		Kit.plate(name, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			text = string.upper(star.name),
			tone = star.rarity,
			width = math.max(220, #star.name * 14 + 72),
			height = 38,
			halftone = false,
		})
		if moving then
			Kit.Motion.slide(fresh, 26, 0, 0.3)
		end
	end
	show(false)
	-- Rotating units keep their turn count, so closing a window doesn't restart it.
	local shown = 0
	if #units > 1 then
		Kit.Motion.loop(root, function(t)
			local turn = t // TURN
			if turn ~= shown then
				shown = turn
				first = turn % #units
				show(true)
			end
		end)
	end
	return root
end

return Altar
