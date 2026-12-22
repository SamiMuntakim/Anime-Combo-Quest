--!strict
-- Team presets, the presets pass and the showcase unit.

local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Table = require("../../src/shared/Meta/Table")
local Teams = require("../../src/shared/Meta/Domains/Teams")

local SLOTS = { "crimson_crow", "", "yellow_flash", "" }

return function(t)
	local function setup(passes: any?)
		local ctx = Fixtures.ctx({ passes = passes or {} })
		return Fixtures.profile(ctx), ctx
	end
	local function run(p: any, ctx: any, action: string, args: any): any
		return (Meta.run(p, ctx, action, args, true))
	end

	t.describe("Teams", function()
		t.it("saves a preset with empty slots and a name from the list", function()
			local p, ctx = setup()
			t.expect(run(p, ctx, "Teams.setPreset", { index = 2, name = "Combo", slots = SLOTS }).ok).toBe(true)
			t.expect(p.teams.presets[2]).toEqual({ name = "Combo", slots = SLOTS })
			t.expect(run(p, ctx, "Teams.setActive", { index = 2 }).ok).toBe(true)
			t.expect(p.teams.active).toBe(2)
		end)

		t.it("refuses broken teams", function()
			local p, ctx = setup()
			local before = Table.clone(p)
			local function refuse(index: number, name: string, slots: { string }, err: string)
				t.expect(run(p, ctx, "Teams.setPreset", { index = index, name = name, slots = slots }).err).toBe(err)
			end
			refuse(1, "Boss", { "yellow_flash" }, "BAD_ARGS")
			refuse(1, "Boss", { "yellow_flash", "yellow_flash", "", "" }, "DUPLICATE_UNIT")
			refuse(1, "Boss", { "limitless_frost", "", "", "" }, "UNIT_NOT_OWNED")
			refuse(1, "   ", SLOTS, "BAD_NAME")
			refuse(1, "My own words", SLOTS, "BAD_NAME")
			refuse(0, "Boss", SLOTS, "BAD_ARGS")
			refuse(1.5, "Boss", SLOTS, "BAD_ARGS")
			refuse(7, "Boss", SLOTS, "BAD_ARGS")
			t.expect(p).toEqual(before)
		end)

		t.it("has six teams for everyone", function()
			local p, ctx = setup()
			t.expect(run(p, ctx, "Teams.setPreset", { index = 6, name = "Team 6", slots = SLOTS }).ok).toBe(true)
			t.expect(#p.teams.presets).toBe(6)
			run(p, ctx, "Teams.setActive", { index = 6 })
			t.expect(Teams.active(p).name).toBe("Team 6")
		end)

		t.it("shows off owned units only", function()
			local p, ctx = setup()
			t.expect(run(p, ctx, "Teams.setShowcase", { unitId = "crimson_crow" }).ok).toBe(true)
			t.expect(p.teams.showcase).toBe("crimson_crow")
			t.expect(run(p, ctx, "Teams.setShowcase", { unitId = "limitless_frost" }).err).toBe("UNIT_NOT_OWNED")
		end)
	end)
end
