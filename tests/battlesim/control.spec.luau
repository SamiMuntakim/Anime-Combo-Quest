--!strict
-- Freeze, Sleep and Mark: when they end, what they add, and what Auto makes of them.

local BattleSim = require("../../src/shared/BattleSim")
local F = require("../lib/Fixtures")
local Passives = require("../../src/shared/Data/Passives")
local Statuses = require("../../src/shared/BattleSim/Statuses")
local Units = require("../../src/shared/Data/Units")

local MANUAL = { manual = { A = true, B = true } }

local function give(state: any, id: string, status: string, fields: any?)
	Statuses.apply(state, state.units[id], status :: any, fields or { sourceId = "A1" })
end

local function attack(state: any, unitId: string, targetId: string): { any }
	F.stepUntilAwaiting(state, unitId)
	return (BattleSim.step(state, { slot = "ATTACK", targetId = targetId }))
end

local function launcher(): any
	return F.unit({
		kit = {
			ATTACK = F.move("ATTACK", {
				effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "HIGH_FLOAT" } },
			}),
		},
	})
end

local function chaser(): any
	return F.unit({ kit = { CHASE = F.move("CHASE", { triggers = { "HIGH_FLOAT" } }) } })
end

return function(t)
	t.describe("Freeze", function()
		t.it("costs a turn, then nothing that costs a turn lands for one more", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			give(state, "B1", "FREEZE")
			-- A1 has no way to pass, so its hit is taken back.
			local frozen = table.clone(state.units.B1.statuses.FREEZE :: any)
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			state.units.B1.statuses.FREEZE = frozen
			t.expect(#F.ofType(BattleSim.step(state), "FREEZE_SKIPPED_TURN")).toBe(1)
			t.expect(state.units.B1.statuses.FREEZE).toBe(nil)
			for _, status in { "STUN", "CHARM", "FREEZE", "SLEEP" } do
				give(state, "B1", status)
				t.expect((state.units.B1.statuses :: any)[status]).toBe(nil)
			end
		end)

		t.it("shatters under the next move for half as much damage again, and is over", function()
			local state = BattleSim.new(F.dummies(2), F.dummies(1), 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			give(state, "B1", "FREEZE")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(F.ofType(events, "HIT_LANDED")[1].damage).toBe(150)
			t.expect(F.ofType(events, "STATUS_BROKEN")[1].status).toBe("FREEZE")
			local after = F.stepUntilAwaiting(state, "B1") -- it can act again
			t.expect(#F.ofType(after, "FREEZE_SKIPPED_TURN")).toBe(0)
			BattleSim.step(state, { slot = "ATTACK", targetId = "A1" })
			t.expect(F.ofType(attack(state, "A2", "B1"), "HIT_LANDED")[1].damage).toBe(100)
		end)

		t.it("stops chases and counterattacks; Burn doesn't break it", function()
			local state = BattleSim.new({ launcher(), chaser() }, F.dummies(1), 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			give(state, "A2", "FREEZE")
			give(state, "A2", "BURN", { value = 10 })
			t.expect(#BattleSim.previewChain(state, "A1", "ATTACK", "B1").chasers).toBe(0)
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(events, "CHASE_TRIGGERED")).toBe(0)
			BattleSim.step(state)
			t.expect(state.units.A2.statuses.FREEZE ~= nil).toBe(true)
		end)
	end)

	-- "Its next turn" is one that hasn't begun (CONTRACTS §1.2).
	t.describe("Losing the next turn", function()
		-- B1 answers every debuff by stopping whoever gave it.
		local function answering(status: string): any
			return F.unit({
				passive = {
					id = "test_answer",
					name = "Answer",
					onStatusReceived = { effects = { { op = "STATUS", status = status } } },
				},
			})
		end

		t.it("a unit stopped by an answer to its own turn's start acts, then loses the one after", function()
			for _, status in { "STUN", "CHARM", "FREEZE", "SLEEP" } do
				local beat = F.unit({
					passive = {
						id = "test_beat",
						name = "Beat",
						onTurns = {
							every = 1,
							effects = { { op = "STATUS", status = "ATTACK_DOWN", scope = "ENEMIES" } },
						},
					},
				})
				local state = BattleSim.new({ beat }, { answering(status) }, 1, MANUAL)
				F.stepUntilAwaiting(state, "A1")
				t.expect((state.units.A1.statuses :: any)[status] ~= nil).toBe(true)
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
				t.expect(#F.ofType(events, "HIT_LANDED")).toBe(1)
				F.stepUntilAwaiting(state, "B1")
				-- B1 has no way to pass and would wake it.
				local held = (state.units.A1.statuses :: any)[status]
				BattleSim.step(state, { slot = "ATTACK", targetId = "A1" });
				(state.units.A1.statuses :: any)[status] = held
				local lost = F.ofType(BattleSim.step(state), `{status}_SKIPPED_TURN`)
				t.expect(#lost).toBe(1)
				t.expect(lost[1].unit).toBe("A1")
			end
		end)

		t.it("one stopped while its Burn ticks loses this very turn", function()
			local state = BattleSim.new({
				F.unit({
					stats = { hp = 1000 },
					passive = {
						id = "test_burnt",
						name = "Burnt",
						phases = {
							{
								below = 0.995,
								name = "Ice Bath",
								effects = { { op = "STATUS", status = "FREEZE", scope = "SELF" } },
							},
						},
					},
				}),
			}, F.dummies(1), 1, MANUAL)
			give(state, "A1", "BURN", { value = 10 })
			local events = BattleSim.step(state)
			t.expect(#F.ofType(events, "FREEZE_SKIPPED_TURN")).toBe(1)
		end)

		t.it("nothing in the game stops a unit in the middle of its turn yet", function()
			-- Only enemies do something on a beat, and no hero has an answer that stops them.
			-- If this fails, look at the fights that hero is in.
			local stops = { STUN = true, CHARM = true, FREEZE = true, SLEEP = true }
			for _, id in Units.order do
				local passive: any = Passives[Units.byId[id].passive]
				assert(passive and not passive.onTurns, id)
				for _, hook in { passive.onStatusReceived, passive.onAllyDefeated, passive.onChained } do
					for _, effect in (hook :: any).effects or hook do
						assert(not stops[effect.status], id)
					end
				end
				for _, phase in passive.phases or {} do
					for _, effect in phase.effects or {} do
						assert(not stops[effect.status], id)
					end
				end
			end
		end)
	end)

	t.describe("Sleep", function()
		t.it("costs two turns if nobody hits", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(2), 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			give(state, "B1", "SLEEP")
			local skipped = {}
			for _ = 1, 3 do
				for _, e in attack(state, "A1", "B2") do
					table.insert(skipped, e)
				end
				local events = BattleSim.step(state)
				table.move(events, 1, #events, #skipped + 1, skipped)
			end
			local turns = F.ofType(skipped, "SLEEP_SKIPPED_TURN")
			t.expect(#turns).toBe(2)
			t.expect(turns[1].turns).toBe(1)
			t.expect(turns[2].turns).toBe(nil)
		end)

		t.it("ends with a hit, without extra damage, but not with Poison", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(2), 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			give(state, "B1", "SLEEP")
			give(state, "B1", "POISON")
			BattleSim.step(state, { slot = "ATTACK", targetId = "B2" })
			BattleSim.step(state)
			t.expect(state.units.B1.statuses.SLEEP ~= nil).toBe(true)
			local events = attack(state, "A1", "B1")
			t.expect(F.ofType(events, "HIT_LANDED")[1].damage).toBe(100)
			t.expect(state.units.B1.statuses.SLEEP).toBe(nil)
		end)
	end)

	t.describe("Mark", function()
		t.it("waits for a chase, adds to it once, and is used up", function()
			local state = BattleSim.new({ launcher(), chaser(), F.unit() }, F.dummies(1), 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			give(state, "B1", "MARK", { sourceId = "A1", duration = 9 })
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			local hits = F.ofType(events, "HIT_LANDED")
			t.expect(hits[1].damage).toBe(100)
			t.expect(hits[2].damage).toBe(140)
			t.expect(F.ofType(events, "STATUS_BROKEN")[1].by).toBe("A2")
			t.expect(state.units.B1.statuses.MARK).toBe(nil)
		end)

		t.it("takes its strength from the move", function()
			local state = BattleSim.new({ launcher(), chaser() }, F.dummies(1), 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			give(state, "B1", "MARK", { sourceId = "A1", value = 1 })
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(F.ofType(events, "HIT_LANDED")[2].damage).toBe(200)
		end)
	end)

	t.describe("Freeze, Sleep and Mark together", function()
		t.it("are cleansed after Stun, hard control first", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1, MANUAL)
			for _, status in { "MARK", "SLEEP", "ATTACK_DOWN", "FREEZE", "STUN" } do
				give(state, "B1", status)
			end
			local order = {}
			while Statuses.cleanse(state, state.units.B1, 1) > 0 do
				table.insert(order, state.events[#state.events].status)
			end
			t.expect(table.concat(order, " ")).toBe("STUN FREEZE SLEEP MARK ATTACK_DOWN")
		end)

		-- Who Auto hits when B1 has `status`. B1 has the least HP, so it is the usual choice.
		local function target(status: string?, slot: string, a: { any }?): string?
			local enemies = { F.unit({ stats = { hp = 50000 } }), F.unit() }
			local state = BattleSim.new(a or F.dummies(1), enemies, 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			if status then
				give(state, "B1", status)
			end
			state.units.A1.cooldowns.SKILL = if slot == "SKILL" then 0 else 1
			local input = BattleSim.suggest(state, "A1")
			t.expect(input.slot).toBe(slot)
			return input.targetId
		end

		t.it("Auto lets sleepers sleep and breaks ice with big moves only", function()
			t.expect(target(nil, "ATTACK")).toBe("B1")
			t.expect(target("SLEEP", "ATTACK")).toBe("B2")
			t.expect(target("SLEEP", "SKILL")).toBe("B2")
			t.expect(target("FREEZE", "ATTACK")).toBe("B2")
			t.expect(target("FREEZE", "SKILL")).toBe("B1")
		end)

		t.it("Auto brings a chain to a Mark, and `aim` can look for it", function()
			local enemies = { F.unit(), F.unit({ stats = { hp = 50000 } }) }
			for _, aim in { false, true } do
				local team = { launcher(), chaser() }
				if aim then
					team = { F.unit({ kit = { ATTACK = F.move("ATTACK", { aim = "MARKED" }) } }) }
				end
				local state = BattleSim.new(team, enemies, 1, MANUAL)
				F.stepUntilAwaiting(state, "A1")
				state.units.A1.cooldowns.SKILL = 1
				t.expect(BattleSim.suggest(state, "A1").targetId).toBe("B2")
				give(state, "B1", "MARK")
				t.expect(BattleSim.suggest(state, "A1").targetId).toBe("B1")
			end
		end)

		t.it("Auto keeps a move on everyone while half of them sleep", function()
			local caster = F.unit({ kit = { SKILL = F.move("SKILL", { target = "AOE_ENEMY" }) } })
			t.expect(target("SLEEP", "SKILL", { F.unit() })).toBe("B2")
			local state = BattleSim.new({ caster }, F.dummies(2), 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			t.expect(BattleSim.suggest(state, "A1").slot).toBe("SKILL")
			give(state, "B1", "SLEEP")
			t.expect(BattleSim.suggest(state, "A1").slot).toBe("ATTACK")
		end)

		t.it("Auto doesn't waste a Freeze on someone who can't be frozen", function()
			local freezer = F.unit({
				kit = {
					ATTACK = F.move("ATTACK", {
						effects = { { op = "DAMAGE", mult = 1 }, { op = "STATUS", status = "FREEZE" } },
					}),
				},
			})
			t.expect(target("STUN_IMMUNE", "ATTACK", { freezer })).toBe("B2")
			t.expect(target("STUN", "ATTACK", { freezer })).toBe("B2")
		end)
	end)
end
