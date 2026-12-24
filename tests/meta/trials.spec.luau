--!strict
-- Combo Trials, the rules: what is open, tickets, and paying once.

local Counters = require("../../src/shared/Meta/Counters")
local Data = require("../../src/shared/Data/Trials")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Loadout = require("../../src/shared/Meta/Domains/Loadout")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local Solutions = require("../lib/TrialSolutions")
local TrialSolver = require("../lib/TrialSolver")
local Trials = require("../../src/shared/Meta/Domains/Trials")

local OPENS = Ftue.opensAt("TRIALS") :: string -- the stage that opens them

local function player(ctx: any, stage: string): any
	local p = Fixtures.profile(ctx)
	p.ftue.step = "DONE"
	p.story.stars[stage] = 1
	table.clear(ctx.log)
	return p
end

local function open(): any
	local ctx = Fixtures.ctx()
	ctx.flags.COMBO_TRIALS = true
	return ctx
end

local function begin(p: any, ctx: any, stageId: string): any
	return (Meta.run(p, ctx, "Trials.begin", { stageId = stageId, battleId = "b1" }))
end

local function solve(p: any, ctx: any, id: string): any
	local solution = Solutions[id]
	local inputs = TrialSolver.inputs(Data.byId[id], solution)
	return (Meta.run(p, ctx, "Trials.settle", { stageId = Trials.stageId(id, solution.order), inputs = inputs }))
end

local function life(p: any, id: string): number
	return Counters.get(p, "life", id :: any)
end

return function(t)
	t.describe("Combo Trials rules", function()
		t.it("open with the story, a set at a time, and close with the flag", function()
			local ctx = open()
			local p = player(ctx, "s2-01")
			t.expect(Trials.isOpen(p, ctx)).toBe(false)
			t.expect(begin(p, ctx, "trial-t1-01-12").err).toBe("TRIAL_LOCKED")
			p.story.stars[OPENS] = 1
			t.expect(Trials.isOpen(p, ctx)).toBe(true)
			t.expect(begin(p, ctx, "trial-t1-08-12").ok).toBe(true)
			t.expect(begin(p, ctx, "trial-t2-01-1234").err).toBe("TRIAL_LOCKED")
			p.story.stars[Data.sets[2].after] = 1
			t.expect(begin(p, ctx, "trial-t2-01-1234").ok).toBe(true)
			ctx.flags.COMBO_TRIALS = false
			t.expect(Trials.isOpen(p, ctx)).toBe(false)
			t.expect(begin(p, ctx, "trial-t1-01-12").err).toBe("FEATURE_OFF")
		end)

		t.it("builds the team in the order asked for, and refuses nonsense", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			local ticket = begin(p, ctx, "trial-t1-01-21").data
			t.expect(ticket.teamA[1].defId).toBe("tidebreaker")
			t.expect(ticket.battleId).toBe("b1")
			t.expect(ticket.mode.kind).toBe("TRIAL")
			for _, bad in
				{ "trial-t1-01", "trial-t1-01-11", "trial-t9-01-12", "trial-t1-02-21", "trial-x", "trial-t1-01-12-" }
			do
				t.expect(begin(p, ctx, bad).err).toBe("BAD_ARGS")
			end
			t.expect(Meta.actions["Trials.begin"].internal and Meta.actions["Trials.settle"].internal).toBe(true)
		end)

		t.it("pays a trial once, and counts every win", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			local gold = p.wallet.GOLD
			local data = solve(p, ctx, "t1-01").data
			t.expect(data.solved and data.first).toBe(true)
			t.expect(p.wallet.GOLD).toBe(gold + 200)
			data = solve(p, ctx, "t1-01").data
			t.expect(data.solved).toBe(true)
			t.expect(data.first).toBe(false)
			t.expect(data.granted).toBe(nil)
			t.expect(p.wallet.GOLD).toBe(gold + 200)
			t.expect(life(p, "TRIALS_SOLVED")).toBe(1)
			t.expect(life(p, "TRIAL_WINS")).toBe(2)
			-- Borrowed heroes on repeat aren't a way to finish other goals.
			for _, id in { "BATTLES_WON", "CHASES_TRIGGERED", "MAX_COMBO_REACHED", "REPEAT_WINS" } do
				t.expect(life(p, id)).toBe(0)
			end
		end)

		t.it("pays nothing for the wrong order, and refuses made-up inputs", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			local trial = Data.byId["t1-01"]
			local wrong = TrialSolver.inputs(trial, { order = "12", line = "" })
			local result: any = Meta.run(p, ctx, "Trials.settle", { stageId = "trial-t1-01-12", inputs = wrong })
			t.expect(result.data.solved).toBe(false)
			t.expect(p.trials.solved["t1-01"]).toBe(nil)

			-- In a trial about the order, the team's moves aren't the player's to make.
			local other = table.clone(wrong)
			other[1] = { slot = "ATTACK", targetId = "B1" }
			t.expect(wrong[1].slot).toBe("ATTACK") -- the Medic heals nobody, so Auto attacks
			other[2] = { slot = "ATTACK", targetId = "B1" }
			result = Meta.run(p, ctx, "Trials.settle", { stageId = "trial-t1-01-12", inputs = other })
			t.expect(result.err).toBe("ILLEGAL_INPUT")
			for _, bad in { {}, { "x" }, "no" } :: { any } do
				t.expect((Meta.run(p, ctx, "Trials.settle", { stageId = "trial-t1-01-12", inputs = bad }) :: any).ok)
					.toBe(false)
			end
			t.expect(life(p, "TRIAL_WINS")).toBe(0)
		end)

		t.it("adds the set's bonus with its last trial: 300 Gems and four looks over all", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			for _, set in Data.sets do
				p.story.stars[set.after] = 1
			end
			local gems = p.wallet.FREE_GEMS
			for i, id in Data.order do
				local data = solve(p, ctx, id).data
				t.expect(data.setDone).toBe(i % 8 == 0)
			end
			t.expect(p.wallet.FREE_GEMS).toBe(gems + 300)
			for _, look in { "title_line_leader", "trail_chalk_dust", "frame_blackboard", "title_puzzle_master" } do
				assert(p.cosmetics[look], look)
			end
			t.expect(Trials.next(p)).toBe(nil)
			t.expect(Trials.count(p)).toBe(40)
		end)

		t.it("still pays a battle that was running when the mode was switched off", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			ctx.flags.COMBO_TRIALS = false
			t.expect(solve(p, ctx, "t1-01").data.first).toBe(true)
		end)

		t.it("says what is next: the one after, then what was left out, in open sets", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			t.expect(Trials.next(p)).toBe("t1-01")
			t.expect(Trials.next(p, "t1-03")).toBe("t1-04")
			t.expect(Trials.next(p, "t1-08")).toBe("t1-01")
			for _, id in Data.sets[1].trials do
				p.trials.solved[id] = id ~= "t1-02" or nil
			end
			t.expect(Trials.next(p, "t1-08")).toBe("t1-02")
			t.expect(Trials.next(p, "t1-02")).toBe(nil)
		end)

		t.it("gives old saves an empty page, and hides its looks while it is off", function()
			local old: any = Profile.new(0)
			old.trials = nil
			t.expect(Profile.upgrade(old, 0).trials).toEqual({ solved = {} })
			local ctx = open()
			t.expect(Loadout.obtainable(ctx, "frame_blackboard")).toBe(true)
			ctx.flags.COMBO_TRIALS = false
			t.expect(Loadout.obtainable(ctx, "frame_blackboard")).toBe(false)
		end)
	end)
end
