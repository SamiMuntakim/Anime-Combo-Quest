--!strict
-- Pictures of moments of a real battle, without Studio: any boss phase, skill,
-- passive or battlefield pulse on demand. It fights the stage on Auto with seed after
-- seed until every moment has happened, then plays those battles on the real battle
-- screen, quickly up to each moment and at normal speed through it.
--
--   lune run tools/ui/preview/battle <stageId> [moment ...] [option=value ...]
--
-- moment  what to photograph; default is everything the enemies do:
--         start                     the line-up
--         move:<moveId>             a move of either side, the first time it is played
--         phase:<name>              a boss phase; "phase:" alone is every phase
--         passive:<name>            an enemy's trick going off
--         field:<name>              the battlefield at work
--         event:<TYPE>              any other battle event, such as event:UNIT_REVIVED
--         "list" prints the moments this stage has and stops. The start of a name is enough.
-- at      seconds into the moment, one picture each: at=0.2,0.5,0.9
--         Default: where the move lands, and 0.4 later.
-- device  desktop (default), phone, tablet, or all
-- team    unit,unit,unit,unit (default: the starters)
-- power   strength of the team, as a share of what the stage asks (default 1)
-- seed    only this battle, instead of searching
-- tips    1 plays it as a first try, with the stage's tip on screen
-- out     folder for the PNGs (default /tmp/acq-ui)
-- tag     goes in front of the file names

local fs = require("@lune/fs")
local process = require("@lune/process")
local task = require("@lune/task")

local BattleHost = require("../../../tests/lib/BattleHost")
local BattleSim = require("../../../src/shared/BattleSim")
local Ladder = require("../../../tests/lib/Ladder")
local Profile = require("../../../src/shared/Meta/Profile")
local StageData = require("../../../src/shared/Data/Stages")

local SEEDS = 40 -- tried at each strength
local STRENGTHS = { 1, 1.2, 0.85, 1.45, 0.7 } -- times `power`
local FRAME = 1 / 30
local AT_ONCE = 4 -- pictures being taken at the same time
local STARTED = { ACTION_CAST = true, CHASE_TRIGGERED = true, COUNTERATTACK_TRIGGERED = true, ECHO_TRIGGERED = true }

local options: { [string]: string } = {}
local words: { string } = {}
for _, arg in process.args do
	local key, value = string.match(arg, "^(%w+)=(.*)$")
	if key then
		options[key] = value :: string
	else
		table.insert(words, arg)
	end
end
local stageId = table.remove(words, 1)
local stage: any = if stageId then StageData.get(stageId) else nil
if not stage then
	print(`no stage "{stageId}"; try: lune run tools/ui/preview/battle s10-10 list`)
	process.exit(1)
end
local team = if options.team then string.split(options.team, ",") else Profile.STARTERS

-- What an event is called here, or nil if nobody asks for it.
local function momentOf(e: any): string?
	if STARTED[e.type] then
		return `move:{e.moveId}`
	elseif e.type == "PHASE_STARTED" then
		return `phase:{e.name}`
	elseif e.type == "FIELD_TRIGGERED" then
		return `field:{e.name}`
	elseif e.type == "PASSIVE_TRIGGERED" or e.type == "ITEM_TRIGGERED" then
		return if string.sub(e.unit, 1, 1) == "B" then `passive:{e.name}` else nil
	end
	return `event:{e.type}`
end

local function isEnemies(moment: string): boolean
	local moveId = string.match(moment, "^move:(.*)$")
	if moveId then
		for _, enemy in stage.enemies do
			local unitId = if type(enemy) == "table" then enemy.id or enemy.unitId else enemy
			if string.sub(moveId, 1, #unitId + 1) == unitId .. "_" then
				return true
			end
		end
		return false
	end
	return string.sub(moment, 1, 6) ~= "event:" or moment == "event:UNIT_REVIVED"
end

local function wants(moment: string): boolean
	if #words == 0 then
		return isEnemies(moment)
	end
	for _, word in words do
		if string.sub(moment, 1, #word) == word then
			return true
		end
	end
	return false
end

type Battle = { seed: number, team: any, moments: { string } }

local function newPage(device: string, battle: Battle?): any
	local page = BattleHost.page({
		state = "midgame",
		device = device,
		edit = function(state)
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
			if options.tips == "1" then
				p.story.stars[stageId] = nil
			end
		end,
	})
	local server = page.server
	local handle = server.handle
	server.handle = function(self: any, world: any, name: string, args: any): any
		local result = handle(self, world, name, args)
		if battle and name == "Battle.begin" and result.ok then
			result.data.seed, result.data.teamA = battle.seed, battle.team
		end
		return result
	end
	return page
end

-- The same battle the screen will play: Auto asks the sim for its moves.
local function moments(ticket: any, teamA: any, seed: number): { string }
	local state = BattleSim.new(teamA, ticket.teamB, seed, ticket.options)
	local found, seen = {}, {}
	local events, awaiting = BattleSim.step(state)
	while true do
		for _, e in events do
			local moment = momentOf(e)
			if moment and not seen[moment] then
				seen[moment] = true
				table.insert(found, moment)
			end
		end
		if state.phase == "ENDED" then
			return found
		end
		events, awaiting = BattleSim.step(state, if awaiting then BattleSim.suggest(state, awaiting.unitId) else nil)
	end
end

-- Ladder.exact gives broken numbers, which no player ever sees.
local function strong(power: number): any
	local out = Ladder.exact(team, power)
	for _, unit in out do
		unit.stats.hp, unit.stats.atk = math.floor(unit.stats.hp), math.floor(unit.stats.atk)
	end
	return out
end

-- Battles that have everything wanted between them, few of them.
local function search(): ({ Battle }, { [string]: boolean })
	local first = newPage("desktop")
	local ticket: any = first.server:handle(first.world, "Battle.begin", { stageId = stageId }).data
	local power = stage.power * (tonumber(options.power) or 1)
	local tried: { Battle } = {}
	local open: { [string]: boolean } = {}
	local function try(teamA: any, seed: number)
		local battle = { seed = seed, team = teamA, moments = {} }
		for _, moment in moments(ticket, teamA, seed) do
			if wants(moment) or words[1] == "list" then
				table.insert(battle.moments, moment)
				open[moment] = true
			end
		end
		table.insert(tried, battle)
	end
	if options.seed then
		try(strong(power), tonumber(options.seed) :: number)
	else
		for _, strength in STRENGTHS do
			local teamA = strong(power * strength)
			for i = 1, SEEDS do
				try(teamA, i * 7919)
			end
		end
	end
	local all = table.clone(open)
	local picked = {}
	while next(open) do
		local best, most = nil :: Battle?, 0
		for _, battle in tried do
			local count = 0
			for _, moment in battle.moments do
				count += if open[moment] then 1 else 0
			end
			if count > most then
				best, most = battle, count
			end
		end
		local battle = best :: Battle
		local new = {}
		for _, moment in battle.moments do
			if open[moment] then
				open[moment] = nil
				table.insert(new, moment)
			end
		end
		table.insert(picked, { seed = battle.seed, team = battle.team, moments = new })
	end
	return picked, all
end

local out = options.out or "/tmp/acq-ui"
if not fs.isDir(out) then
	fs.writeDir(out)
end
local running, troubled = 0, false

local function shoot(page: any, name: string, device: string)
	local path = `{out}/{options.tag or ""}{stageId}-{name}-{device}.png`
	local take = page:capture(path)
	while running >= AT_ONCE do
		task.wait(0.05)
	end
	running += 1
	task.spawn(function()
		take()
		running -= 1
		print(path)
	end)
end

local function fileName(moment: string): string
	local name = string.gsub(moment, "^%a+:", "")
	return (string.gsub(string.gsub(name, "[^%w]+", "_"), "_$", ""))
end

local function photograph(battle: Battle, device: string)
	local page = newPage(device, battle)
	local world, Player = page.world, page:module("Battle/Player")
	local due: { { name: string, at: number } } = {}
	local left: { [string]: boolean } = {}
	for _, moment in battle.moments do
		left[moment] = true
	end
	local fast = true
	local opened = world.clock
	local busy = false -- a moment is on, so nothing hurries

	-- While it hurries nothing waits, and every animation is over as it begins.
	local Clock = page:module("Battle/Clock")
	local wait, animate = Clock.wait, Clock.animate
	Clock.wait = function(self: any, seconds: number)
		if not fast then
			wait(self, seconds)
		end
	end
	Clock.animate = function(self: any, duration: number, easing: any, update: (number) -> ()): any
		if fast then
			update(0)
		end
		return animate(self, if fast then 0 else duration, easing, update)
	end
	-- Runs `play`; if it is wanted, everything settles first and goes on slowly.
	local function watch(player: any, moment: string?, first: number, last: number, play: () -> any): any
		if moment and left[moment] then
			left[moment] = nil
			fast = false
			busy = true
			player.clock:wait(if world.clock - opened < 3 then 2.6 else 1) -- the stage's name goes by first
			local at = if options.at then string.split(options.at, ",") else { tostring(first), tostring(last) }
			for i, seconds in at do
				local offset = tonumber(seconds) :: number
				table.insert(due, { name = `{fileName(moment)}-{i}`, at = world.clock + offset })
			end
			table.sort(due, function(a, b)
				return a.at < b.at
			end)
		elseif not busy and not fast then
			fast = true
		end
		return play()
	end

	local playBeat, handle = Player.playBeat, Player.handle
	Player.playBeat = function(self: any, beat: any)
		local first = 0.4
		local clip = beat.clip
		if clip then
			local ms = 0
			for _, frame in clip.frames do
				if frame.hit then
					break
				end
				ms += frame.ms
			end
			first = ms / 1000 + 0.18
		end
		local moment = if beat.kind == "TEAM_FINISH" then "event:TEAM_FINISH" else `move:{beat.moveId}`
		return watch(self, moment, first, first + 0.4, function()
			return playBeat(self, beat)
		end)
	end
	Player.handle = function(self: any, e: any)
		if STARTED[e.type] then
			return handle(self, e)
		end
		return watch(self, momentOf(e), 0.25, 0.7, function()
			return handle(self, e)
		end)
	end

	if left.start or #words == 0 then
		left.start = nil
		fast, busy = false, true
		page:open("Battle", { stageId = stageId })
		page:step(if options.tips == "1" then 2 else 1.6)
		shoot(page, "start", device)
		busy = false
	else
		page:open("Battle", { stageId = stageId })
	end
	local relayout = world.relayout
	for _ = 1, 20000 do
		-- Nobody looks while it hurries.
		world.relayout = if fast and #due == 0
			then function(self: any)
				self.dirty = false
			end
			else relayout
		page:step(FRAME)
		if due[1] then
			if world.clock >= due[1].at then
				shoot(page, (table.remove(due, 1) :: any).name, device)
			end
			busy = #due > 0
		end
		if (next(left) == nil and not busy) or #world.errors > 0 or page:has("Results") then
			break
		end
	end
	world.relayout = relayout
	for moment in left do
		print(`  ! {moment} never came up on the screen`)
		troubled = true
	end
	for _, problem in page:problems() do
		-- The battle writes "text spills" for what floats past the edge; the pictures tell.
		print(`  ! {problem}`)
		troubled = troubled or string.sub(problem, 1, 5) == "error"
	end
end

local ok, err = xpcall(function()
	local battles, all = search()
	if words[1] == "list" then
		local names = {}
		for moment in all do
			table.insert(names, moment)
		end
		table.sort(names)
		print(table.concat(names, "\n"))
		return
	elseif next(all) == nil and words[1] ~= "start" then
		print("none of this happened in any battle; see: list")
		troubled = true
		return
	end
	if #battles == 0 then
		battles = { { seed = 7919, team = strong(stage.power), moments = { "start" } } }
	elseif table.find(words, "start") then
		table.insert(battles[1].moments, "start")
	end
	local devices = if options.device == "all"
		then { "desktop", "phone", "tablet" }
		else string.split(options.device or "desktop", ",")
	for _, device in devices do
		for _, battle in battles do
			photograph(battle, device)
		end
	end
	while running > 0 do
		task.wait(0.05)
	end
end, function(message)
	return `{message}\n{debug.traceback()}`
end)
if not ok then
	print(err)
end
process.exit(if ok and not troubled then 0 else 1)
