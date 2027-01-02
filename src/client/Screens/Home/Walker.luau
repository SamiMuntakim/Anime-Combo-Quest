--!strict
-- One player on the plaza: their showcase unit walking or standing, name, title
-- and VIP crown over the head, and their aura, trail and pet. View decides who
-- is near enough for names and effects, and calls `update` every frame.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticArt = require("../../UI/CosmeticArt")
local CosmeticFx = require("../../UI/CosmeticFx")
local Emblem = require("../Guild/Emblem")
local Kit = require("../../UI")
local PetFigure = require("../../UI/PetFigure")
local Plaza = require("../../App/Plaza")
local Press = require("../../UI/Press")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)

local Theme = Kit.Theme

local Walker = {}
Walker.__index = Walker

export type Walker = typeof(setmetatable(
	{} :: {
		root: Frame, -- its position is where the feet are
		person: Plaza.Person,
		mine: boolean,
		body: Frame, -- everything drawn from the look
		figure: Kit.Figure,
		tag: Frame?,
		mark: Frame?, -- "in a battle"
		effects: Frame?,
		pet: PetFigure.PetFigure?,
		facing: number,
		x: number, -- where it was last drawn
		y: number,
		named: boolean,
		rich: boolean,
		seen: boolean, -- on screen
		phase: number,
	},
	Walker
))

local HEAD = 134 -- over the feet: above the tallest unit

local function word(parent: Instance, text: string, props: { [string]: any }): TextLabel
	local all: { [string]: any } = {
		TextSize = Theme.NOTE,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		-- Cheaper than a UIStroke, and there can be a lot of these.
		TextStrokeColor3 = Theme.INK,
		TextStrokeTransparency = 0,
	}
	for key, value in props do
		all[key] = value
	end
	return Kit.body(parent, text, all)
end

function Walker.new(parent: Instance, person: Plaza.Person, mine: boolean, onTap: () -> ()): Walker
	local root = Kit.group(parent, { Name = "Walker" .. person.slot, Size = UDim2.fromOffset(2, 2) })
	local self: Walker = setmetatable({
		root = root,
		person = person,
		mine = mine,
		body = nil :: any,
		figure = nil :: any,
		tag = nil :: Frame?,
		mark = nil :: Frame?,
		effects = nil :: Frame?,
		pet = nil :: PetFigure.PetFigure?,
		facing = if person.toX < person.x then -1 else 1,
		x = -1,
		y = -1,
		named = mine,
		rich = mine,
		seen = true,
		phase = person.slot * 0.37,
	}, Walker)
	local tap = Press.button("Tap")
	tap.AnchorPoint = Vector2.new(0.5, 1)
	tap.Position = UDim2.fromScale(0.5, 0.5)
	tap.Selectable = false
	tap.Size = UDim2.fromOffset(72, 120)
	tap.ZIndex = 5
	tap.Parent = root
	tap.Activated:Connect(function()
		onTap()
	end)
	self:dress()
	return self
end

-- Redraws everything that depends on the look.
function Walker.dress(self: Walker)
	if self.body then
		self.body:Destroy()
	end
	local look = self.person.look
	local body = Kit.group(self.root, { Name = "Body", Size = UDim2.fromScale(1, 1) })
	self.body = body
	self.figure = Kit.figure(body, {
		unitId = look.unit,
		skin = look.skin,
		look = self.facing,
		still = true,
		glow = false,
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
	})
	self.tag, self.effects, self.pet = nil, nil, nil
	if look.pet then
		self.pet = PetFigure.new(body, { petId = look.pet, still = true, ZIndex = 1 })
	end
	self:setNamed(self.named, true)
	self:setRich(self.rich, true)
end

function Walker.setNamed(self: Walker, on: boolean, force: boolean?)
	if self.named == on and not force then
		return
	end
	self.named = on
	if self.tag then
		self.tag.Visible = on
		return
	elseif not on then
		return
	end
	local look = self.person.look
	local tag = Kit.group(self.body, {
		Name = "Tag",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.5, -HEAD),
		Size = UDim2.fromOffset(200, 40),
		ZIndex = 4,
	})
	self.tag = tag
	local title = Cosmetics.byId[look.title or ""]
	if title then
		local color = CosmeticArt.colors(title.id) or Theme.GOLD
		word(tag, title.name, {
			Name = "Title",
			Size = UDim2.new(1, 0, 0, 18),
			TextSize = Theme.NOTE,
			TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.6),
		})
	end
	local row = Kit.stack(tag, {
		Name = "Row",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 22),
		across = true,
		alignX = "Center",
		alignY = "Center",
		gap = 2,
	})
	if look.vip then
		Kit.icon(row, "CROWN", { Name = "Vip", Size = UDim2.fromOffset(20, 20), LayoutOrder = 1 })
	end
	if look.guild then
		Emblem.new(row, look.guild.emblem, 22, { LayoutOrder = 1 })
	end
	word(row, look.name, {
		Name = "PlayerName",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		TextColor3 = if self.mine then Theme.GOLD elseif look.vip then Color3.fromRGB(255, 232, 150) else Theme.TEXT,
		LayoutOrder = 2,
	})
	if self.mine then
		local arrow = Kit.icon(tag, "ARROW_DOWN", {
			Name = "You",
			AnchorPoint = Vector2.new(0.5, 1),
			Size = UDim2.fromOffset(24, 24),
		})
		local top = if title then 2 else 20
		Kit.Motion.loop(arrow, function(t)
			arrow.Position = UDim2.new(0.5, 0, 0, top - math.floor(math.abs(math.sin(t * 3)) * 4) * 2)
		end)
	end
end

-- Aura, trail and the light of a special skin: many moving parts, so only a few
-- people get them at a time.
function Walker.setRich(self: Walker, on: boolean, force: boolean?)
	if self.rich == on and not force then
		return
	end
	self.rich = on
	if self.effects then
		self.effects:Destroy()
		self.effects = nil
	end
	local look = self.person.look
	local light, edge = CosmeticArt.colors(look.skin)
	if not on or not (look.aura or look.trail or light) then
		return
	end
	local effects = Kit.group(self.body, {
		Name = "Effects",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
	})
	self.effects = effects
	if look.trail then
		CosmeticFx.trail(effects, look.trail, 1, function()
			return self.facing
		end)
	end
	if look.aura then
		CosmeticFx.aura(effects, look.aura, 1)
	elseif light and edge then
		CosmeticFx.glow(effects, 200, light, edge)
	end
end

local function sword(self: Walker)
	local away = self.person.away == "BATTLE"
	if away and not self.mark then
		local mark = Kit.panel(self.root, {
			Name = "InBattle",
			tone = "red",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0.5, -HEAD - 42),
			Size = UDim2.fromOffset(40, 40),
			ZIndex = 6,
		})
		Kit.icon(mark, "SWORD", { Position = UDim2.fromOffset(4, 4) })
		self.mark = mark
	elseif self.mark then
		self.mark.Visible = away
	end
end

-- `floor` is the canvas height of lane 0. `animate` false skips the sprite.
function Walker.update(self: Walker, seconds: number, floor: number, animate: boolean)
	local person = self.person
	local walking = person.x ~= person.toX or person.lane ~= person.toLane
	if walking and person.toX ~= person.x then
		self.facing = if person.toX < person.x then -1 else 1
	end
	local x, y = math.round(person.x), floor + math.round(person.lane)
	if x ~= self.x or y ~= self.y then
		if y ~= self.y then
			-- Whoever stands further in front covers the others.
			self.root.ZIndex = 100 + y * 2 + (if self.mine then 1 else 0)
		end
		self.x, self.y = x, y
		self.root.Position = UDim2.fromOffset(x, y)
	end
	if animate then
		self.figure:setStance(if walking then "DASH" else "IDLE", self.facing)
		self.figure:draw(seconds + self.phase)
		if self.pet then
			self.pet:draw(seconds + self.phase, walking, self.facing)
		end
	end
	if (person.away == "BATTLE") ~= (self.mark ~= nil and self.mark.Visible) then
		sword(self)
	end
end

function Walker.setSeen(self: Walker, on: boolean)
	if self.seen ~= on then
		self.seen = on
		self.root.Visible = on
	end
end

function Walker.attack(self: Walker, facing: number)
	self.facing = facing
	self.figure:setStance("IDLE", facing)
	self.figure:play("ATTACK")
end

function Walker.destroy(self: Walker)
	self.root:Destroy()
end

return Walker
