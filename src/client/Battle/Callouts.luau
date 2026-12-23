--!strict
-- Short words over a unit: move names, statuses gained and lost, combo states.
-- They live on the screen rather than in the scene, and are placed afresh every
-- frame, so they never slide under the top buttons or over each other while the
-- camera and the units move. When a move does the same to several units at once, one
-- callout speaks for all of them.

local Actor = require("./Actor")
local Clock = require("./Clock")
local Fx = require("./Fx")
local PixelText = require("./PixelText")
local Stage = require("./Stage")
local Theme = require("./Theme")

local DURATION, RISE = 0.9, 20
local HEIGHT = 14
local PITCH = 20 -- between callouts that share a column
local GAP = 6 -- under the HUD's top buttons
local ICON = 26 -- room for the icon left of the words
local TOGETHER = 0.3 -- seconds within which the same words are one event
local MOST = 3 -- lines over one unit; the oldest goes first

type Callout = {
	label: TextLabel,
	icon: ImageLabel?,
	words: string,
	actors: { Actor.Actor }, -- whom it is about, all on one side
	born: number,
	half: number, -- half its width
	x: number,
	y: number, -- bottom edge
}

local Callouts = {}
Callouts.__index = Callouts

export type Callouts = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		stage: Stage.Stage,
		floor: (x: number, half: number) -> number, -- how far down the HUD reaches there
		list: { Callout }, -- oldest first
	},
	Callouts
))

function Callouts.new(clock: Clock.Clock, stage: Stage.Stage, floor: (x: number, half: number) -> number): Callouts
	return setmetatable({ clock = clock, stage = stage, floor = floor, list = {} }, Callouts)
end

local function measure(callout: Callout)
	local label = callout.label
	callout.half = PixelText.measure(label.Text, label.TextSize) / 2 + (if callout.icon then ICON else 4)
end

local function drop(self: Callouts, index: number)
	self.list[index].label:Destroy()
	table.remove(self.list, index)
end

-- True if an older callout can say it, too.
local function join(self: Callouts, actor: Actor.Actor, text: string): boolean
	for _, callout in self.list do
		if callout.words ~= text or self.clock.now - callout.born > TOGETHER then
			continue
		elseif table.find(callout.actors, actor) then
			return true
		elseif callout.actors[1].facing == actor.facing then
			table.insert(callout.actors, actor)
			callout.label.Text = `{text} x{#callout.actors}`
			local icon = callout.icon
			measure(callout)
			if icon then
				icon.Position = UDim2.new(0.5, ICON - 4 - callout.half, 0.5, 0)
			end
			return true
		end
	end
	return false
end

function Callouts.add(self: Callouts, actor: Actor.Actor, text: string, color: Color3?, glyph: string?)
	if join(self, actor, text) then
		return
	end
	local lines, oldest = 0, 0
	for i = #self.list, 1, -1 do
		if self.list[i].actors[1] == actor and #self.list[i].actors == 1 then
			lines, oldest = lines + 1, i
		end
	end
	if lines >= MOST then
		drop(self, oldest)
	end
	local label = Theme.label(self.stage.callouts, {
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(220, HEIGHT),
		Text = text,
		TextColor3 = color or Theme.TEXT,
	})
	if glyph then
		Fx.iconBefore(label, glyph)
	end
	local callout: Callout = {
		label = label,
		icon = label:FindFirstChildOfClass("ImageLabel"),
		words = text,
		actors = { actor },
		born = self.clock.now,
		half = 0,
		x = 0,
		y = 0,
	}
	measure(callout)
	table.insert(self.list, callout)
	self:update()
end

function Callouts.clear(self: Callouts)
	for _, callout in self.list do
		callout.label:Destroy()
	end
	table.clear(self.list)
end

local function collide(a: Callout, b: Callout): boolean
	return math.abs(a.x - b.x) < a.half + b.half
end

-- Call every frame, after the units and the camera have moved.
function Callouts.update(self: Callouts)
	local list, stage, now = self.list, self.stage, self.clock.now
	for i = #list, 1, -1 do
		local callout = list[i]
		local a = (now - callout.born) / DURATION
		if a >= 1 then
			drop(self, i)
			continue
		end
		local eased = 1 - (1 - a) * (1 - a)
		-- In the middle of those it is about, over the highest.
		local x, y = 0, math.huge
		for _, actor in callout.actors do
			local at = stage:toScreen(actor:labelTop())
			x += at.X / #callout.actors
			y = math.min(y, at.Y)
		end
		callout.x = math.clamp(x, stage.safe.Min.X + callout.half, stage.safe.Max.X - callout.half)
		callout.y = y - RISE * eased
		local fade = math.max(0, (eased - 0.6) / 0.4)
		callout.label.TextTransparency = fade
		if callout.icon then
			callout.icon.ImageTransparency = fade
		end
	end

	-- Newer ones push older ones up...
	for i = #list - 1, 1, -1 do
		for j = #list, i + 1, -1 do
			if collide(list[i], list[j]) then
				list[i].y = math.min(list[i].y, list[j].y - PITCH)
			end
		end
	end
	-- ...and where there is no room above, the whole stack moves down.
	for i, callout in list do
		callout.y = math.max(callout.y, self.floor(callout.x, callout.half) + GAP + HEIGHT)
		for j = 1, i - 1 do
			if collide(callout, list[j]) then
				callout.y = math.max(callout.y, list[j].y + PITCH)
			end
		end
		callout.label.Position = UDim2.fromOffset(math.round(callout.x / 2) * 2, math.round(callout.y / 2) * 2)
	end
end

return Callouts
