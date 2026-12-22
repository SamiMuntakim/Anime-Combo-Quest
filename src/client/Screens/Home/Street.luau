--!strict
-- Builds the still part of the plaza: the town behind it, the paving, trees and
-- lamps, and the stations with their signs. View scrolls it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticFx = require("../../UI/CosmeticFx")
local Kit = require("../../UI")
local Landmarks = require("../../UI/Scenes/Plaza/Landmarks")
local Paint = require("../../UI/Paint")
local Pen = require("../../UI/Scenes/Plaza/Pen")
local Ready = require("../../App/Ready")
local Screens = require("../../Screens")
local Town = require("../../UI/Scenes/Plaza/Town")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)

local Theme = Kit.Theme

local Street = {}

-- Canvas heights: the kerb, where buildings stand, and the feet on lane 0.
Street.KERB = 368
Street.BASE = 392
Street.FLOOR = 400

local EDGE = 160 -- what wide screens show past the canvas, on each side

type Prop = { art: string, x: number, base: number?, z: number? }

-- Around the stations, always there.
local PROPS: { Prop } = {
	{ art = "tree", x = 60, z = 2 },
	{ art = "tree", x = 552, z = 2 },
	{ art = "lamp", x = 536 },
	{ art = "planter", x = 934 },
	{ art = "lamp", x = 934, z = 2 },
	{ art = "lamp", x = 1230 },
	{ art = "tree", x = 1632, z = 2 },
	{ art = "tree", x = 2030, z = 2 },
	{ art = "lamp", x = 1630 },
	{ art = "lamp", x = 2028 },
	{ art = "bench", x = 2726 },
	{ art = "lamp", x = 2690, z = 2 },
	{ art = "tree", x = 2960, z = 2 },
	{ art = "lamp", x = 2996 },
	{ art = "lamp", x = 3450 },
	{ art = "tree", x = 3536, z = 2 },
}
-- What grows where a station isn't open.
local GARDEN: { Prop } = {
	{ art = "tree", x = -130, z = 2 },
	{ art = "bench", x = -118 },
	{ art = "fountain", x = 0 },
	{ art = "bench", x = 118 },
	{ art = "tree", x = 130, z = 2 },
}
local LANTERNS = { { 536, 934 }, { 1230, 1630 }, { 2690, 2996 }, { 2996, 3450 } }

type StationLook = { art: string, sign: number, tone: string } -- `sign`: over the base
local LOOKS: { [string]: StationLook } = {
	Auction = { art = "auction", sign = 224, tone = "teal" },
	Shop = { art = "shop", sign = 222, tone = "violet" },
	Quests = { art = "quests", sign = 206, tone = "blue" },
	Altar = { art = "altar", sign = 222, tone = "pink" },
	Gate = { art = "gate", sign = 230, tone = "gold" },
	Leaders = { art = "leaders", sign = 222, tone = "gold" },
	Arena = { art = "arena", sign = 230, tone = "blue" },
}

local function picture(parent: Instance, content: Paint.Picture, props: { [string]: any }): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Size = UDim2.fromOffset(content.width * 2, content.height * 2)
	for key, value in props do
		(label :: any)[key] = value
	end
	if content.content then
		label.ImageContent = content.content
	end
	label.Parent = parent
	return label
end

-- `length` canvas pixels of a strip, ending at height `bottom`.
function Street.strip(parent: Instance, strip: Town.Strip, bottom: number, length: number, z: number): Frame
	local root = Kit.group(parent, { Name = strip.key, Size = UDim2.fromOffset(2, 2), ZIndex = z })
	local wide = Town.WIDTH * 2
	for i = 0, math.ceil(length / wide) - 1 do
		picture(root, Town.picture(strip), {
			Name = "Part" .. i,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromOffset(i * wide - EDGE, bottom),
		})
	end
	return root
end

local function pool(parent: Instance, x: number, z: number)
	local w, h = 90, 14
	picture(
		parent,
		Paint.picture("lamp-pool", w, h, function(canvas)
			local warm = Pen.rgb(255, 196, 130)
			for y = 0, h - 1 do
				for at = 0, w - 1 do
					local dx, dy = (at - w / 2) / (w / 2), (y - h / 2) / (h / 2)
					local near = 1 - math.sqrt(dx * dx + dy * dy)
					if near > 0 and Paint.dither(at, y, near * 0.9) then
						Paint.set(canvas, at, y, warm)
					end
				end
			end
		end),
		{
			Name = "Light",
			AnchorPoint = Vector2.new(0.5, 0.5),
			ImageTransparency = 0.55,
			Position = UDim2.fromOffset(x, Street.BASE + 10),
			ZIndex = z,
		}
	)
end

local function prop(world: Frame, it: Prop, x: number)
	picture(world, Landmarks.picture(it.art), {
		Name = it.art,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(x, Street.BASE - (if it.z then 6 else 0)),
		ZIndex = it.z or 4,
	})
	if it.art == "lamp" then
		local head = Kit.group(world, {
			Name = "Glow",
			Position = UDim2.fromOffset(x, Street.BASE - 100),
			Size = UDim2.fromOffset(2, 2),
			ZIndex = it.z or 4,
		})
		CosmeticFx.glow(head, 130, Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 150, 90))
		pool(world, x, 3)
	end
end

local function lanterns(world: Frame, from: number, to: number)
	local w, h = (to - from) // 2, 44
	picture(
		world,
		Paint.picture(`lanterns:{w}`, w, h, function(canvas)
			local red, gold = Pen.shades(226, 62, 74), Pen.shades(255, 176, 70)
			local count = w // 26
			local function sag(x: number): number
				return math.round(math.sin(x / (w - 1) * math.pi) * 22)
			end
			for x = 0, w - 1 do
				Paint.rect(canvas, x, sag(x), 1, 2, Pen.INK)
			end
			for i = 1, count do
				local x = math.round((i - 0.5) * w / count)
				Pen.lamp(canvas, x, sag(x) + 1, if i % 2 == 0 then gold else red)
			end
		end),
		{ Name = "Lanterns", Position = UDim2.fromOffset(from, Street.BASE - 166), ZIndex = 3 }
	)
end

-- The sign over a station. Returns what to do when someone is near it.
local function sign(parent: Instance, text: string, look: StationLook): (Frame, (boolean) -> ())
	local width = #text * 14 + 56
	local root = Kit.group(parent, {
		Name = "Sign",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(0, -look.sign),
		Size = UDim2.fromOffset(width, 34),
		ZIndex = 4,
	})
	local plates = {}
	for _, tone in { look.tone, "quiet" } do
		plates[tone] = Kit.plate(root, {
			text = text,
			tone = tone,
			width = width,
			height = 34,
			textSize = Theme.SMALL,
		})
	end
	local arrow = Kit.icon(root, "ARROW_DOWN", {
		Name = "Here",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.fromOffset(28, 28),
	})
	Kit.Motion.loop(arrow, function(t)
		if arrow.Visible then
			arrow.Position = UDim2.new(0.5, 0, 1, 2 + math.floor(math.abs(math.sin(t * 4)) * 4) * 2)
		end
	end)
	local function near(on: boolean)
		plates[look.tone].Visible = on
		plates.quiet.Visible = not on
		arrow.Visible = on
	end
	near(false)
	return root, near
end

-- Things that move on the gate and the altar.
local function alive(root: Frame, id: string)
	if id == "Gate" then
		local art = Landmarks.list.portal
		local wide = art.width // 4
		local portal = picture(root, Landmarks.picture("portal"), {
			Name = "Portal",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(0, -30),
			Size = UDim2.fromOffset(wide * 2, art.height * 2),
			ImageRectSize = Vector2.new(wide, art.height),
			ZIndex = 1,
		})
		Kit.Motion.loop(portal, function(t)
			portal.ImageRectOffset = Vector2.new(math.floor(t * 8) % 4 * wide, 0)
		end)
		local sparks = {}
		for i = 1, 8 do
			local spark = Instance.new("Frame")
			spark.Name = "Spark"
			spark.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(150, 232, 255) else Color3.fromRGB(120, 140, 255)
			spark.BorderSizePixel = 0
			spark.Size = UDim2.fromOffset(6, 6)
			spark.ZIndex = 3
			spark.Parent = root
			sparks[i] = spark
		end
		Kit.Motion.loop(root, function(t)
			for i, spark in sparks do
				local life = (t * 0.45 + i * 0.37) % 1
				spark.Position = UDim2.fromOffset(
					math.floor(math.sin(i * 2.4) * (30 + life * 60) / 2) * 2,
					math.floor((-40 - life * 150) / 2) * 2
				)
				spark.BackgroundTransparency = life
			end
		end)
	elseif id == "Altar" then
		local light = CosmeticFx.glow(root, 230, Color3.fromRGB(255, 170, 236), Color3.fromRGB(190, 80, 230))
		if light then
			light.Position = UDim2.fromOffset(0, -30)
		end
		local crystal = picture(root, Landmarks.picture("crystal"), {
			Name = "Crystal",
			AnchorPoint = Vector2.new(0.5, 1),
			ZIndex = 3,
		})
		Kit.Motion.loop(crystal, function(t)
			crystal.Position = UDim2.fromOffset(0, -82 - math.floor((math.sin(t * 1.8) + 1) * 5) * 2)
		end)
	end
end

export type Spot = {
	id: string,
	x: number,
	lane: number,
	near: (boolean) -> (), -- we stand next to it
	refresh: () -> (), -- red dot
}

-- A station that can open, with `onTap` for its whole picture.
function Street.station(world: Frame, station: PlazaData.Station, onTap: () -> ()): Spot
	local look = LOOKS[station.id]
	local art = Landmarks.list[look.art]
	local root = Kit.group(world, {
		Name = "Station" .. station.id,
		Position = UDim2.fromOffset(station.x, Street.BASE),
		Size = UDim2.fromOffset(2, 2),
		ZIndex = 5,
	})
	picture(root, Landmarks.picture(look.art), {
		Name = "Art",
		AnchorPoint = Vector2.new(0.5, 1),
		ZIndex = 2,
	})
	alive(root, station.id)
	local plate, near = sign(root, station.name, look)
	local tap = Instance.new("TextButton")
	tap.Name = "TapStation"
	tap.AnchorPoint = Vector2.new(0.5, 1)
	tap.BackgroundTransparency = 1
	tap.Selectable = false
	tap.Size = UDim2.fromOffset(art.width * 2, look.sign + 34)
	tap.Text = ""
	tap.ZIndex = 5
	tap.Parent = root
	tap.Activated:Connect(function()
		onTap()
	end)
	local dot = Kit.dot(plate, { Position = UDim2.new(1, -8, 0, 2) })
	local function refresh()
		dot.Visible = Ready.check(station.screen)
	end
	refresh()
	return { id = station.id, x = station.x, lane = station.lane, near = near, refresh = refresh }
end

-- Everything but the stations. `gardens` are the x of places without one.
function Street.build(world: Frame, gardens: { number })
	local length = PlazaData.WIDTH + EDGE * 2
	Street.strip(world, Town.STREET, Street.KERB + 4, length, 1)
	local ground = Street.strip(world, Town.GROUND, Street.KERB + Town.GROUND.height * 2, length, 2)
	ground.Name = "Ground"
	for _, it in PROPS do
		prop(world, it, it.x)
	end
	for _, cord in LANTERNS do
		lanterns(world, cord[1], cord[2])
	end
	for _, x in gardens do
		for _, it in GARDEN do
			prop(world, it, x + it.x)
		end
	end
end

-- Whether a station's screen can be opened now.
function Street.isOpen(station: PlazaData.Station): boolean
	return Screens.canOpen(station.screen)
end

return Street
