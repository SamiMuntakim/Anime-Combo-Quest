--!strict
-- Counts what a running preview client (tools/ui/preview/Page) asks of Roblox: property
-- writes, instances made and destroyed, value objects, and the images it holds. These are
-- the same on every machine, unlike the milliseconds.

local Instances = require("../ui/preview/Instances")
local Page = require("../ui/preview/Page")

export type Counts = {
	writes: number, -- every assignment; each one crosses from Luau into the engine
	changes: number, -- those that gave a property another value
	moves: number, -- changes that make Roblox lay things out again
	made: number, -- instances
	destroyed: number,
	values: number, -- UDim2, Vector2 and Color3 made by a constructor
	pixels: number, -- written into images
}

type Image = { bytes: number }

export type Meter = {
	counts: Counts,
	page: any,
	-- Weak: what is left after `collect` is what the client still holds on to.
	images: { [any]: Image },
	created: number,
	freed: number, -- images destroyed on purpose
}

local LAYOUT: { [string]: boolean } = {
	Position = true,
	Size = true,
	AnchorPoint = true,
	Rotation = true,
	Scale = true,
	Parent = true,
	CanvasPosition = true,
	CanvasSize = true,
}

local Meter = {}

local current: Meter? = nil -- all worlds share the instances' metatable, so one at a time

local function zero(): Counts
	return { writes = 0, changes = 0, moves = 0, made = 0, destroyed = 0, values = 0, pixels = 0 }
end

local installed = false
local function install(node: any)
	if installed then
		return
	end
	installed = true
	local meta = getmetatable(node)
	local assign = meta.__newindex
	meta.__newindex = function(self: any, key: string, value: any)
		local meter = current
		if not meter then
			assign(self, key, value)
			return
		end
		local state = Instances.state(self)
		local before = if key == "Parent" then state.parent else state.props[key]
		assign(self, key, value)
		local counts = meter.counts
		counts.writes += 1
		if (if key == "Parent" then state.parent else state.props[key]) ~= before then
			counts.changes += 1
			counts.moves += if LAYOUT[key] then 1 else 0
		end
	end
	-- `Destroy` calls itself for every child, so each one is counted.
	local index = meta.__index
	local function destroy(self: any)
		local meter = current
		if meter and not Instances.state(self).destroyed then
			local counts = meter.counts
			if Instances.state(self).class == "EditableImage" then
				counts.destroyed += 1
				if meter.images[self] then
					meter.images[self] = nil
					meter.freed += 1
				end
			else
				counts.destroyed += 1 + #self:GetDescendants()
			end
		end
		index(self, "Destroy")(self)
	end
	local function write(self: any, at: any, size: any, data: buffer)
		if current then
			current.counts.pixels += buffer.len(data) // 4
		end
		index(self, "WritePixelsBuffer")(self, at, size, data)
	end
	meta.__index = function(self: any, key: string): any
		if key == "Destroy" then
			return destroy
		elseif key == "WritePixelsBuffer" then
			return write
		end
		return index(self, key)
	end
end

-- Starts a client that is measured from its first line on.
function Meter.page(make: (Page.Options) -> any, options: Page.Options): Meter
	local meter: Meter = {
		counts = zero(),
		page = nil,
		images = setmetatable({}, { __mode = "k" }) :: any,
		created = 0,
		freed = 0,
	}
	current = meter
	local opts = table.clone(options)
	opts.world = function(world: any)
		install(world.game)
		setmetatable(world.sizes, { __mode = "k" }) -- the preview's own list, not the game's
		local environment = world.environment
		local new = environment.Instance.new
		environment.Instance = {
			new = function(class: string, parent: any): any
				meter.counts.made += 1
				return new(class, parent)
			end,
		}
		for library, names in
			{
				UDim2 = { "new", "fromOffset", "fromScale" },
				Vector2 = { "new" },
				Color3 = { "new", "fromRGB", "fromHSV" },
			} :: { [string]: { string } }
		do
			local real = environment[library]
			local counted = {}
			for _, name in names do
				local build = real[name]
				counted[name] = function(...: any): any
					meter.counts.values += 1
					return build(...)
				end
			end
			environment[library] = setmetatable(counted, {
				__index = function(_, key: string): any
					return real[key]
				end,
			})
		end
		local assets = world.services.AssetService
		local create = rawget(assets, "CreateEditableImage")
		rawset(assets, "CreateEditableImage", function(self: any, given: any): any
			local image = create(self, given)
			meter.created += 1
			meter.images[image] = { bytes = given.Size.X * given.Size.Y * 4 }
			return image
		end)
		if options.world then
			options.world(world)
		end
	end
	meter.page = make(opts)
	return meter
end

-- What happened since the last call.
function Meter.take(meter: Meter): Counts
	local counts = meter.counts
	meter.counts = zero()
	return counts
end

-- Makes garbage until Luau has thrown away everything nobody holds, twice over.
function Meter.collect()
	for _ = 1, 3 do
		local canary = setmetatable({ {} }, { __mode = "v" })
		while canary[1] do
			local _ = table.create(2000, 0)
		end
	end
end

export type Memory = {
	held: number, -- bytes of image the client can still reach
	shown: number, -- of those, on a label that is in the game now
	count: number,
	lost: number, -- images nobody destroyed or can reach: Roblox keeps them until Luau notices
}

function Meter.memory(meter: Meter): Memory
	Meter.collect()
	local seen: { [any]: boolean } = {}
	local out = { held = 0, shown = 0, count = 0, lost = 0 }
	for _, node in meter.page.world.gui:GetDescendants() do
		local content = Instances.state(node).props.ImageContent
		local image = if type(content) == "table" then content.object else nil
		if image and meter.images[image] and not seen[image] then
			seen[image] = true
			out.shown += meter.images[image].bytes
		end
	end
	for _, image in meter.images do
		out.held += image.bytes
		out.count += 1
	end
	out.lost = meter.created - meter.freed - out.count
	return out
end

-- Without this every frame of the preview is laid out in Luau, which Roblox does itself.
function Meter.unseen(meter: Meter, run: () -> ())
	local world = meter.page.world
	world.relayout = function(self: any)
		self.dirty = false
	end
	run()
	world.relayout = nil
	world.dirty = true
end

export type Frames = {
	count: number,
	mean: Counts,
	worst: Counts, -- each number's own worst frame
	busy: number, -- changes in the frame that 95 of 100 stay under
	ms: number, -- mean, on this machine
	worstMs: number,
}

-- Plays `seconds` frame by frame, or until `stop` says so.
function Meter.frames(meter: Meter, seconds: number, rate: number, stop: (() -> boolean)?): Frames
	local total, worst = zero() :: any, zero() :: any
	local changes = {}
	local count, spent, worstMs = 0, 0, 0
	Meter.unseen(meter, function()
		for _ = 1, seconds * rate do
			Meter.take(meter)
			local before = os.clock()
			meter.page:step(1 / rate)
			local ms = (os.clock() - before) * 1000
			spent += ms
			worstMs = math.max(worstMs, ms)
			count += 1
			for key, value in Meter.take(meter) :: any do
				total[key] += value
				worst[key] = math.max(worst[key], value)
				if key == "changes" then
					table.insert(changes, value)
				end
			end
			if stop ~= nil and (stop :: () -> boolean)() then
				break
			end
		end
	end)
	for key, value in total do
		total[key] = value / count
	end
	table.sort(changes)
	return {
		count = count,
		mean = total,
		worst = worst,
		busy = changes[math.max(1, math.ceil(#changes * 0.95))],
		ms = spent / count,
		worstMs = worstMs,
	}
end

-- Instances under the player's screen: all, and those Roblox draws.
function Meter.instances(meter: Meter): (number, number)
	local all, drawn = 0, 0
	local function walk(node: any, visible: boolean)
		for _, child in node:GetChildren() do
			all += 1
			local seen = visible
			if child:IsA("GuiObject") then
				seen = visible and child.Visible
				drawn += if seen then 1 else 0
			end
			walk(child, seen)
		end
	end
	walk(meter.page.world.gui, true)
	return all, drawn
end

return Meter
