--!strict
-- The training dummy. Everybody's hits land on the same one and add to the same
-- combo. The numbers come from the server and are only for show.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Landmarks = require("../../UI/Scenes/Plaza/Landmarks")
local Text = require("../../App/Text")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)

local Theme = Kit.Theme

local NUMBERS = 10 -- on screen at once
local COMBO_ENDS = 2.5 -- seconds without a hit
local TOP = 134 -- the head, over the feet

local Dummy = {}
Dummy.__index = Dummy

type Number = { label: TextLabel, from: number, side: number }

export type Dummy = typeof(setmetatable(
	{} :: {
		root: Frame,
		image: ImageLabel,
		numbers: { Number },
		next: number,
		combo: TextLabel,
		hits: number,
		hitAt: number,
		push: number, -- which way it leans: 1 or -1
	},
	Dummy
))

function Dummy.new(world: Frame, floor: number, onTap: () -> ()): Dummy
	local at = PlazaData.DUMMY
	local art = Landmarks.list.dummy
	local root = Kit.group(world, {
		Name = "Dummy",
		Position = UDim2.fromOffset(at.x, floor + at.lane),
		Size = UDim2.fromOffset(2, 2),
		ZIndex = 100 + (floor + at.lane) * 2,
	})
	local image = Instance.new("ImageLabel")
	image.Name = "Straw"
	image.AnchorPoint = Vector2.new(0.5, 1)
	image.BackgroundTransparency = 1
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromOffset(art.width * 2, art.height * 2)
	local picture = Landmarks.picture("dummy")
	if picture.content then
		image.ImageContent = picture.content
	end
	image.Parent = root
	local tap = Instance.new("TextButton")
	tap.Name = "TapDummy"
	tap.AnchorPoint = Vector2.new(0.5, 1)
	tap.BackgroundTransparency = 1
	tap.Position = UDim2.fromScale(0.5, 0.5)
	tap.Selectable = false
	tap.Size = UDim2.fromOffset(110, 136)
	tap.Text = ""
	tap.ZIndex = 5
	tap.Parent = root
	tap.Activated:Connect(function()
		onTap()
	end)

	local numbers: { Number } = {}
	for i = 1, NUMBERS do
		local label = Kit.heading(root, "", {
			outline = 2,
			Name = "Damage",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(160, 32),
			TextSize = Theme.LABEL,
			ZIndex = 6,
		})
		label.Visible = false
		numbers[i] = { label = label, from = -10, side = 0 }
	end
	local combo = Kit.heading(root, "", {
		outline = 2,
		Name = "Combo",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.5, -TOP - 62),
		Size = UDim2.fromOffset(280, 34),
		TextSize = Theme.HEADING,
		TextColor3 = Theme.GOLD,
		ZIndex = 6,
	})
	combo.Visible = false
	return setmetatable({
		root = root,
		image = image,
		numbers = numbers,
		next = 0,
		combo = combo,
		hits = 0,
		hitAt = -10,
		push = 1,
	}, Dummy)
end

-- Someone hit it from `fromX`. `damage` is missing until the server has a say.
function Dummy.hit(self: Dummy, seconds: number, fromX: number, damage: number?)
	self.push = if fromX < PlazaData.DUMMY.x then 1 else -1
	if not damage then
		self.hitAt = seconds
		return
	end
	self.hits = if seconds - self.hitAt > COMBO_ENDS then 1 else self.hits + 1
	self.hitAt = seconds
	self.next = self.next % NUMBERS + 1
	local number = self.numbers[self.next]
	number.from = seconds
	number.side = (self.next * 4 % 7 - 3) * 24
	number.label.Text = Text.number(damage)
	number.label.TextColor3 = if self.hits % 5 == 0 then Theme.GOLD else Theme.TEXT
	number.label.Visible = true
	self.combo.Visible = self.hits >= 3
	if self.hits >= 3 then
		self.combo.Text = `{self.hits} HITS!`
		Kit.Motion.pop(self.combo, 1.3, 0.12)
	end
end

function Dummy.update(self: Dummy, seconds: number)
	local since = seconds - self.hitAt
	if since < 0.6 then
		-- Swings back and forth, less and less.
		local lean = if Kit.Motion.reduced then 0 else math.cos(since * 28) * (1 - since / 0.6) * 9 * self.push
		self.image.Rotation = lean
	elseif self.image.Rotation ~= 0 then
		self.image.Rotation = 0
	end
	if self.combo.Visible and since > COMBO_ENDS then
		self.combo.Visible = false
	end
	for _, number in self.numbers do
		if number.label.Visible then
			local life = (seconds - number.from) / 0.9
			if life >= 1 then
				number.label.Visible = false
			else
				local up = 1 - (1 - life) ^ 2
				number.label.Position =
					UDim2.new(0.5, number.side * (0.4 + up * 0.6), 0.5, -TOP + 40 - math.round(up * 30) * 2)
				number.label.TextTransparency = math.max(0, life * 3 - 2)
			end
		end
	end
end

return Dummy
