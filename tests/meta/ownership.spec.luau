--!strict
local Fixtures = require("../lib/MetaFixtures")
local Ownership = require("../../src/shared/Meta/Ownership")

return function(t)
	t.describe("Ownership", function()
		t.it("counts saved cosmetics and the ones from an active pass", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			t.expect(Ownership.has(p, {}, "aura_firefly")).toBe(false)
			p.cosmetics.aura_firefly = { source = "PRODUCT", at = 0 }
			t.expect(Ownership.has(p, {}, "aura_firefly")).toBe(true)

			t.expect(Ownership.has(p, {}, "aura_vip")).toBe(false)
			t.expect(Ownership.has(p, { PASS_VIP = true }, "aura_vip")).toBe(true)
			t.expect(Ownership.has(p, { PASS_VIP = false }, "aura_vip")).toBe(false)
			t.expect(Ownership.has(p, { PASS_STARTER_STYLE = true }, "skin_yellow_flash_midnight")).toBe(true)
			t.expect(Ownership.has(p, { PASS_COMBO_SOUND = true }, "sound_fanfare")).toBe(true)
			t.expect(Ownership.has(p, { PASS_COMBO_SOUND = true }, "aura_vip")).toBe(false)
			t.expect(Ownership.has(p, {}, "no_such_thing")).toBe(false)
		end)
	end)
end
