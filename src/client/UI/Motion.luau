--!strict
-- Every menu animation. Runs on its own copy of the battle Clock. When the
-- player asks for reduced motion, movement finishes at once and loops stay still.

local Clock = require("../Battle/Clock")

local Motion = {}

Motion.clock = Clock.new()
Motion.reduced = false -- App/Shell keeps this in step with the setting

local owned: { [Instance]: { [string]: Clock.Anim } } = {}

-- Runs update(0..1) over `seconds`. A new animation with the same `channel` on
-- the same owner replaces the old one, and it ends if the owner is destroyed.
function Motion.run(
	owner: Instance,
	channel: string,
	seconds: number,
	easing: Clock.Easing,
	update: (number) -> (),
	done: (() -> ())?
)
	local mine = owned[owner]
	if not mine then
		local fresh: { [string]: Clock.Anim } = {}
		owned[owner] = fresh
		mine = fresh
		owner.Destroying:Once(function()
			for _, anim in fresh do
				anim.cancelled = true
			end
			owned[owner] = nil
		end)
	end
	if mine[channel] then
		mine[channel].cancelled = true
	end
	if Motion.reduced or seconds <= 0 then
		update(1)
		if done then
			done()
		end
		return
	end
	local ends = Motion.clock.now + seconds
	mine[channel] = Motion.clock:animate(seconds, easing, function(a)
		update(a)
		if done and Motion.clock.now >= ends then
			done()
		end
	end)
end

local function scaleOf(object: GuiObject): UIScale
	local found = object:FindFirstChildOfClass("UIScale")
	if found then
		return found
	end
	local scale = Instance.new("UIScale")
	scale.Parent = object
	return scale
end

-- A springy arrival. Anchor the object at its centre so it grows evenly.
function Motion.pop(object: GuiObject, from: number?, seconds: number?)
	local scale, start = scaleOf(object), from or 0.7
	Motion.run(object, "scale", seconds or 0.22, "outBack", function(a)
		scale.Scale = start + (1 - start) * a
	end)
end

-- Slides in from an offset to where the object already is.
function Motion.slide(object: GuiObject, dx: number, dy: number, seconds: number?)
	local known = object:GetAttribute("Home")
	local home: UDim2 = if typeof(known) == "UDim2" then known else object.Position
	object:SetAttribute("Home", home)
	Motion.run(object, "position", seconds or 0.24, "outQuad", function(a)
		object.Position = home + UDim2.fromOffset(dx * (1 - a), dy * (1 - a))
	end)
end

-- Calls fn(seconds since start) every frame until `owner` is destroyed or the
-- returned function is called. `always` keeps it going under reduced motion
-- (use it for clocks and sprite frames, not for decoration).
function Motion.loop(owner: Instance, fn: (number) -> (), always: boolean?): () -> ()
	local start = Motion.clock.real
	local running = true
	local function step(clock: Clock.Clock)
		-- Another loop may have stopped this one in the same frame.
		if running and (always or not Motion.reduced) then
			fn(clock.real - start)
		end
	end
	local function stop()
		running = false
		local at = table.find(Motion.clock.onStep, step)
		if at then
			-- A new list, because the clock may be walking the old one.
			local kept = table.clone(Motion.clock.onStep)
			table.remove(kept, at)
			Motion.clock.onStep = kept
		end
	end
	local added = table.clone(Motion.clock.onStep)
	table.insert(added, step)
	Motion.clock.onStep = added
	owner.Destroying:Once(stop)
	fn(0)
	return stop
end

return Motion
