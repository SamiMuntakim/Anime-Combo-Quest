--!strict
-- Enemy passives, boss phases and battlefield rules in the content, and the examples of
-- docs/01-gameplay/enemy-toolbox.md: they have to be right, because they get copied.

local fs = require("@lune/fs")
local luau = require("@lune/luau")

local BattleSim = require("../../src/shared/BattleSim")
local Mobs = require("../../src/shared/Data/Mobs")
local Moves = require("../../src/shared/Data/Moves")
local Phases = require("../../src/shared/BattleSim/Phases")
local Rules = require("../lib/ToolboxRules")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Stages = require("../../src/shared/Data/Stages")

local GUIDE = "docs/01-gameplay/enemy-toolbox.md"

local function report(problems: { string })
	if #problems > 0 then
		error("\n      " .. table.concat(problems, "\n      "))
	end
end

-- The guide's ```lua blocks: `passive = { ... },` and the like, as tables.
local function examples(): { any }
	local out = {}
	local guide = string.gsub(fs.readFile(GUIDE), "\r\n", "\n") -- git writes these on Windows
	for block in string.gmatch(guide, "```lua\n(.-)```") do
		local chunk = luau.load(`return \{\n{block}\n}`) :: any
		table.insert(out, chunk())
	end
	return out
end

return function(t)
	t.describe("Enemy toolbox content", function()
		t.it("every mob's passive is spelt right and does what it says", function()
			local problems = {}
			for _, id in Mobs.order do
				local passive = Mobs.byId[id].passive
				for _, line in if passive then Rules.passive(passive, Moves) else {} do
					table.insert(problems, `{id}: {line}`)
				end
			end
			report(problems)
		end)

		t.it("every stage's battlefield is right, and every enemy can be beaten", function()
			local problems, fields = {}, {} :: { [string]: any }
			local all = table.clone(Stages.chapters)
			table.move(Stages.hard, 1, #Stages.hard, #all + 1, all)
			for _, chapter in all do
				for _, stageId in chapter.stages do
					local stage = Stages.get(stageId) :: Stages.StageDef
					local field = stage.field
					local lines: { string } = if field then Rules.field(field) else {}
					if field then
						local known = fields[field.id]
						if known and known.name ~= field.name then
							table.insert(lines, `field {field.id} is also called {known.name}`)
						end
						fields[field.id] = field
					end
					local team = {}
					for i, enemy in stage.enemies do
						team[i] = Mobs.byId[enemy.unitId] or { id = enemy.unitId }
					end
					for _, line in Rules.lineup(team, Moves) do
						table.insert(lines, line)
					end
					for _, line in lines do
						table.insert(problems, `{stageId}: {line}`)
					end
				end
			end
			report(problems)
		end)

		t.it("no move breaks its own ice or wakes who it put to sleep", function()
			for id, move in Moves do
				local down = false
				for _, e in move.effects do
					if e.op == "DAMAGE" and down then
						error(`{id}: put DAMAGE before FREEZE or SLEEP`)
					end
					down = down or e.op == "STATUS" and (e.status == "FREEZE" or e.status == "SLEEP")
				end
			end
		end)

		t.it("finds the usual mistakes", function()
			local function count(list: { string }): number
				return #list
			end
			local function passive(fields: any): number
				fields.id, fields.name, fields.text = "x", "X", "X."
				return count(Rules.passive(fields, Moves))
			end
			t.expect(passive({})).toBe(0)
			t.expect(passive({ onAllyDefeat = {} })).toBe(1)
			t.expect(passive({ onTurns = { every = 2, effects = { { op = "DAMAGE", mult = 1 } } } })).toBe(1)
			t.expect(passive({ onTurns = { every = 2, effects = { { op = "DAMAGE", mult = 1, scope = "ENEMIES" } } } }))
				.toBe(0)
			t.expect(passive({ phases = { { below = 0.3, name = "A", moves = { SKILL = "nope" } } } })).toBe(1)
			t.expect(passive({
				phases = { { below = 0.3, name = "A", effects = { { op = "CLEANSE" } } }, { below = 0.6, name = "B" } },
			})).toBe(2)
			t.expect(passive({ immuneStatuses = { "FROZEN" } })).toBe(1)
			local pulse = { on = "ALL", effects = { { op = "DAMAGE", mult = 0.1 } } }
			t.expect(count(Rules.field({ id = "f", name = "F", text = "F.", pulses = { pulse } }))).toBe(1)
			local shy = { id = "shy", passive = { immuneWhile = {} } }
			t.expect(count(Rules.lineup({ shy, shy }, Moves))).toBe(2)
			t.expect(count(Rules.lineup({ shy, { id = "plain" } }, Moves))).toBe(0)
			t.expect(count(Rules.lineup({ { id = "a", passive = { protects = { ally = "b", share = 1 } } } }, Moves)))
				.toBe(1)
		end)

		t.it("the guide's examples are right and work in a battle", function()
			local seen = 0
			for i, example in examples() do
				local passive, field = example.passive, example.field
				local list = if passive then Rules.passive(passive, Moves) elseif field then Rules.field(field) else {}
				for n, line in list do
					list[n] = `example {i}: {line}`
				end
				report(list)
				seen += if passive or field then 1 else 0
				local extra = example.effects -- of a move
				for seed = 1, 20 do
					local team = Snapshot.team(
						{ "redwake_guard", "redwake_captain", "redwake_deckhand", "duskveil_umbra" },
						{ level = 10 }
					)
					if passive then
						team[2].passive = Phases.resolve(passive, Moves)
					end
					if extra then
						team[2].kit.ATTACK = table.clone(team[2].kit.ATTACK)
						team[2].kit.ATTACK.effects = extra
					end
					local heroes = Snapshot.team(
						{ "yellow_flash", "crimson_crow", "iron_monk", "venom_shade" },
						{ level = 10 }
					)
					local state = BattleSim.run(heroes, team, seed, { field = field })
					t.expect(state.phase).toBe("ENDED")
				end
			end
			t.expect(seen >= 12).toBe(true)
		end)
	end)
end
