--!strict
-- What builds up on the screen while your chain grows: thin speed lines at both edges from 10
-- hits on, more and orange from 16, gold from 20, with a burst behind the counter. It watches
-- the counter by itself, so nothing else has to know about it. Reduced motion leaves the notes.

local Clock = require("./Clock")
local Sfx = require("./Sfx")
local Stage = require("./Stage")
local Theme = require("./Theme")

type Step = { hits: number, lines: number, color: Color3 }

local STEPS: { Step } = {
	{ hits = 10, lines = 8, color = Color3.fromRGB(235, 240, 255) },
	{ hits = 16, lines = 12, color = Color3.fromRGB(255, 150, 60) },
	{ hits = 20, lines = 16, color = Theme.CRIT },
}
local EVERY = 0.06 -- seconds of battle between two pictures of the lines; not every frame
local SHORT, LONG = 24, 120 -- canvas pixels in from the edge, past the notch
local ABOVE, BELOW = 120, 124 -- room left for the HUD and the move cards
local SPARKS, SPARK_SECONDS = 12, 0.45
local COUNTER_Y = 147 -- of the middle of the hit counter, from the top of the HUD

local Rush = {}
Rush.__index = Rush

export type Rush = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		stage: Stage.Stage,
		sfx: Sfx.Sfx,
		edges: Frame, -- holds the lines
		lines: { Frame }, -- used again and again; every other one is on the right
		sparks: { Frame },
		step: number, -- reached in this chain, 0 for none
		drawnAt: number,
	},
	Rush
))

local rng = Random.new() -- visual only; never used for outcomes

function Rush.new(clock: Clock.Clock, stage: Stage.Stage, sfx: Sfx.Sfx): Rush
	local layer = Theme.frame(stage.canvas, {
		Name = "Rush",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 34, -- over the fight, under every word
	})
	local edges = Theme.frame(layer, {
		Name = "Edges",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	})
	local lines, sparks = {}, {}
	for i = 1, STEPS[#STEPS].lines do
		lines[i] = Theme.frame(edges, {
			Name = "Line",
			AnchorPoint = Vector2.new(if i % 2 == 0 then 1 else 0, 0),
			BackgroundTransparency = 0.35,
			Visible = false,
		})
	end
	for i = 1, SPARKS do
		sparks[i] = Theme.frame(layer, {
			Name = "Spark",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = if i % 3 == 0 then Color3.new(1, 1, 1) else Theme.CRIT,
			Visible = false,
		})
	end
	return setmetatable({
		clock = clock,
		stage = stage,
		sfx = sfx,
		edges = edges,
		lines = lines,
		sparks = sparks,
		step = 0,
		drawnAt = 0,
	}, Rush)
end

local function draw(self: Rush)
	local step = STEPS[self.step]
	local full, safe = self.stage.full, self.stage.safe
	local top, bottom = safe.Min.Y + ABOVE, safe.Max.Y - BELOW
	local rows = step.lines / 2
	for i, line in self.lines do
		line.Visible = i <= step.lines
		if line.Visible then
			local right = i % 2 == 0
			local notch = if right then full.Max.X - safe.Max.X else safe.Min.X - full.Min.X
			-- Each has a strip of its own, so they never clump.
			local y = top + (bottom - top) * (((i - 1) // 2) + rng:NextNumber()) / rows
			local length = notch + rng:NextInteger(SHORT // 2, LONG // 2) * 2
			line.BackgroundColor3 = step.color
			line.Position = UDim2.fromOffset(if right then full.Max.X else full.Min.X, math.floor(y / 2) * 2)
			line.Size = UDim2.fromOffset(length, rng:NextInteger(1, 2) * 2)
		end
	end
end

-- Gold sparks from behind the counter.
local function burst(self: Rush)
	local from = Vector2.new(Theme.CANVAS.X / 2, self.stage.safe.Min.Y + COUNTER_Y)
	for i, spark in self.sparks do
		local angle = (i + rng:NextNumber()) / #self.sparks * math.pi * 2
		local goal = Vector2.new(math.cos(angle) * 150, math.sin(angle) * 56) * rng:NextNumber(0.7, 1.1)
		local size = rng:NextInteger(3, 5) * 2
		self.clock:animate(SPARK_SECONDS, "outQuad", function(a)
			local at = from + goal * a
			spark.Visible = a < 1
			spark.Position = UDim2.fromOffset(math.floor(at.X / 2) * 2, math.floor(at.Y / 2) * 2)
			spark.Size = UDim2.fromOffset(size, size)
			spark.BackgroundTransparency = a * a
		end)
	end
end

-- Call every frame. `hits` of your own chain, 0 while there is none; `shown`: the counter is up.
function Rush.update(self: Rush, hits: number, shown: boolean)
	local reached = 0
	for i, step in STEPS do
		reached = if hits >= step.hits then i else reached
	end
	local before = self.step
	self.step = reached
	local calm = self.stage.calm
	local last = reached == #STEPS
	-- At 16 the finisher sounds play, for those who wear one.
	if reached > before and (last or before == 0) then
		self.sfx:play("chase", 2) -- the note of a chase, an octave up
		if last and not calm then
			burst(self)
			self.stage:shake(8)
		end
	end
	if reached == 0 and before > 0 then
		for _, spark in self.sparks do
			spark.Visible = false -- the battle may have been left, and the clock emptied
		end
	end
	local visible = reached > 0 and shown and not calm
	if visible and (not self.edges.Visible or reached ~= before or self.clock.now - self.drawnAt >= EVERY) then
		self.drawnAt = self.clock.now
		draw(self)
	end
	self.edges.Visible = visible
end

return Rush
