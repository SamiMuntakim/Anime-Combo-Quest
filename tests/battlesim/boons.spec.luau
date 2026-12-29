--!strict
-- Boons (Types.Boon): each rule on its own, what a chain with them looks like
-- beforehand, and that no pile of them can hang or crash a battle.

local BattleSim = require("../../src/shared/BattleSim")
local Boons = require("../../src/shared/BattleSim/Boons")
local Data = require("../../src/shared/Data/Margins")
local F = require("../lib/Fixtures")
local Mobs = require("../../src/shared/Data/Mobs")
local Replay = require("../../src/shared/Meta/Replay")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Statuses = require("../../src/shared/BattleSim/Statuses")
local Toolbox = require("../lib/Toolbox")
local Units = require("../../src/shared/Data/Units")

local Rng = BattleSim.Rng

local function launch(state: string): any
	return { effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = state } } }
end

-- Attacks launch into `state`; chases `after` that and launch into `into`.
local function fighter(state: string?, after: string?, into: string?, fields: any?): any
	local kit: any = {}
	if state then
		kit.ATTACK = F.move("ATTACK", launch(state))
	end
	local chase: any = if into then launch(into) else {}
	chase.triggers = if after then { after } else {}
	kit.CHASE = F.move("CHASE", chase)
	local unit = F.unit(fields)
	unit.kit.ATTACK = kit.ATTACK or unit.kit.ATTACK
	unit.kit.CHASE = if after then kit.CHASE else nil
	return unit
end

local function battle(team: { any }, boons: { any }, foes: { any }?): any
	for i, boon in boons do
		boon.id, boon.name = boon.id or `b{i}`, boon.name or "Boon"
	end
	local state =
		BattleSim.new(team, foes or F.dummies(1), 1, { manual = { A = true, B = true }, boons = { A = boons } })
	F.stepUntilAwaiting(state, "A1")
	return state
end

local function attack(state: any, target: string?): { any }
	return (BattleSim.step(state, { slot = "ATTACK", targetId = target or "B1" }))
end

-- Who chased, in order.
local function chasers(events: { any }): string
	local out = {}
	for _, e in F.ofType(events, "CHASE_TRIGGERED") do
		table.insert(out, e.chaser)
	end
	return table.concat(out, " ")
end

local function damage(events: { any }): { number }
	local out = {}
	for _, e in F.ofType(events, "HIT_LANDED") do
		table.insert(out, e.damage)
	end
	return out
end

-- The chain a boon makes is the one the preview promised.
local function chain(team: { any }, boons: { any }): (string, { any })
	local state = battle(team, boons)
	local promised = BattleSim.previewChain(state, "A1", "ATTACK", "B1").chasers
	local events = attack(state)
	local real = chasers(events)
	assert(real == table.concat(promised, " "), `previewed {table.concat(promised, " ")}, got {real}`)
	return real, events
end

return function(t)
	t.describe("Boons and chains", function()
		local two = { fighter("HIGH_FLOAT"), fighter(nil, "HIGH_FLOAT", "KNOCKDOWN"), fighter(nil, "LOW_FLOAT") }

		t.it("let a launch count as another one", function()
			t.expect((chain(two, {}))).toBe("A2")
			t.expect((chain(two, { { counts = { KNOCKDOWN = { "LOW_FLOAT" } } } }))).toBe("A2 A3")
		end)

		t.it("make a chase happen twice, weaker, without using up a chaser", function()
			local who, events = chain(two, { { again = { link = 1, mult = 0.5 } } })
			t.expect(who).toBe("A2 A2")
			t.expect(damage(events)).toEqual({ 100, 100, 50 })
			t.expect(#F.ofType(events, "BOON_TRIGGERED")).toBe(1)
			t.expect((chain(two, { { again = { last = true, mult = 1 } } }))).toBe("A2 A2")
			t.expect((chain(two, { { again = { every = 2, mult = 1 } } }))).toBe("A2")
		end)

		t.it("fill a gap with somebody whose chase doesn't fit", function()
			local none = { fighter("HIGH_FLOAT"), fighter(nil, "KNOCKDOWN", "HIGH_FLOAT"), fighter(nil, "KNOCKBACK") }
			t.expect((chain(none, {}))).toBe("")
			t.expect((chain(none, { { looseLinks = 1 } }))).toBe("A2")
			t.expect((chain(none, { { looseLinks = 2 } }))).toBe("A2 A3")
		end)

		t.it("give more chases a round, to everyone or one place", function()
			local loop = { fighter("HIGH_FLOAT"), fighter(nil, "HIGH_FLOAT", "HIGH_FLOAT") }
			t.expect((chain(loop, { { chases = { more = 2 } } }))).toBe("A2 A2 A2")
			t.expect((chain(loop, { { chases = { slot = 1, more = 2 } } }))).toBe("A2")
			t.expect((chain(loop, { { chases = { more = 2 }, chainLimit = 2 } }))).toBe("A2 A2")
		end)

		t.it("never make a chain longer than the cap", function()
			local loop = { fighter("HIGH_FLOAT"), fighter(nil, "HIGH_FLOAT", "HIGH_FLOAT") }
			local who = chain(loop, { { chases = { more = 99 } } })
			t.expect(#string.split(who, " ")).toBe(Boons.MOST)
		end)

		t.it("ask the last in line first", function()
			local both = { fighter("HIGH_FLOAT"), fighter(nil, "HIGH_FLOAT"), fighter(nil, "HIGH_FLOAT") }
			t.expect((chain(both, {}))).toBe("A2")
			t.expect((chain(both, { { reverse = true } }))).toBe("A3")
		end)

		t.it("let the helpless chase", function()
			for _, awake in { false, true } do
				local state = battle(two, { { awake = awake } })
				Statuses.apply(state, state.units.A2, "STUN", { sourceId = "B1" })
				t.expect(chasers(attack(state))).toBe(if awake then "A2" else "")
			end
		end)

		t.it("launch with moves that have no launch, unless the target can't be launched", function()
			local plain = { fighter(), fighter(nil, "KNOCKDOWN") }
			t.expect((chain(plain, {}))).toBe("")
			local rule = { { launch = { slot = "ATTACK", state = "KNOCKDOWN" } } }
			local who, events = chain(plain, rule)
			t.expect(who).toBe("A2")
			t.expect(#F.ofType(events, "COMBO_STATE_APPLIED")).toBe(1)
			local heavy = F.unit({ passive = { id = "x", name = "X", text = "", immuneToStates = { "KNOCKDOWN" } } })
			local state = battle(plain, rule, { heavy })
			if BattleSim.previewChain(state, "A1", "ATTACK", "B1").chasers[1] == nil then
				t.expect(chasers(attack(state))).toBe("")
			end
		end)

		t.it("go on with the next enemy when one falls", function()
			local weak = function(): { any }
				return { F.unit({ stats = { hp = 50 } }), F.unit(), F.unit() }
			end
			local state = battle(two, {}, weak())
			t.expect(chasers(attack(state))).toBe("")
			state = battle(two, { { leap = true, hits = { { leapt = true, bonus = 1 } } } }, weak())
			local events = attack(state)
			t.expect(chasers(events)).toBe("A2")
			t.expect(F.ofType(events, "CHASE_TRIGGERED")[1].target).toBe("B2")
			t.expect(damage(events)[2]).toBe(200)
			t.expect(state.units.B2.comboState).toBe(nil)
		end)
	end)

	t.describe("Boons and hits", function()
		local loop = {
			fighter("HIGH_FLOAT", nil, nil, { element = "LIGHT" }),
			fighter(nil, "HIGH_FLOAT", "HIGH_FLOAT"),
			fighter(nil, "HIGH_FLOAT", "HIGH_FLOAT"),
			fighter(nil, "HIGH_FLOAT", "HIGH_FLOAT"),
		}
		local function hits(rule: any, prepare: ((any) -> ())?): { number }
			local state = battle(loop, { { hits = { rule } } })
			if prepare then
				prepare(state)
			end
			local all = damage(attack(state))
			if #all > 4 then
				table.remove(all) -- the finishing hit of a team combo
			end
			return all
		end

		t.it("grow with the chain, the elements in it and the debuffs on the target", function()
			t.expect(hits({ slot = "CHASE", per = "LINK", bonus = 0.5 })).toEqual({ 100, 100, 150, 200 })
			t.expect(hits({ slot = "CHASE", from = 3, bonus = 1 })).toEqual({ 100, 100, 100, 200 })
			t.expect(hits({ slot = "CHASE", per = "ELEMENT", bonus = 0.1 })).toEqual({ 100, 110, 120, 120 })
			t.expect(hits({ per = "DEBUFF", bonus = 0.1 }, function(state)
				Statuses.apply(state, state.units.B1, "SILENCE", { sourceId = "A1" })
				Statuses.apply(state, state.units.B1, "ATTACK_DOWN", { sourceId = "A1" })
			end)).toEqual({ 120, 120, 120, 120 })
		end)

		t.it("ask where the hitter stands and what is on the target", function()
			t.expect(hits({ slot = "ATTACK", bonus = 0.3 })).toEqual({ 130, 100, 100, 100 })
			t.expect(hits({ row = "BACK", bonus = 1 })).toEqual({ 100, 200, 100, 200 })
			t.expect(hits({ vs = "SILENCE", bonus = 1 })).toEqual({ 100, 100, 100, 100 })
			t.expect(hits({ crit = 1, slot = "CHASE" })).toEqual({ 100, 150, 150, 150 })
		end)
	end)

	t.describe("Boons and moments", function()
		local boom = { { op = "SHIELD", scale = "MAX_HP", mult = 0.1, scope = "ALLIES", adds = true } }
		local team = { fighter("HIGH_FLOAT"), fighter(nil, "HIGH_FLOAT", "LOW_FLOAT"), fighter(nil, "LOW_FLOAT") }
		local function times(rule: any, foes: { any }?): number
			rule.effects = boom
			return #F.ofType(attack(battle(team, { { when = { rule } } }, foes)), "BOON_TRIGGERED")
		end

		t.it("answer to chases, launches, chains, actions and falling enemies", function()
			t.expect(times({ on = "LINK" })).toBe(2)
			t.expect(times({ on = "LINK", at = 2 })).toBe(1)
			t.expect(times({ on = "LINK", state = "LOW_FLOAT" })).toBe(1)
			t.expect(times({ on = "LAUNCH" })).toBe(1)
			t.expect(times({ on = "CHAIN", from = 2 })).toBe(1)
			t.expect(times({ on = "CHAIN", from = 3 })).toBe(0)
			t.expect(times({ on = "ACTION", slot = "ATTACK" })).toBe(1)
			t.expect(times({ on = "ACTION", slot = "ULT" })).toBe(0)
			t.expect(times({ on = "KILL" })).toBe(0)
			t.expect(times({ on = "KILL" }, { F.unit({ stats = { hp = 50 } }), F.unit() })).toBe(1)
		end)

		t.it("answer when one of their own falls", function()
			local weak = { fighter("HIGH_FLOAT"), F.unit({ stats = { hp = 50 } }) }
			local state = battle(weak, { { when = { { on = "FALL", effects = boom } } } })
			attack(state)
			F.stepUntilAwaiting(state, "B1")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "A2" })
			t.expect(state.units.A2.alive).toBe(false)
			t.expect(#F.ofType(events, "BOON_TRIGGERED")).toBe(1)
		end)

		t.it("set the scene: HP left, Ults sooner, a Shield at the start", function()
			local hurt = F.unit()
			hurt.startShare = 0.25
			hurt.kit.ULT = F.move("ULT", { cooldown = 5, initialCooldown = 5 })
			local rules = { { sooner = { ULT = 2 }, when = { { on = "START", effects = boom } } } }
			local state = battle({ hurt }, rules)
			t.expect(state.units.A1.hp).toBe(25000)
			t.expect(state.units.A1.maxHp).toBe(100000)
			t.expect(state.units.A1.cooldowns.ULT).toBe(2) -- one of the 3 left has passed
			t.expect(state.units.A1.statuses.SHIELD ~= nil).toBe(true)
		end)

		t.it("carry a status from the target of a chase to others", function()
			local state = battle(team, { { spread = { status = "MARK", count = 1 } } }, F.dummies(3))
			Statuses.apply(state, state.units.B1, "MARK", { sourceId = "A1" })
			attack(state)
			t.expect(state.units.B1.statuses.MARK).toBe(nil)
			t.expect(state.units.B2.statuses.MARK ~= nil or state.units.B3.statuses.MARK ~= nil).toBe(true)
		end)
	end)

	t.describe("Any pile of boons", function()
		local pool = table.clone(Units.order)
		table.move(Mobs.order, 1, #Mobs.order, #pool + 1, pool)
		local gen = Rng.new(4242)

		local function team(from: { string }): any
			local left, ids = table.clone(from), {}
			for _ = 1, Rng.int(gen, 2, 4) do
				table.insert(ids, table.remove(left, Rng.int(gen, 1, #left)))
			end
			local out = Snapshot.team(ids, { level = Rng.int(gen, 1, 40), awakening = Rng.int(gen, 0, 5) })
			for _, unit in out do
				unit.startShare = Rng.int(gen, 1, 20) / 20
			end
			return out
		end

		-- Real boons, two sides of the time, on top of the whole enemy toolbox.
		local function setup(i: number): (any, any, any)
			local a, b = team(Units.order), team(pool)
			local boons = {}
			for _ = 1, Rng.int(gen, 1, 10) do
				local list = if Rng.chance(gen, 0.15) then Data.boons.bad else Data.boons.good
				local def = Data.boons.byId[list[Rng.int(gen, 1, #list)]]
				local rule = def.rules[Rng.int(gen, 1, 2)]
				if rule then
					table.insert(boons, rule)
				end
			end
			local options: any = { opener = "A" }
			if i % 2 == 0 then
				Toolbox.equip(gen, a)
				Toolbox.equip(gen, b)
				options = Toolbox.options(gen)
			end
			options.boons = { A = boons, B = if i % 5 == 0 then boons else nil }
			return a, b, options
		end

		t.it("ends in 1000 random battles, with sane numbers and capped chains", function()
			for i = 1, 1000 do
				local a, b, options = setup(i)
				local state, log = BattleSim.run(a, b, i * 7919, options)
				t.expect(state.phase).toBe("ENDED")
				for _, e in log do
					if e.type == "CHASE_TRIGGERED" and e.chaseIndex > Boons.MOST then
						error(`a chain of {e.chaseIndex}`)
					elseif e.damage and (e.damage ~= e.damage or e.damage < 0 or e.damage == math.huge) then
						error(`damage {e.damage}`)
					end
				end
				for _, unit in state.units do
					t.expect(unit.hp >= 0 and unit.hp <= unit.maxHp).toBe(true)
				end
			end
		end)

		-- What a player's device plays from its ticket is what the server replays from
		-- the inputs it gets: 300 battles with random moves, to the end.
		t.it("is replayed by the server exactly as it was played", function()
			for i = 1, 300 do
				local a, b, options = setup(i)
				local ticket: any = { teamA = a, teamB = b, seed = i * 104729, options = options }
				options.manual = { A = true }
				local state = BattleSim.new(a, b, ticket.seed, options)
				local inputs, chases = {}, 0
				local events, awaiting = BattleSim.step(state)
				while true do
					for _, e in events do
						if e.type == "CHASE_TRIGGERED" and string.sub(e.chaser, 1, 1) == "A" then
							chases += 1
						end
					end
					if state.phase == "ENDED" then
						break
					end
					local input = nil
					if awaiting then
						local action = awaiting.actions[Rng.int(gen, 1, #awaiting.actions)]
						local targets = action.targets
						input = {
							slot = action.slot,
							targetId = if #targets > 0 then targets[Rng.int(gen, 1, #targets)] else nil,
						}
						table.insert(inputs, input)
					end
					events, awaiting = BattleSim.step(state, input)
				end
				local got: any = Replay.run(ticket, inputs)
				t.expect(got.ok).toBe(true)
				t.expect(got.won).toBe(state.winner == "A")
				t.expect(got.chases).toBe(chases)
				t.expect(got.rounds).toBe(state.round)
				for slot, id in state.sides.A do
					local unit = state.units[id]
					t.expect(got.hp[slot]).toBe(if unit.alive then unit.hp / unit.maxHp else 0)
				end
			end
		end)
	end)
end
