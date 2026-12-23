--!strict
-- Who stands in a story scene, how big, and under which name.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Figure = require("../Figure")
local Motion = require("../Motion")
local PetFigure = require("../PetFigure")
local Sound = require("../Sound")
local Theme = require("../Theme")

local Fighters = require(ReplicatedStorage.Shared.Data.Fighters)
local Scenes = require(ReplicatedStorage.Shared.Data.Scenes)

-- `names`: what somebody is called here instead, by id. They are friends, too.
export type Lead = { unitId: string, skin: string?, names: { [string]: string }? }

export type Actor = {
	root: Frame,
	listen: (on: boolean) -> (), -- stands back, darker, while someone else talks
	speak: (mood: Scenes.Mood?) -> (),
}

local Cast = {}

local CREASE = "paper_crane"
-- The Editor in person, from the end of chapter 10 on: still the same voice.
local EDITOR_ID = "blank_editor"
local FEET = 436 -- behind the text box, so everyone is seen from the knees up
local SPOT = { LEFT = 190, RIGHT = 770 }
-- Crease flies beside whoever stands there.
local FLY = { LEFT = Vector2.new(380, 290), RIGHT = Vector2.new(590, 290) }
local SCALE, FLY_SCALE = 2.5, 2.5
local BACK = Color3.fromRGB(120, 110, 150) -- a listener's colours, multiplied
local ENTER = 0.22

function Cast.side(line: Scenes.Line): Scenes.Side
	return line.side or (if line.who == "LEAD" or line.who == "CREASE" then "LEFT" else "RIGHT")
end

-- Crease has a place of its own on each side; everyone else shares one.
function Cast.place(line: Scenes.Line): string
	return Cast.side(line) .. (if line.who == "CREASE" then ":FLY" else "")
end

-- Name on the plate, its colour, and how high the voice is.
function Cast.voice(who: string, lead: Lead): (string, string, number)
	if who == "CREASE" then
		return "Crease", "teal", 1.5
	elseif who == "EDITOR" or who == EDITOR_ID then
		return "The Editor", "quiet", 0.7
	end
	local id = if who == "LEAD" then lead.unitId else who
	local sum = 0
	for i = 1, #id do
		sum += string.byte(id, i)
	end
	local pitch = 0.8 + sum % 7 * 0.08
	local friend = if lead.names then lead.names[who] else nil
	if friend then
		return friend, "violet", pitch
	end
	return Fighters.get(id).name, if who == "LEAD" then "gold" else "red", pitch
end

-- Somebody in a coat with a blank page for a face: { x, y, w, h } from the feet,
-- colour, and whether it is part of the page.
local PAGE, LINE, COAT, FOLD =
	Color3.fromRGB(244, 240, 228),
	Color3.fromRGB(206, 200, 192),
	Color3.fromRGB(52, 46, 74),
	Color3.fromRGB(78, 70, 108)
local EDITOR: { { any } } = {
	{ -104, -150, 208, 150, Theme.INK },
	{ -80, -174, 160, 174, Theme.INK },
	{ -98, -144, 196, 144, COAT },
	{ -74, -168, 148, 168, COAT },
	{ -98, -144, 8, 144, FOLD },
	{ -66, -112, 6, 112, Theme.INK }, -- the sleeves
	{ 60, -112, 6, 112, Theme.INK },
	{ -12, -186, 24, 110, PAGE }, -- a shirt front, just as blank
	{ -4, -176, 8, 60, FOLD },
	{ -60, -322, 120, 144, Theme.INK },
	{ -54, -316, 108, 132, PAGE },
	{ 24, -316, 30, 30, Theme.INK }, -- the corner is folded over
	{ 24, -310, 24, 24, LINE },
	{ -54, -190, 108, 6, LINE },
}

local function editor(parent: Frame): (Color3) -> ()
	local parts: { [Frame]: Color3 } = {}
	for i, part in EDITOR do
		local bar = Instance.new("Frame")
		bar.Name = "Page" .. i
		bar.BorderSizePixel = 0
		bar.Position = UDim2.fromOffset(part[1], part[2])
		bar.Size = UDim2.fromOffset(part[3], part[4])
		bar.ZIndex = i
		bar.Parent = parent
		parts[bar] = part[5]
	end
	return function(tint)
		for bar, color in parts do
			bar.BackgroundColor3 = Color3.new(color.R * tint.R, color.G * tint.G, color.B * tint.B)
		end
	end
end

-- Lets someone walk in. `crash` is for a Crease who comes in much too fast.
function Cast.enter(parent: Frame, line: Scenes.Line, lead: Lead, crash: boolean): Actor
	local side = Cast.side(line)
	local fly = line.who == "CREASE"
	local at = if fly then FLY[side] else Vector2.new(SPOT[side], FEET)
	local look = if side == "LEFT" then 1 else -1
	local root = Instance.new("Frame")
	root.Name = line.who
	root.BackgroundTransparency = 1
	root.Position = UDim2.fromOffset(at.X, at.Y)
	root.Size = UDim2.fromOffset(2, 2)
	root.ZIndex = if fly then 3 else 2
	root.Parent = parent

	local tint: (Color3) -> ()
	local joy: (() -> ())? = nil
	if fly then
		local pet = PetFigure.new(root, { petId = CREASE, scale = FLY_SCALE, look = look, shadow = false })
		tint = function(color)
			pet.image.ImageColor3 = color
		end
		joy = function()
			pet:hop()
		end
		Motion.loop(root, function(t)
			pet.root.Position = UDim2.new(0.5, 0, 0.5, math.round(math.sin(t * 2.2) * 4) * 2)
		end)
	elseif line.who == "EDITOR" then
		tint = editor(root)
	else
		local figure = Figure.new(root, {
			unitId = if line.who == "LEAD" then lead.unitId else line.who,
			skin = if line.who == "LEAD" then lead.skin else nil,
			scale = SCALE,
			look = look,
		})
		local image = figure.image
		tint = function(color)
			if image then
				image.ImageColor3 = color
			end
		end
	end
	tint(Color3.new(1, 1, 1))

	local home = root.Position
	local function tremble()
		Motion.run(root, "position", 0.6, "linear", function(a)
			local swing = math.sin(a * 60) * 8 * (1 - a)
			root.Position = home + UDim2.fromOffset(math.round(swing / 2) * 2, 0)
		end)
	end
	if crash and not Motion.reduced then
		Motion.run(root, "position", 0.4, "inQuad", function(a)
			root.Position = home + UDim2.fromOffset(-look * 460 * (1 - a), -330 * (1 - a))
			root.Rotation = -look * 50 * (1 - a)
		end, function()
			Sound.play("hit")
		end)
	else
		Motion.run(root, "position", ENTER, "outQuad", function(a)
			root.Position = home + UDim2.fromOffset(-look * 260 * (1 - a), 0)
		end, if line.mood == "SHAKE" then tremble else nil)
	end

	return {
		root = root,
		listen = function(on)
			root.ZIndex = if fly then 3 elseif on then 1 else 2
			tint(if on then BACK else Color3.new(1, 1, 1))
		end,
		speak = function(mood)
			if joy then
				joy()
			end
			if mood == "SHAKE" then
				tremble()
			elseif not joy then
				Motion.run(root, "position", 0.2, "linear", function(a)
					local lift = math.sin(a * math.pi) * (if mood == "SHOUT" then 20 else 8)
					root.Position = home - UDim2.fromOffset(0, math.round(lift / 2) * 2)
				end)
			end
		end,
	}
end

return Cast
