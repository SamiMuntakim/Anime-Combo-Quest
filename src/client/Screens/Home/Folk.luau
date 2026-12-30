--!strict
-- One of the townsfolk on the plaza. Only this player sees them where they are: they
-- come with their own story, and nothing about them goes over the network. They stay in
-- the yard of their home (Data/Plaza), so they never stand in front of a station.
--
-- The name and the sign over the head are drawn over the whole crowd, and both can be
-- tapped: with twenty people around somebody is always standing in front.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Press = require("../../UI/Press")
local Town = require("../../App/Town")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)
local Townsfolk = require(ReplicatedStorage.Shared.Data.Townsfolk)

local Theme = Kit.Theme

local Folk = {}
Folk.__index = Folk

local HEAD = 122 -- over the feet
local SPEED = 70 -- a stroll
local SLIP = 130 -- how far a sign may be from its person, to get out from under the HUD
local FRONT = 1500 -- over every person on the plaza, under the speech bubbles
local SIGNS: { [string]: { icon: string, tone: string } } = {
	READY = { icon = "GIFT", tone = "gold" },
	TALK = { icon = "SMILE", tone = "violet" },
	ERRAND = { icon = "QUESTS", tone = "teal" },
}
-- Hard to see. In a scene everybody is as solid as they come.
local FAINT: { [string]: number } = { wallflower = 0.45 }
local ASLEEP: { [string]: boolean } = { snooze = true }

export type Place = { person: string, x: number, from: number, to: number, lane: number, up: number }

export type Folk = typeof(setmetatable(
	{} :: {
		id: string,
		place: Place,
		root: Frame,
		over: Frame, -- name and sign
		mark: GuiObject?,
		sign: Town.Sign?,
		figure: Kit.Figure?,
		pet: Kit.PetFigure?,
		x: number,
		toX: number,
		y: number,
		top: number, -- of the head
		facing: number,
		restUntil: number,
		turn: number, -- counts the walks, so that each is a little different
		seconds: number,
		shown: { x: number, top: number, hop: number, lift: number, over: number }, -- written last
		from: number, -- see setView
		to: number,
		onTap: () -> (),
	},
	Folk
))

-- Where everybody stands, from Data/Plaza.
function Folk.places(): { Place }
	local out: { Place } = {}
	for _, home in PlazaData.HOMES do
		table.insert(
			out,
			{ person = home.person, x = home.from, from = home.from, to = home.to, lane = home.lane, up = 0 }
		)
	end
	local perch = PlazaData.PERCH
	table.insert(
		out,
		{ person = perch.person, x = perch.x, from = perch.x, to = perch.x, lane = perch.lane, up = perch.up }
	)
	return out
end

function Folk.new(world: Frame, place: Place, floor: number, onTap: () -> ()): Folk
	local person = Townsfolk.byId[place.person]
	local y = floor + place.lane
	local root = Kit.group(world, {
		Name = "Folk_" .. person.id,
		Position = UDim2.fromOffset(place.x, y),
		Size = UDim2.fromOffset(2, 2),
		ZIndex = if place.up > 0 then 50 else 100 + y * 2,
	})
	local flies = place.up > 0
	-- Above the bird's wings, or above the head.
	local top = if flies then place.up + 62 else HEAD
	local over = Kit.group(world, {
		Name = "Over_" .. person.id,
		Position = UDim2.fromOffset(place.x, y - top),
		Size = UDim2.fromOffset(2, 2),
		ZIndex = FRONT,
	})
	local tap = Press.button("TapFolk")
	tap.AnchorPoint = Vector2.new(0.5, 1)
	tap.Position = UDim2.fromOffset(0, if flies then 8 - place.up else 0)
	tap.Selectable = false
	tap.Size = UDim2.fromOffset(84, if flies then 84 else 120)
	tap.ZIndex = 5
	tap.Parent = root
	tap.Activated:Connect(function()
		onTap()
	end)
	-- The name can be tapped, too: our own unit often stands in front of the person.
	local tapName = Press.button("TapName")
	tapName.AnchorPoint = Vector2.new(0.5, 0.5)
	tapName.Position = UDim2.fromOffset(0, -6)
	tapName.Selectable = false
	tapName.Size = UDim2.fromOffset(100, 44)
	tapName.Parent = over
	tapName.Activated:Connect(function()
		onTap()
	end)
	Kit.body(over, person.name, {
		Name = "FolkName",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(150, 20),
		TextSize = Theme.NOTE,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Theme.tone("teal").light,
		TextStrokeColor3 = Theme.INK,
		TextStrokeTransparency = 0,
	})
	local self: Folk = setmetatable({
		id = person.id,
		place = place,
		root = root,
		over = over,
		mark = nil :: GuiObject?,
		sign = nil :: Town.Sign?,
		figure = nil :: Kit.Figure?,
		pet = nil :: Kit.PetFigure?,
		x = place.x,
		toX = place.x,
		y = y,
		top = y - top,
		facing = if #person.id % 2 == 0 then 1 else -1,
		restUntil = #person.name % 5 + 1,
		turn = #person.name,
		seconds = 0,
		shown = { x = -1, top = -1, hop = -1, lift = -1, over = -1 },
		from = -math.huge,
		to = math.huge,
		onTap = onTap,
	}, Folk)
	if flies then
		self.pet = Kit.pet(root, { petId = "paper_crane", still = true, shadow = false, ZIndex = 2 })
	else
		local figure = Kit.figure(root, {
			unitId = person.unit,
			look = self.facing,
			still = true,
			glow = false,
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 2,
		})
		if figure.image then
			figure.image.ImageTransparency = FAINT[person.id] or 0
		end
		self.figure = figure
	end
	return self
end

-- What waves over their head, if anything does.
function Folk.setSign(self: Folk, sign: Town.Sign?)
	if self.sign == sign then
		return
	end
	self.sign = sign
	if self.mark then
		self.mark:Destroy()
		self.mark = nil
	end
	local look = if sign then SIGNS[sign] else nil
	if not look then
		return
	end
	local tap = Press.button("Sign")
	tap.AnchorPoint = Vector2.new(0.5, 1)
	tap.Position = UDim2.fromOffset(0, -20)
	tap.Selectable = false
	tap.Size = UDim2.fromOffset(56, 52) -- for a thumb; the picture is smaller
	tap.Parent = self.over
	tap.Activated:Connect(function()
		self.onTap()
	end)
	local plate = Kit.panel(tap, {
		Name = "Plate",
		tone = look.tone,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(40, 40),
	})
	Kit.icon(plate, look.icon, { Position = UDim2.fromOffset(4, 4) })
	self.mark = tap
	self.shown.hop = -1
end

-- `from`, `to`: the part of the street no HUD button covers. A sign stays in it as long as
-- its person is close to it, and then leaves with them.
function Folk.setView(self: Folk, from: number, to: number)
	self.from, self.to = from, to
end

-- Where their name and sign are drawn, which isn't always over them.
function Folk.signX(self: Folk): number
	local x = self.x
	return math.round(
		if x < self.from
			then math.min(self.from, x + SLIP)
			elseif x > self.to then math.max(self.to, x - SLIP)
			else x
	)
end

-- `near`: the player is beside them, so they stop and look at them. `crowded`: another
-- name is in the way, so theirs goes above it. `animate` false skips the sprite.
function Folk.update(self: Folk, t: number, playerX: number, near: boolean, crowded: boolean, animate: boolean)
	local seconds = math.clamp(t - self.seconds, 0, 0.1)
	self.seconds = t
	local place = self.place
	if near then
		self.toX = self.x
		self.restUntil = math.max(self.restUntil, t + 1.5)
		if not ASLEEP[self.id] and math.abs(playerX - self.x) > 6 then
			self.facing = if playerX > self.x then 1 else -1
		end
	elseif self.x == self.toX and t > self.restUntil and place.to > place.from then
		-- A new spot in their yard, then a while of standing around.
		self.turn += 1
		local share = (self.turn * 0.618 + #self.id * 0.27) % 1
		self.toX = math.round(place.from + (place.to - place.from) * share)
		self.restUntil = t + 4 + self.turn * 7 % 6
	end
	local walking = self.x ~= self.toX
	if walking then
		self.facing = if self.toX > self.x then 1 else -1
		local step = math.min(math.abs(self.toX - self.x), SPEED * seconds)
		self.x += self.facing * step
	end
	local x = math.round(self.x)
	local lift = if place.up > 0 then math.round(math.sin(t * 1.7) * 3) * 2 else 0
	local top = self.top - (if crowded then 22 else 0)
	local hop = math.floor(math.abs(math.sin(t * 2.6)) * 3) * 2
	-- They stand still most of the time, so only what changed is written.
	local shown = self.shown
	if x ~= shown.x then
		self.root.Position = UDim2.fromOffset(x, self.y)
	end
	local over = self:signX()
	if over ~= shown.over or top ~= shown.top then
		self.over.Position = UDim2.fromOffset(over, top)
	end
	if self.mark and hop ~= shown.hop then
		self.mark.Position = UDim2.fromOffset(0, -20 - hop)
	end
	if self.pet and lift ~= shown.lift then
		self.pet.root.Position = UDim2.new(0.5, 0, 0.5, lift - place.up)
	end
	shown.x, shown.top, shown.hop, shown.lift, shown.over = x, top, hop, lift, over
	if animate then
		if self.figure then
			self.figure:setStance(if walking then "DASH" else "IDLE", self.facing)
			self.figure:draw(t + #self.id * 0.4)
		elseif self.pet then
			self.pet:draw(t, false, self.facing)
		end
	end
end

function Folk.destroy(self: Folk)
	self.root:Destroy()
	self.over:Destroy()
end

return Folk
