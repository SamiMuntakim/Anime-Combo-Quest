--!strict
-- The one clock every battle animation reads. It has a time scale (1x / 2x),
-- hitstop freezes and pause, so speed changes affect everything consistently.
-- Never use TweenService or task.wait for battle playback: use this.

local RunService = game:GetService("RunService")

export type Easing = "linear" | "outQuad" | "inQuad" | "inOutQuad" | "outBack"

local EASE: { [Easing]: (number) -> number } = {
	linear = function(t)
		return t
	end,
	outQuad = function(t)
		return 1 - (1 - t) * (1 - t)
	end,
	inQuad = function(t)
		return t * t
	end,
	inOutQuad = function(t)
		return if t < 0.5 then 2 * t * t else 1 - (-2 * t + 2) ^ 2 / 2
	end,
	outBack = function(t)
		local c1 = 1.70158
		local c3 = c1 + 1
		return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
	end,
}

export type Anim = {
	start: number,
	duration: number,
	easing: Easing,
	update: (number) -> (),
	done: boolean,
	cancelled: boolean,
}

type Waiter = { at: number, thread: thread }

local Clock = {}
Clock.__index = Clock

export type Clock = typeof(setmetatable(
	{} :: {
		now: number, -- scaled battle time
		real: number,
		timeScale: number,
		freezeUntil: number, -- real time until which hitstop holds battle time
		slowUntil: number, -- real time until which slow motion lasts
		slowFactor: number,
		anims: { Anim },
		waiters: { Waiter },
		connection: RBXScriptConnection?,
		onStep: { (Clock) -> () },
	},
	Clock
))

function Clock.new(): Clock
	local self = setmetatable({
		now = 0,
		real = 0,
		timeScale = 1,
		freezeUntil = 0,
		slowUntil = 0,
		slowFactor = 1,
		anims = {},
		waiters = {},
		connection = nil :: RBXScriptConnection?,
		onStep = {},
	}, Clock)
	self.connection = RunService.RenderStepped:Connect(function(dt)
		self:_step(dt)
	end)
	return self
end

function Clock._step(self: Clock, dt: number)
	self.real += dt
	if self.real >= self.freezeUntil then
		local slow = if self.real < self.slowUntil then self.slowFactor else 1
		self.now += dt * self.timeScale * slow
	end

	for i = #self.anims, 1, -1 do
		local a = self.anims[i]
		if a.cancelled then
			a.done = true
			table.remove(self.anims, i)
			continue
		end
		local alpha = math.clamp((self.now - a.start) / a.duration, 0, 1)
		a.update(EASE[a.easing](alpha))
		if alpha >= 1 then
			a.done = true
			table.remove(self.anims, i)
		end
	end

	for _, fn in self.onStep do
		fn(self)
	end

	for i = #self.waiters, 1, -1 do
		local w = self.waiters[i]
		if self.now >= w.at then
			table.remove(self.waiters, i)
			task.spawn(w.thread)
		end
	end
end

-- Yields the current thread for `seconds` of battle time.
function Clock.wait(self: Clock, seconds: number)
	if seconds <= 0 then
		return
	end
	table.insert(self.waiters, { at = self.now + seconds, thread = coroutine.running() })
	coroutine.yield()
end

-- Ends the wait of `thread` now, if it has one.
function Clock.wake(self: Clock, thread: thread)
	for _, waiter in self.waiters do
		if waiter.thread == thread then
			waiter.at = self.now
		end
	end
end

-- Runs update(alpha) every frame for `duration` of battle time (alpha eased 0..1).
function Clock.animate(self: Clock, duration: number, easing: Easing, update: (number) -> ()): Anim
	local anim: Anim =
		{ start = self.now, duration = duration, easing = easing, update = update, done = false, cancelled = false }
	if duration <= 0 then
		update(1)
		anim.done = true
		return anim
	end
	update(0)
	table.insert(self.anims, anim)
	return anim
end

function Clock.await(self: Clock, anim: Anim)
	if not anim.done then
		self:wait(anim.start + anim.duration - self.now)
	end
end

-- Freezes battle time briefly on impact. Shorter at higher speeds.
function Clock.hitstop(self: Clock, seconds: number)
	self.freezeUntil = math.max(self.freezeUntil, self.real + seconds / self.timeScale)
end

-- Slow motion: battle time runs at `factor` speed for `seconds` of real time.
function Clock.slowMotion(self: Clock, factor: number, seconds: number)
	self.slowFactor = factor
	self.slowUntil = self.real + seconds / self.timeScale
end

-- Drops every pending animation and waiter (used when restarting playback).
function Clock.reset(self: Clock)
	table.clear(self.anims)
	table.clear(self.waiters)
	self.freezeUntil = 0
	self.slowUntil = 0
end

function Clock.destroy(self: Clock)
	if self.connection then
		self.connection:Disconnect()
	end
	self:reset()
end

return Clock
