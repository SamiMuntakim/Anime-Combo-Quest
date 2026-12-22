--!strict
-- Short words over a unit: move names, statuses gained and lost, combo states.
-- They live on the screen rather than in the scene, and are placed afresh every
-- frame, so they never slide under the top buttons or over each other while the
-- camera and the units move.

local Actor = require("./Actor")
local Clock = require("./Clock")
local Fx = require("./Fx")
local PixelText = require("./PixelText")
local Stage = require("./Stage")
local Theme = require("./Theme")

local DURATION, RISE = 0.9, 20
local HEIGHT = 14
local PITCH = 20 -- between callouts that share a column
local TOP = 146 -- lowest edge of the highest callout: just under the HUD's top buttons
local ICON = 26 -- room for the icon left of the words

type Callout = {
	label: TextLabel,
	actor: Actor.Actor,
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
		list: { Callout }, -- oldest first
	},
	Callouts
))

function Callouts.new(clock: Clock.Clock, stage: Stage.Stage): Callouts
	return setmetatable({ clock = clock, stage = stage, list = {} }, Callouts)
end

function Callouts.add(self: Callouts, actor: Actor.Actor, text: string, color: Color3?, glyph: string?)
	local label = Theme.label(self.stage.callouts, {
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(220, HEIGHT),
		Text = text,
		TextColor3 = color or Theme.TEXT,
	})
	if glyph then
		Fx.iconBefore(label, glyph)
	end
	table.insert(self.list, {
		label = label,
		actor = actor,
		born = self.clock.now,
		half = PixelText.measure(text, label.TextSize) / 2 + (if glyph then ICON else 4),
		x = 0,
		y = 0,
	})
	self:update()
end

function Callouts.clear(self: Callouts)
	for _, callout in self.list do
		callout.label:Destroy()
	end
	table.clear(self.list)
end

-- Call every frame, after the units and the camera have moved.
function Callouts.update(self: Callouts)
	local list, stage, now = self.list, self.stage, self.clock.now
	for i = #list, 1, -1 do
		local callout = list[i]
		local a = (now - callout.born) / DURATION
		if a >= 1 then
			callout.label:Destroy()
			table.remove(list, i)
			continue
		end
		local eased = 1 - (1 - a) * (1 - a)
		local at = stage:toScreen(callout.actor:labelTop())
		callout.x = math.clamp(at.X, stage.safe.Min.X + callout.half, stage.safe.Max.X - callout.half)
		callout.y = at.Y - RISE * eased
		local fade = math.max(0, (eased - 0.6) / 0.4)
		callout.label.TextTransparency = fade
		local icon = callout.label:FindFirstChildOfClass("ImageLabel")
		if icon then
			icon.ImageTransparency = fade
		end
	end

	local function collide(a: Callout, b: Callout): boolean
		return math.abs(a.x - b.x) < a.half + b.half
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
		callout.y = math.max(callout.y, stage.safe.Min.Y + TOP)
		for j = 1, i - 1 do
			if collide(callout, list[j]) then
				callout.y = math.max(callout.y, list[j].y + PITCH)
			end
		end
		callout.label.Position = UDim2.fromOffset(math.round(callout.x / 2) * 2, math.round(callout.y / 2) * 2)
	end
end

return Callouts
