--!strict
-- Promo codes: matching, single use, expiry and the gem limit.

local Calendar = require("../../src/shared/Meta/Calendar")
local Codes = require("../../src/server/DataPrivate/Codes")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Table = require("../../src/shared/Meta/Table")

local function redeem(p: any, ctx: any, code: string): any
	return Meta.run(p, ctx, "Codes.redeem", { code = code }, true)
end

local function gemCode(id: string): any
	return { id = id, lastDay = { 2027, 12, 31 }, reward = { resources = { FREE_GEMS = 100 } } }
end

return function(t)
	t.describe("Codes", function()
		t.it("ignores spaces and capitals, and works once", function()
			local ctx = Fixtures.ctx({ findCode = Codes.find })
			local p = Fixtures.profile(ctx)
			t.expect(redeem(p, ctx, "  FirstChain\n").ok).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(100)
			t.expect(redeem(p, ctx, "FIRSTCHAIN").err).toBe("CODE_USED")
			t.expect(redeem(p, ctx, "nope").err).toBe("UNKNOWN_CODE")
			t.expect(redeem(p, ctx, "").err).toBe("UNKNOWN_CODE")
			t.expect(p.wallet.FREE_GEMS).toBe(100)
		end)

		t.it("works through its whole last day", function()
			local ctx = Fixtures.ctx({ findCode = Codes.find })
			ctx.now = Calendar.utc(2028, 1, 13)
			t.expect(redeem(Fixtures.profile(ctx), ctx, "SNOWLANTERN").err).toBe("CODE_EXPIRED")
			ctx.now -= 1
			t.expect(redeem(Fixtures.profile(ctx), ctx, "SNOWLANTERN").ok).toBe(true)
		end)

		t.it("doesn't know a code before its first day", function()
			local ctx = Fixtures.ctx({ findCode = Codes.find })
			ctx.now = Calendar.utc(2027, 12, 22) - 1
			t.expect(redeem(Fixtures.profile(ctx), ctx, "SNOWLANTERN").err).toBe("UNKNOWN_CODE")
			ctx.now += 1
			t.expect(redeem(Fixtures.profile(ctx), ctx, "SNOWLANTERN").ok).toBe(true)
		end)

		t.it("caps gems at 200 per 28 days without using up the code", function()
			local list = { A = gemCode("A"), B = gemCode("B"), C = gemCode("C") }
			local ctx = Fixtures.ctx({
				findCode = function(code: string): any
					return (list :: any)[code]
				end,
			})
			local p = Fixtures.profile(ctx)
			redeem(p, ctx, "A")
			ctx.now += Calendar.DAY
			redeem(p, ctx, "B")
			local before = Table.clone(p)
			t.expect(redeem(p, ctx, "C").err).toBe("CODE_GEM_LIMIT")
			t.expect(p).toEqual(before)
			ctx.now += 27 * Calendar.DAY -- A is now 28 days old
			t.expect(redeem(p, ctx, "C").ok).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(300)
		end)
	end)
end
