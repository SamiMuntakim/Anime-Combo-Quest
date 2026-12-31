--!strict
-- Crests: chosen for free, raised with Ore, the same in every battle.

local ArenaTeam = require("../../src/shared/Content/ArenaTeam")
local Crests = require("../../src/shared/Data/Crests")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Snapshot = require("../../src/shared/Content/Snapshot")

local UNIT = "yellow_flash"

return function(t)
	local function setup(ore: number): (any, any)
		local ctx = Fixtures.ctx()
		local p = Fixtures.profile(ctx, { GEAR_ORE = ore }, { UNIT, "gale_ronin" })
		p.ftue.seen.CRESTS = true
		return p, ctx
	end
	local function run(p: any, ctx: any, name: string, args: any): any
		return (Meta.run(p, ctx, name, args, true))
	end

	t.describe("Crests", function()
		t.it("open with the boss of chapter 5", function()
			local p, ctx = setup(1000)
			p.ftue.seen.CRESTS = nil
			local args = { unitId = UNIT, crestId = "bear" }
			t.expect(run(p, ctx, "Crests.choose", args).err).toBe("NOT_REACHED")
			p.ftue.step = "DONE"
			p.story.stars["s5-10"] = 1
			t.expect(run(p, ctx, "Crests.choose", args).ok).toBe(true)
		end)

		t.it("cost Ore for each level up to the top, and nothing to change", function()
			local total = 0
			for _, cost in Crests.COSTS do
				total += cost
			end
			local p, ctx = setup(total)
			t.expect(run(p, ctx, "Crests.raise", { unitId = UNIT }).err).toBe("NO_CREST")
			t.expect(run(p, ctx, "Crests.choose", { unitId = UNIT, crestId = "nope" }).err).toBe("BAD_VALUE")
			run(p, ctx, "Crests.choose", { unitId = UNIT, crestId = "tiger" })
			for _ = 1, Crests.MAX do
				t.expect(run(p, ctx, "Crests.raise", { unitId = UNIT }).ok).toBe(true)
			end
			t.expect(p.wallet.GEAR_ORE).toBe(0)
			t.expect(run(p, ctx, "Crests.raise", { unitId = UNIT }).err).toBe("MAX_LEVEL")
			t.expect(run(p, ctx, "Crests.choose", { unitId = UNIT, crestId = "bear" }).ok).toBe(true)
			t.expect(p.roster[UNIT].crestLevel).toBe(Crests.MAX)
			run(p, ctx, "Crests.choose", { unitId = "gale_ronin", crestId = "bear" })
			t.expect(run(p, ctx, "Crests.raise", { unitId = "gale_ronin" }).err).toBe("NOT_ENOUGH_GEAR_ORE")
		end)

		t.it("are worth about the same, and small, on every kind of unit", function()
			for _, unitId in { UNIT, "gale_ronin", "iron_monk", "lotus_sage" } do
				local bare = Snapshot.power(Snapshot.stats(unitId, 50))
				for _, def in Crests.list do
					local gear = Crests.bonuses(def.id, Crests.MAX)
					local gain = Snapshot.power(Snapshot.stats(unitId, 50, { gear = gear })) / bare - 1
					t.expect(gain > 0.03 and gain < 0.075).toBe(true)
				end
			end
		end)

		t.it("count in battle, in the Arena and its replays, and old teams still load", function()
			local p = setup(0)
			local before = ArenaTeam.pack(p, { UNIT })
			t.expect(#string.split(before[1], ":")).toBe(7) -- as saved before there were crests
			local plain = Snapshot.unitPower(p, UNIT)
			t.expect(ArenaTeam.power(before)).toBe(plain)
			p.roster[UNIT].crest, p.roster[UNIT].crestLevel = "tiger", 3
			t.expect(Snapshot.unitPower(p, UNIT) > plain).toBe(true)
			t.expect(Snapshot.fromProfile(p, UNIT).stats.hp).toBe(Snapshot.stats(UNIT, 1).hp)
			t.expect(ArenaTeam.power(ArenaTeam.pack(p, { UNIT }))).toBe(Snapshot.unitPower(p, UNIT))
			p.roster[UNIT].crest = "gone_from_the_game"
			t.expect(Snapshot.unitPower(p, UNIT)).toBe(plain)
		end)
	end)
end
