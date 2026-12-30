--!strict
-- What skill is worth.
--   lune run tools/skill_gap [battles=60] [all]   thinking for yourself, against Auto
--   lune run tools/skill_gap order                the order of a team, against the story
--   lune run tools/skill_gap stage [battles] [share] <stage>...   thinking, in the story
-- `all` adds the upcoming units (Data/Units).
-- Thinking: side A tries every legal action, rolls each forward a few rounds with
-- the normal AI, and keeps the best. Side B is plain Auto. Compared with Auto vs
-- Auto on the same seeds. In the story three teams of tests/lib/Panel play at `share`
-- of the power the stage asks for (0.85): at all of it Auto wins nearly always.

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Ladder = require("../tests/lib/Ladder")
local Panel = require("../tests/lib/Panel")
local Profile = require("../src/shared/Meta/Profile")
local Snapshot = require("../src/shared/Content/Snapshot")
local Stages = require("../src/shared/Data/Stages")
local Units = require("../src/shared/Data/Units")

local BATTLES = tonumber(process.args[1]) or 60
local LOOKAHEAD_TURNS = if process.args[1] == "stage" then 48 else 16 -- the story: to the end
local ROLLOUTS = 3
local SHIELD = BattleSim.Config.SECOND_SIDE_SHIELD

---------------------------------------------------------------------------
-- Order
---------------------------------------------------------------------------

local ORDER_TEAMS = {
	{ name = "Crew", units = Ladder.CREW },
	{ name = "Starters", units = Profile.STARTERS },
	{ name = "With summons", units = { "gale_ronin", "crimson_crow", "shrine_tyrant", "jade_empress" } },
}
local ORDER_STAGES = { "s1-06", "s1-08", "s1-10", "s2-04", "s2-09", "s2-10" }

local function orders(units: { string }): { { string } }
	if #units <= 1 then
		return { table.clone(units) }
	end
	local out = {}
	for i, first in units do
		local rest = table.clone(units)
		table.remove(rest, i)
		for _, order in orders(rest) do
			table.insert(order, 1, first)
			table.insert(out, order)
		end
	end
	return out
end

if process.args[1] == "order" then
	for _, team in ORDER_TEAMS do
		local rows = {}
		for _, order in orders(team.units) do
			local needs = 0
			for _, stageId in ORDER_STAGES do
				local stage = Stages.get(stageId) :: any
				local step = Ladder.stepFor(order, stage.power)
				needs += Ladder.needs(Ladder.team(order, step), stage, 20) / #ORDER_STAGES
			end
			table.insert(rows, { order = table.concat(order, " > "), needs = needs })
		end
		table.sort(rows, function(a, b)
			return a.needs < b.needs
		end)
		local best, worst = rows[1], rows[#rows]
		print(
			string.format("%s: the best order beats %.0f%% more stats", team.name, (worst.needs / best.needs - 1) * 100)
		)
		print(`  best   {best.order}`)
		print(`  worst  {worst.order}`)
	end
	process.exit(0)
end

---------------------------------------------------------------------------
-- Thinking
---------------------------------------------------------------------------

local everyone = table.clone(Units.roster)
if table.find(process.args, "all") then
	table.move(Units.upcoming, 1, #Units.upcoming, #everyone + 1, everyone)
end

-- A random formation of the playable roster for each battle.
local function formation(rng: any): { string }
	local pool = table.clone(everyone)
	local ids = {}
	for _ = 1, 4 do
		table.insert(ids, table.remove(pool, BattleSim.Rng.int(rng, 1, #pool)))
	end
	return ids
end

local function score(state: any): number
	local total = 0
	for id, unit in state.units do
		local value = if unit.alive then 0.35 + unit.hp / unit.maxHp else 0
		total += if string.sub(id, 1, 1) == "A" then value else -value
	end
	return total
end

local stats = { same = 0, total = 0 }

local function think(state: any, awaiting: any): any
	local auto = BattleSim.suggest(state, awaiting.unitId)
	local best, bestScore = auto, -math.huge
	for _, action in awaiting.actions do
		local targets = if #action.targets > 0 then action.targets else { false }
		for _, target in targets :: { any } do
			local input = { slot = action.slot, targetId = target or nil }
			local sum = 0
			for r = 1, ROLLOUTS do
				local copy = BattleSim.fork(state, r * 7919) -- the player can't see future rolls
				BattleSim.step(copy, input)
				copy.options = { opener = copy.options.opener, field = copy.options.field }
				for _ = 1, LOOKAHEAD_TURNS do
					if copy.phase == "ENDED" then
						break
					end
					BattleSim.step(copy)
				end
				sum += score(copy)
			end
			if sum > bestScore then
				best, bestScore = input, sum
			end
		end
	end
	stats.total += 1
	if best.slot == auto.slot and best.targetId == auto.targetId then
		stats.same += 1
	end
	return best
end

local STAGE_TEAMS = { "Starters", "Summons", "Foxtide" }

-- Auto and the thinking player on the same stage, with the same seeds.
local function story(stageId: string, battles: number, share: number)
	local stage = Stages.get(stageId) :: any
	local enemies = Snapshot.enemies(stage)
	local cells = {}
	for _, entry in Panel do
		if not table.find(STAGE_TEAMS, entry.name) then
			continue
		end
		local team = Ladder.exact(entry.units, stage.power * share)
		local auto, smart = 0, 0
		for seed = 1, battles do
			local options: any = {
				opener = "A",
				secondSideShield = if stage.modifier then stage.modifier.shield else nil,
				field = stage.field,
			}
			auto += if BattleSim.run(team, enemies, seed * 7919, options).winner == "A" then 1 else 0
			options.manual = { A = true }
			local state = BattleSim.new(team, enemies, seed * 7919, options)
			local input: any = nil
			while state.phase ~= "ENDED" do
				local _, awaiting = BattleSim.step(state, input)
				input = if awaiting then think(state, awaiting) else nil
			end
			smart += if state.winner == "A" then 1 else 0
		end
		table.insert(
			cells,
			string.format("%s %3d%% > %3d%%", entry.name, auto / battles * 100 + 0.5, smart / battles * 100 + 0.5)
		)
	end
	print(string.format("%-7s %-20s %s", stageId, stage.name, table.concat(cells, "   ")))
end

if process.args[1] == "stage" then
	local battles, share = tonumber(process.args[2]) or 20, tonumber(process.args[3]) or 0.85
	print(string.format("wins at %d%% of the power asked: Auto > thinking", share * 100))
	for i = 2, #process.args do
		if Stages.get(process.args[i]) then
			story(process.args[i], battles, share)
		end
	end
	process.exit(0)
end

for _, opener in { "A", "B" } do
	local smartWins, autoWins, rounds = 0, 0, 0
	for seed = 1, BATTLES do
		local rng = BattleSim.Rng.new(seed * 104729)
		local a, b = Snapshot.team(formation(rng)), Snapshot.team(formation(rng))
		local auto = BattleSim.run(a, b, seed, { opener = opener :: any, secondSideShield = SHIELD })
		autoWins += if auto.winner == "A" then 1 else 0

		local state =
			BattleSim.new(a, b, seed, { opener = opener :: any, secondSideShield = SHIELD, manual = { A = true } })
		local input: any = nil
		while state.phase ~= "ENDED" do
			local _, awaiting = BattleSim.step(state, input)
			input = if awaiting then think(state, awaiting) else nil
		end
		smartWins += if state.winner == "A" then 1 else 0
		rounds += state.round
	end
	print(
		`{opener} opens:  Auto wins {autoWins}/{BATTLES}   thinking player wins {smartWins}/{BATTLES}   ({rounds / BATTLES} rounds)`
	)
end
print(string.format("Thinking player agreed with Auto on %.0f%% of turns", stats.same / stats.total * 100))
