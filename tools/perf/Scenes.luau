--!strict
-- The situations tools/perf_report measures, each a real client doing something a
-- player does. tests/client/performance.spec.luau plays the short ones.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local BattleHost = require("../../tests/lib/BattleHost")
local BattleSim = require("../../src/shared/BattleSim")
local Budgets = require("./Budgets")
local HubState = require("../../src/server/Lib/HubState")
local Instances = require("../ui/preview/Instances")
local Ladder = require("../../tests/lib/Ladder")
local Meter = require("./Meter")
local Page = require("../ui/preview/Page")
local PlazaCodec = require("../../src/shared/Net/PlazaCodec")
local PlazaData = require("../../src/shared/Data/Plaza")
local Replay = require("../../src/shared/Meta/Replay")
local StageData = require("../../src/shared/Data/Stages")
local States = require("../ui/preview/States")

export type Values = { [string]: number }

local Scenes = {}

-- Big sheets, one of them a unit that changes form.
Scenes.TEAM = { "black_wolf", "limitless_frost", "crimson_crow", "jade_empress" }
Scenes.CHAINERS = { "shrine_tyrant", "lightning_avenger", "venom_shade", "cherry_blossom_medic" }
Scenes.BATTLE = "s10-10"
Scenes.RATE = 60
Scenes.PEOPLE = 19 -- besides us

local MB = 1e6

local function begun(state: any)
	local p = state.profile
	p.settings.autoBattle = true
	p.story.scene = 1e6 -- no story scenes
	for _, list in { StageData.chapters, StageData.hard } do
		for _, chapter in list do
			for _, id in chapter.stages do
				p.story.stars[id] = 1
			end
		end
	end
	state.passes.PASS_SPEED_3X = true
end

type Fight = { seed: number, team: any }

local function strong(stageId: string, units: { string }): any
	local stage: any = StageData.get(stageId)
	local team = Ladder.exact(units, stage.power * 1.1)
	for _, unit in team do
		unit.stats.hp, unit.stats.atk = math.floor(unit.stats.hp), math.floor(unit.stats.atk)
	end
	return team
end

-- Our strong team, or another, with the first dice.
function Scenes.fight(stageId: string, team: { string }?): Fight
	return { seed = 1, team = strong(stageId, team or Scenes.TEAM) }
end

-- A client that can fight; `fights` says with which team and dice.
function Scenes.fighter(fights: (string) -> Fight, world: ((any) -> ())?): Meter.Meter
	return Meter.page(function(options)
		local page = BattleHost.page(options)
		local server = page.server
		local handle = server.handle
		server.handle = function(self: any, world: any, name: string, args: any): any
			local result = handle(self, world, name, args)
			if name == "Battle.begin" and result.ok then
				local fight = fights(args.stageId)
				result.data.seed, result.data.teamA = fight.seed, fight.team
			end
			return result
		end
		return page
	end, { state = "midgame", device = "phone", edit = begun, world = world })
end

-- The dice that give the longest chain of the first `tries`.
function Scenes.longChain(stageId: string, units: { string }, tries: number): (Fight, number)
	local meter = Scenes.fighter(function()
		return { seed = 1, team = strong(stageId, units) }
	end)
	local ticket = meter.page.server:handle(meter.page.world, "Battle.begin", { stageId = stageId }).data
	local best, most = 1, 0
	for seed = 1, tries do
		local options = table.clone(ticket.options)
		options.manual = nil
		local _, log = BattleSim.run(ticket.teamA, ticket.teamB, seed, options)
		for _, e in log do
			if e.type == "CHAIN_END" and e.comboCount > most then
				best, most = seed, e.comboCount
			end
		end
	end
	return { seed = best, team = ticket.teamA }, most
end

-- Plays battles at this speed from now on. 3 is what the pass gives.
local function setSpeed(meter: Meter.Meter, speed: number)
	meter.page:module("Screens/Battle/Rig").speed = speed
end

local function check(meter: Meter.Meter)
	local errors = meter.page.world.errors
	if #errors > 0 then
		error(`the client failed: {errors[1]}`)
	end
end

---------------------------------------------------------------------------
-- What a player downloads, and what it takes to begin
---------------------------------------------------------------------------

local function sources(path: string, out: { string })
	for _, name in fs.readDir(path) do
		local full = `{path}/{name}`
		if fs.isDir(full) then
			sources(full, out)
		elseif string.sub(name, -5) == ".luau" then
			out[#out + 1] = fs.readFile(full)
		end
	end
end

function Scenes.download(): Values
	local function size(paths: { string }): (number, number)
		local list = {}
		for _, path in paths do
			sources(path, list)
		end
		local text = table.concat(list)
		return #text / MB, #serde.compress("gzip", text) / MB
	end
	local raw, packed = size({ "src/shared", "src/client" })
	local _, sprites = size({ "src/client/Battle/SpriteData" })
	local _, arenas = size({ "src/client/Battle/Arenas" })
	return {
		["download.raw"] = raw,
		["download.packed"] = packed,
		["download.sprites"] = sprites,
		["download.arenas"] = arenas,
	}
end

function Scenes.start(): Values
	local began = os.clock()
	local loaded: { [string]: boolean } = {}
	local meter = Meter.page(BattleHost.page, {
		state = "first",
		device = "phone",
		edit = function(state: any)
			state.profile.story.scene = 1e6 -- the story before it takes as long as one reads
		end,
		world = function(world)
			world.require = function(self: any, module: any): any
				local path = Instances.state(module).path
				if path then
					loaded[path] = true
				end
				return getmetatable(self).require(self, module)
			end
		end,
	})
	local world = meter.page.world
	local opened = world.clock
	Meter.unseen(meter, function()
		while not meter.page:find("Overlays.A1_Overlay") and world.clock < opened + 30 do
			meter.page:step(1 / Scenes.RATE)
		end
	end)
	check(meter)
	local counts = Meter.take(meter)
	local modules, source = 0, 0
	local ms = (os.clock() - began) * 1000
	for path in loaded do
		modules += 1
		source += #fs.readFile(path)
	end
	return {
		["start.modules"] = modules,
		["start.source"] = source / MB,
		["start.pixels"] = counts.pixels / 1e6,
		["start.made"] = counts.made,
		["start.seconds"] = world.clock - 100,
		["start.ms"] = ms,
	}
end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------

-- A whole fight at 3x, with the longest chain that `tries` rolls of the dice give.
function Scenes.battle(tries: number): Values
	local fight, chain = Scenes.longChain(Scenes.BATTLE, Scenes.CHAINERS, tries)
	local meter = Scenes.fighter(function()
		return fight
	end)
	setSpeed(meter, 3)
	local page = meter.page
	page:open("Battle", { stageId = Scenes.BATTLE })
	Meter.take(meter)
	local instances = Meter.instances(meter)
	local pixels = 0
	local player = page:module("Battle/Player")
	local handle = player.handle
	local over = false
	player.handle = function(self: any, e: any)
		over = over or e.type == "BATTLE_END"
		return handle(self, e)
	end
	local seconds = 0
	local total: any = Meter.frames(meter, 600, Scenes.RATE, function()
		seconds += 1
		return over
	end)
	assert(over, "the battle didn't end")
	pixels = total.mean.pixels * total.count
	check(meter)
	local memory = Meter.memory(meter)
	return {
		["battle.chain"] = chain,
		["battle.writes"] = total.mean.writes,
		["battle.changes"] = total.mean.changes,
		["battle.busy"] = total.busy,
		["battle.moves"] = total.mean.moves,
		["battle.values"] = total.mean.values,
		["battle.made"] = total.mean.made,
		["battle.instances"] = instances,
		["battle.images"] = memory.held / MB,
		["battle.pixels"] = pixels / 1e6,
		["battle.ms"] = total.ms,
		["battle.worst"] = total.worstMs,
	}
end

-- Every kind of aura and trail on a busy plaza, during a celebration.
function Scenes.plaza(seconds: number): Values
	local meter = Meter.page(Page.new, { state = "everything", device = "phone", people = Scenes.PEOPLE })
	meter.page:step(3)
	local frames = Meter.frames(meter, seconds, Scenes.RATE)
	check(meter)
	local memory = Meter.memory(meter)
	return {
		["plaza.writes"] = frames.mean.writes,
		["plaza.changes"] = frames.mean.changes,
		["plaza.busy"] = frames.busy,
		["plaza.instances"] = (Meter.instances(meter)),
		["plaza.images"] = memory.held / MB,
		["plaza.ms"] = frames.ms,
	}
end

---------------------------------------------------------------------------
-- Every screen
---------------------------------------------------------------------------

-- `tell` gets a line for each screen.
function Scenes.screens(tell: (string) -> ()): Values
	local meter = Meter.page(Page.new, { state = "everything", device = "phone" })
	local page = meter.page
	local out: Values = {
		["screens.instances"] = 0,
		["screens.shown"] = 0,
		["screens.redraw"] = 0,
		["screens.idle"] = 0,
	}
	local function most(key: string, value: number)
		out[key] = math.max(out[key], value)
	end
	tell("screen        made  instances  shown MB  held MB  writes/frame  remade by wallet, by progress")
	for _, id in page:module("Screens").list() do
		Meter.take(meter)
		if id == "Battle" or not page:open(id) then
			continue
		end
		local opened, memory = Meter.take(meter), Meter.memory(meter)
		local instances = Meter.instances(meter)
		local idle = Meter.frames(meter, 0.5, Scenes.RATE).mean.writes
		local profile = page:module("App/Store").profile
		local function redraw(names: { string }): number
			local sections = {}
			for _, name in names do
				sections[name] = profile[name]
			end
			Meter.take(meter)
			Meter.unseen(meter, function()
				page.world:sync({ sections = sections })
				page:step(1 / Scenes.RATE)
			end)
			return Meter.take(meter).made
		end
		local wallet = redraw({ "wallet" })
		local progress = redraw({ "wallet", "roster", "counters", "story", "materials" })
		tell(
			string.format(
				"%-12s %5d  %9d  %8.1f  %7.1f  %12.0f  %6d  %6d",
				id,
				opened.made,
				instances,
				memory.shown / MB,
				memory.held / MB,
				idle,
				wallet,
				progress
			)
		)
		most("screens.instances", instances)
		most("screens.shown", memory.shown / MB)
		most("screens.redraw", math.max(wallet, progress))
		if id ~= "Home" then
			most("screens.idle", idle)
		end
	end
	check(meter)
	out["screens.held"] = Meter.memory(meter).held / MB
	return out
end

---------------------------------------------------------------------------
-- Ten battles in a row
---------------------------------------------------------------------------

function Scenes.worlds(count: number, tell: (string) -> ()): Values
	local meter = Scenes.fighter(Scenes.fight)
	setSpeed(meter, 3)
	local held: { number } = {}
	tell("battle   images held MB  shown MB  images")
	for world = 1, count do
		local stageId = `s{world}-10`
		assert(meter.page:open("Battle", { stageId = stageId }), stageId)
		Meter.frames(meter, 2, Scenes.RATE)
		local memory = Meter.memory(meter)
		held[world] = memory.held / MB
		tell(string.format("%-8s %14.1f  %8.1f  %6d", stageId, held[world], memory.shown / MB, memory.count))
	end
	meter.page:open("Home")
	meter.page:step(1)
	check(meter)
	local after = Meter.memory(meter)
	tell(string.format("%-8s %14.1f  %8.1f  %6d", "town", after.held / MB, after.shown / MB, after.count))
	local peak = 0
	for _, each in held do
		peak = math.max(peak, each)
	end
	local span = math.min(3, count // 2)
	local first, last = 0, 0
	for i = 1, span do
		first += held[i] / span
		last += held[count + 1 - i] / span
	end
	return {
		["worlds.peak"] = peak,
		["worlds.after"] = after.held / MB,
		["worlds.growth"] = last - first,
		["worlds.lost"] = after.lost,
	}
end

---------------------------------------------------------------------------
-- Server
---------------------------------------------------------------------------

function Scenes.server(tell: (string) -> ()): Values
	local loaded = process.exec("lune", { "run", "tools/perf/Load" })
	assert(loaded.ok, loaded.stderr)
	local kilobytes, ms = string.match(loaded.stdout, "([%d%.]+) ([%d%.]+)")

	-- The battles as the client sends them back: a ticket and the moves of Auto.
	local meter = Scenes.fighter(Scenes.fight)
	local total, worst, most = 0, 0, 0
	for world = 1, 10 do
		local stageId = `s{world}-10`
		local ticket: any = meter.page.server:handle(meter.page.world, "Battle.begin", { stageId = stageId }).data
		local options = table.clone(ticket.options)
		options.manual = { A = true }
		local state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, options)
		local inputs, events = {}, 0
		local log, awaiting = BattleSim.step(state)
		while state.phase ~= "ENDED" do
			events += #log
			local input = nil
			if awaiting then
				input = BattleSim.suggest(state, awaiting.unitId)
				table.insert(inputs, input)
			end
			log, awaiting = BattleSim.step(state, input)
		end
		local began = os.clock()
		local TIMES = 5
		for _ = 1, TIMES do
			local result: any = Replay.run(ticket, inputs)
			assert(result.ok, result.err)
		end
		local each = (os.clock() - began) * 1000 / TIMES
		total += each
		worst = math.max(worst, each)
		most = math.max(most, events)
		tell(string.format("replay %-7s %5.2f ms, %4d events, %3d moves", stageId, each, events, #inputs))
	end

	local PEOPLE = 30
	local hub = HubState.new(PlazaData :: any)
	for i = 1, PEOPLE do
		HubState.join(hub, i, {}, i / PEOPLE, 0)
		HubState.enter(hub, i, 0)
	end
	local TICKS = 300
	local bytes, began = 0, os.clock()
	for tick = 1, TICKS do
		local now = tick / 6
		HubState.step(hub)
		for i = 1, PEOPLE do
			if (tick + i) % 6 == 0 then
				HubState.go(hub, i, (tick * 397 + i * 211) % PlazaData.WIDTH, i % PlazaData.LANES, now)
			end
			local moves = HubState.movesFor(hub, i, now)
			if #moves > 0 then
				bytes += buffer.len(PlazaCodec.pack(moves))
			end
		end
	end
	return {
		["server.memory"] = (tonumber(kilobytes) :: number) / 1024,
		["server.load"] = tonumber(ms) :: number,
		["server.replay"] = total / 10,
		["server.worst"] = worst,
		["server.rush"] = total / 10 * 20,
		["server.hub"] = (os.clock() - began) * 1000 / TICKS,
		["server.plaza"] = bytes / PEOPLE / (TICKS / 6) / 1000,
		["server.profile"] = #serde.encode("json", States.get("everything").profile) / 1000,
	}
end

---------------------------------------------------------------------------

-- The budgets these values break by more than `slack` (1.25 is a quarter), as text.
function Scenes.over(values: Values, slack: number): { string }
	local out = {}
	for _, budget in Budgets do
		local value = values[budget.id]
		if value and budget.limit and value > budget.limit * slack then
			table.insert(
				out,
				string.format("%s: %.4g %s, the budget is %.4g", budget.id, value, budget.unit, budget.limit)
			)
		end
	end
	return out
end

return Scenes
