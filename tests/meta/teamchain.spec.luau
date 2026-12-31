--!strict
-- The Team Builder's chain preview says what the battle really does.

local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/MetaFixtures")
local Ledger = require("../../src/shared/Meta/Ledger")
local Snapshot = require("../../src/shared/Content/Snapshot")
local StageData = require("../../src/shared/Data/Stages")
local TeamChain = require("../../src/shared/Meta/TeamChain")
local Units = require("../../src/shared/Data/Units")

local STARTERS = { "yellow_flash", "crimson_crow", "lightning_avenger", "orange_fox_ninja" }

local function permutations(list: { string }): { { string } }
	if #list <= 1 then
		return { table.clone(list) }
	end
	local out = {}
	for i, first in list do
		local rest = table.clone(list)
		table.remove(rest, i)
		for _, tail in permutations(rest) do
			table.insert(tail, 1, first)
			table.insert(out, tail)
		end
	end
	return out
end

return function(t)
	local function roster(units: { string }): any
		local ctx = Fixtures.ctx()
		local p = Fixtures.profile(ctx)
		p.roster = {}
		for _, unitId in units do
			Ledger.addUnit(p, ctx, unitId, "test")
		end
		return p
	end

	t.describe("TeamChain", function()
		-- The same round again, asking BattleSim.previewChain before each move.
		t.it("agrees with BattleSim.previewChain for every order of the starters", function()
			local dummy = Snapshot.enemies(StageData.get("dummy") :: any)
			local compared = 0
			for _, order in permutations(STARTERS) do
				local team = Snapshot.team(order)
				local plays = TeamChain.round(team)
				local state = BattleSim.new(team, dummy, 1, { opener = "A", maxRounds = 1, manual = { A = true } })
				local _, awaiting = BattleSim.step(state)
				local at = 0
				while state.phase ~= "ENDED" do
					local input: any = nil
					if awaiting then
						at += 1
						input = BattleSim.suggest(state, awaiting.unitId)
						local play = plays[at]
						t.expect(`A{play.slot}`).toBe(awaiting.unitId)
						t.expect(play.action).toBe(input.slot)
						if input.targetId then
							local preview = BattleSim.previewChain(state, awaiting.unitId, input.slot, input.targetId)
							local chasers = {}
							for _, link in play.links do
								table.insert(chasers, `A{link.slot}`)
							end
							t.expect(chasers).toEqual(preview.chasers)
							compared += 1
						end
					end
					_, awaiting = BattleSim.step(state, input)
				end
				t.expect(at).toBe(#plays)
			end
			t.expect(compared >= 24).toBe(true)
		end)

		t.it("shows one unit chasing off its own launch, and nothing for an empty team", function()
			t.expect(TeamChain.best({})).toBe(nil)
			local play: any = TeamChain.best(Snapshot.team({ "shrine_tyrant" }))
			t.expect(#play.links).toBe(1)
			t.expect(play.slot).toBe(1)
		end)

		t.it("counts no hits when nobody jumps in", function()
			t.expect(TeamChain.hits({})).toBe(0)
			local team = Snapshot.team(STARTERS)
			t.expect(TeamChain.hits(team)).toBe((TeamChain.best(team) :: any).hits)
		end)

		t.it("builds the longest chain the starters have", function()
			local p = roster(STARTERS)
			local built: any = TeamChain.build(p)
			local most = 0
			for _, order in permutations(STARTERS) do
				local play = TeamChain.best(Snapshot.team(order))
				most = math.max(most, if play and #play.links > 0 then play.hits else 0)
			end
			t.expect(built.hits).toBe(most)
			t.expect(built.sustain).toBe(false)
			local play: any = TeamChain.best(Snapshot.teamFromProfile(p, built.slots))
			t.expect(play.hits).toBe(built.hits)
		end)

		t.it("keeps a healer when there is one, and never repeats a unit", function()
			-- Without Light Hawk: his chain is so much longer that four attackers are worth it.
			local units = table.clone(Units.roster)
			table.remove(units, table.find(units, "light_hawk"))
			local p = roster(units)
			local built: any = TeamChain.build(p)
			t.expect(built.sustain).toBe(true)
			local seen, helps = {}, false
			for _, unitId in built.slots do
				t.expect(seen[unitId]).toBe(nil)
				seen[unitId] = true
				local role = Units.byId[unitId].role
				helps = helps or role == "HEALER" or role == "TANK"
			end
			t.expect(helps).toBe(true)
			t.expect(built.hits > 0).toBe(true)
		end)

		t.it("works with too few units, and lets the caller breathe", function()
			t.expect(TeamChain.build(roster({}))).toBe(nil)
			local two: any = TeamChain.build(roster({ "yellow_flash", "lightning_avenger" }))
			t.expect(#two.slots).toBe(4)
			t.expect(two.slots[3]).toBe("")
			local breaths = 0
			TeamChain.build(roster(Units.roster), function()
				breaths += 1
			end)
			t.expect(breaths > 5).toBe(true)
		end)
	end)
end
