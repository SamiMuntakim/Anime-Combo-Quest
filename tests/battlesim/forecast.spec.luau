--!strict
-- The chain forecast on targets, and the end-of-battle summary.

local BattleSim = require("../../src/shared/BattleSim")
local BattleStats = require("../../src/client/Battle/BattleStats")
local F = require("../lib/Fixtures")
local Snapshot = require("../../src/shared/Content/Snapshot")

local TEAM_A = { "yellow_flash", "crimson_crow", "lightning_avenger", "orange_fox_ninja" }
local TEAM_B = { "limitless_frost", "crimson_crow", "orange_fox_ninja", "lightning_avenger" }

return function(t)
	t.describe("Forecast", function()
		t.it("matches the real chain and is close to the real damage", function()
			local teamA = Snapshot.team({ "gale_ronin", "flame_fist", "iron_monk", "venom_shade" })
			local state = BattleSim.new(teamA, F.dummies(4), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local forecast = BattleSim.forecast(state, "A1", "ATTACK", "B1")
			t.expect(table.concat(forecast.chasers, ",")).toBe("A2,A3,A4,A1")
			local dealt = 0
			for _, e in F.ofType(BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }), "HIT_LANDED") do
				dealt += if e.target == "B1" then e.damage else 0
			end
			t.expect(math.abs(forecast.damage - dealt) < dealt * 0.5).toBe(true)
		end)

		t.describe("a team combo is announced only if it would come", function()
			-- Launches the first of `hps`' enemies with everybody else ready to chase in turn.
			local function forecast(hps: { number }, chasers: { { string } }, passive: any?)
				local function kit(slot: string, launch: string?, trigger: string?)
					local effects: { any } = { { op = "DAMAGE", mult = 1 } }
					if launch then
						table.insert(effects, { op = "COMBO", state = launch })
					end
					return F.move(slot, { triggers = if trigger then { trigger } else nil, effects = effects })
				end
				local team = {}
				for i, chase in chasers do
					team[i] = F.unit({
						kit = { ATTACK = kit("ATTACK", "HIGH_FLOAT"), CHASE = kit("CHASE", chase[2], chase[1]) },
					})
				end
				local enemies = {}
				for i, hp in hps do
					enemies[i] = F.unit({ stats = { hp = hp }, passive = if i == 1 then passive else nil })
				end
				local state = BattleSim.new(team, enemies, 1, { manual = { A = true } })
				F.stepUntilAwaiting(state, "A1")
				local told = BattleSim.forecast(state, "A1", "ATTACK", "B1")
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
				t.expect(told.team).toBe(#F.ofType(events, "TEAM_FINISH") > 0)
				t.expect(#told.chasers).toBe(#F.ofType(events, "CHASE_TRIGGERED"))
				return told
			end
			local FOUR = {
				{ "LOW_FLOAT" },
				{ "HIGH_FLOAT", "KNOCKDOWN" },
				{ "KNOCKDOWN", "KNOCKBACK" },
				{ "KNOCKBACK" },
			}

			t.it("with all four in it", function()
				t.expect(forecast({ 5000, 5000 }, FOUR).team).toBe(true)
			end)

			t.it("not with three faces, one of them the starter's own", function()
				local told = forecast(
					{ 5000, 5000 },
					{ { "KNOCKBACK" }, { "HIGH_FLOAT", "KNOCKDOWN" }, { "KNOCKDOWN", "KNOCKBACK" }, { "LOW_FLOAT" } }
				)
				t.expect(table.concat(told.chasers, ",")).toBe("A2,A3,A1")
				t.expect(told.team).toBe(false)
			end)

			t.it("not when the chain is the end of the last enemy", function()
				t.expect(forecast({ 350 }, FOUR).team).toBe(false)
			end)

			t.it("and an enemy who can't be launched says so", function()
				t.expect(forecast({ 5000 }, FOUR).noLaunch).toBe(false)
				local told = forecast({ 5000 }, FOUR, { id = "p", name = "p", immuneComboStates = { "HIGH_FLOAT" } })
				t.expect(told.noLaunch).toBe(true)
				t.expect(told.team).toBe(false)
			end)
		end)

		t.it("leaves the battle untouched", function()
			local function play(peek: boolean): string
				local state = BattleSim.new(Snapshot.team(TEAM_A), Snapshot.team(TEAM_B), 5, { manual = { A = true } })
				local out = {}
				local events, awaiting = BattleSim.step(state)
				while state.phase ~= "ENDED" do
					for _, e in events do
						table.insert(out, `{e.type}{e.target or ""}{e.damage or ""}{e.hp or ""}`)
					end
					local input = nil
					if awaiting then
						input = BattleSim.suggest(state, awaiting.unitId)
						for _, action in if peek then awaiting.actions else {} do
							for _, id in action.targets do
								BattleSim.forecast(state, awaiting.unitId, action.slot, id)
							end
						end
					end
					events, awaiting = BattleSim.step(state, input)
				end
				return table.concat(out, " ")
			end
			t.expect(play(true)).toBe(play(false))
		end)
	end)

	t.describe("Battle summary", function()
		t.it("files damage under the move or status that dealt it", function()
			local stats = BattleStats.new()
			local function hit(attacker: string, target: string, hp: number)
				stats:add({ type = "HIT_LANDED", attacker = attacker, target = target, hp = hp, shieldAbsorbed = 0 })
			end
			stats:add({
				type = "BATTLE_START",
				units = { { id = "A1", hp = 100 }, { id = "A2", hp = 100 }, { id = "B1", hp = 100 } },
			})
			stats:add({ type = "ACTION_CAST", caster = "A1", slot = "SKILL" })
			hit("A1", "B1", 90)
			stats:add({ type = "STATUS_APPLIED", target = "B1", status = "BURN", source = "A1" })
			stats:add({ type = "CHASE_TRIGGERED", chaser = "A2" })
			hit("A2", "B1", 70)
			stats:add({ type = "COUNTERATTACK_TRIGGERED", unit = "B1" })
			hit("B1", "A1", 95)
			stats:add({ type = "STATUS_TICK", target = "B1", status = "BURN", hp = 40, shieldAbsorbed = 0 })
			t.expect(stats.lines.A1.sources.SKILL).toBe(10)
			t.expect(stats.lines.A1.sources.BURN).toBe(30)
			t.expect(stats.lines.A2.sources.CHASE).toBe(20)
			t.expect(stats.lines.B1.sources.COUNTER).toBe(5)
		end)

		t.it("credits every point of HP lost to someone", function()
			for seed = 1, 20 do
				local state, log = BattleSim.run(Snapshot.team(TEAM_A), Snapshot.team(TEAM_B), seed)
				local stats = BattleStats.new()
				local longest, healed, absorbed, start = 0, 0, 0, 0
				for _, e in log do
					stats:add(e)
					if e.type == "CHAIN_END" then
						longest = math.max(longest, e.comboCount)
					elseif e.type == "HEAL_APPLIED" then
						healed += e.amount
					elseif e.type == "BATTLE_START" then
						for _, unit in e.units do
							start += unit.hp
						end
					end
					absorbed += e.shieldAbsorbed or 0
				end
				local left, damage, kills, dead = 0, 0, 0, 0
				for id, unit in state.units do
					left += unit.hp
					dead += if unit.alive then 0 else 1
					damage += stats.lines[id].damage
					kills += stats.lines[id].kills
					local split = 0
					for source, amount in stats.lines[id].sources do
						t.expect(table.find(BattleStats.SOURCES, source) ~= nil).toBe(true)
						split += amount
					end
					t.expect(split).toBe(stats.lines[id].damage)
				end
				t.expect(kills).toBe(dead)
				t.expect(if stats.chain then stats.chain.hits else 0).toBe(longest)
				-- Last stands put a unit back on 1 HP, so allow a few points.
				t.expect(math.abs(start + healed + absorbed - left - damage) <= 16).toBe(true)
			end
		end)
	end)
end
