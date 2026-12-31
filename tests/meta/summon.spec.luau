--!strict
-- Odds, the three pity counters, and pulls.

local Banners = require("../../src/shared/Data/Banners")
local Counters = require("../../src/shared/Meta/Counters")
local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Summon = require("../../src/shared/Meta/Domains/Summon")
local Table = require("../../src/shared/Meta/Table")
local Units = require("../../src/shared/Data/Units")

return function(t)
	-- A small banner with every tier filled, and one with no Mythic.
	local function banner(units: { string }): Banners.Banner
		local out = Banners.standard(true)
		out.units = units
		return out
	end
	local full = banner({ "gale_ronin", "iron_monk", "flame_fist", "crimson_crow", "yellow_flash", "limitless_frost" })
	local plain = banner({ "gale_ronin", "iron_monk", "flame_fist", "crimson_crow", "yellow_flash" })
	local function pity(epic: number, legendary: number, mythic: number)
		return { epic = epic, legendary = legendary, mythic = mythic }
	end
	local function rates(from: Banners.Banner, state: any?): { number }
		local r: any = Summon.odds(from, state).rarity
		return { r.RARE, r.EPIC, r.LEGENDARY, r.MYTHIC }
	end
	t.describe("Summon odds", function()
		t.it("always sum to 100, per rarity and per unit", function()
			local banners = {
				full,
				plain,
				Banners.paid(false),
				Banners.standard(false),
				Banners.standard(true),
				Banners.featured(Fixtures.NOW, false),
				Banners.featured(Fixtures.NOW, true),
			}
			for _, from in banners do
				for _, state in { pity(0, 0, 0), pity(9, 9, 9), pity(3, 29, 40), pity(9, 29, 74) } do
					local odds = Summon.odds(from, state)
					local rarities, units = 0, 0
					for _, chance in odds.rarity do
						rarities += chance
					end
					for _, entry in odds.units do
						units += entry.chance
					end
					t.expect(rarities).toBeCloseTo(100)
					t.expect(units).toBeCloseTo(100)
				end
			end
		end)

		t.it("give an empty tier's chance to the nearest lower tier, else the nearest higher", function()
			t.expect(rates(plain)).toEqual({ 65, 30, 5, 0 })
			local gap = banner({ "gale_ronin", "yellow_flash" })
			t.expect(rates(gap)).toEqual({ 95, 0, 5, 0 })
			t.expect(rates(gap, pity(9, 0, 0))).toEqual({ 0, 0, 100, 0 })
		end)

		t.it("move lower chances up when a guarantee is due, highest guarantee first", function()
			t.expect(rates(plain, pity(8, 0, 0))).toEqual({ 65, 30, 5, 0 })
			t.expect(rates(plain, pity(9, 0, 0))).toEqual({ 0, 95, 5, 0 })
			t.expect(rates(plain, pity(9, 34, 0))).toEqual({ 0, 0, 100, 0 })
			t.expect(rates(plain, pity(9, 34, 89))).toEqual({ 0, 0, 100, 0 })
			t.expect(Summon.odds(full, pity(9, 0, 0)).guaranteed).toBe("EPIC")
			t.expect(Summon.odds(full, pity(0, 0, 0)).guaranteed).toBe(nil)
		end)

		t.it("match the design doc, for every banner", function()
			for _, from in { full, Banners.standard(false) } do
				t.expect(rates(from)).toEqual({ 65, 30, 4.5, 0.5 })
				t.expect(rates(from, pity(9, 0, 0))).toEqual({ 0, 95, 4.5, 0.5 })
				t.expect(rates(from, pity(0, 34, 0))).toEqual({ 0, 0, 99.5, 0.5 })
				t.expect(rates(from, pity(9, 34, 89))).toEqual({ 0, 0, 0, 100 })
			end
			t.expect(Summon.guarantees(full, pity(0, 0, 85))[1]).toEqual({ rarity = "MYTHIC", within = 5 })
			local paid = Banners.paid(false)
			t.expect(rates(paid)).toEqual({ 0, 79, 20, 1 })
			t.expect(rates(paid, pity(0, 9, 0))).toEqual({ 0, 0, 99, 1 })
			t.expect(rates(paid, pity(0, 9, 49))).toEqual({ 0, 0, 0, 100 })
			t.expect(Summon.guarantees(paid, pity(0, 3, 3))).toEqual({
				{ rarity = "MYTHIC", within = 47 },
				{ rarity = "LEGENDARY", within = 7 },
			})
		end)

		t.it("give the featured unit half of its rarity", function()
			local from = Banners.featured(Banners.FEATURED_EPOCH, false) -- a Legendary
			local others = 0
			for _, entry in Summon.odds(from).units do
				if entry.unitId == from.featured then
					t.expect(entry.chance).toBeCloseTo(2.25)
				elseif entry.rarity == "LEGENDARY" then
					others += entry.chance
				end
			end
			t.expect(others).toBeCloseTo(2.25)
		end)

		t.it("only promise rarities that exist and mean something", function()
			t.expect(Summon.guarantees(plain, pity(0, 12, 0))).toEqual({
				{ rarity = "LEGENDARY", within = 23 },
				{ rarity = "EPIC", within = 10 },
			})
			t.expect(#Summon.guarantees(full, pity(0, 0, 0))).toBe(3)
			t.expect(Summon.guarantees(banner({ "gale_ronin" }), pity(0, 0, 0))).toEqual({})
		end)
	end)

	t.describe("Banners", function()
		t.it("feature a new unit every four weeks and never a test unit", function()
			local first = Banners.featured(Banners.FEATURED_EPOCH, true)
			t.expect(first.startsAt).toBe(Banners.FEATURED_EPOCH)
			local seen = {}
			for i = 0, 4 do
				local from = Banners.featured(Banners.FEATURED_EPOCH + i * Banners.FEATURED_SECONDS + 5, true)
				t.expect(seen[from.featured :: string]).toBe(nil)
				seen[from.featured :: string] = true
				t.expect(Units.byId[from.featured :: string].isFixture).toBe(nil)
			end
			t.expect(first.family).toBe(Banners.standard(false).family)
			t.expect(first.currency).toBe("FREE_GEMS")
		end)

		t.it("are open only when switched on, and the paid one never for restricted players", function()
			local function ids(flags: any, restricted: boolean): string
				local out = {}
				for _, from in Banners.open(Fixtures.NOW, flags, false, restricted) do
					table.insert(out, from.id)
				end
				return table.concat(out, " ")
			end
			local all = { FEATURED_BANNER = true, PAID_SUMMON = true }
			t.expect(ids({}, false)).toBe("standard")
			t.expect(ids(all, false)).toBe("standard featured paid")
			t.expect(ids(all, true)).toBe("standard featured")
		end)
	end)

	t.describe("Summon.pull", function()
		local function pull(p: any, ctx: any, count: number, bannerId: string?): any
			return (Meta.run(p, ctx, "Summon.pull", { bannerId = bannerId or "standard", count = count }, true))
		end

		t.it("resets every counter the result satisfies", function()
			-- Rolls land on: Rare, Epic, Legendary, Mythic.
			local ctx = Fixtures.ctx({ previewUnits = true }, { 0, 0.7, 0.97, 0.998 })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 400 })
			t.expect(pull(p, ctx, 1).data.pity).toEqual(pity(1, 1, 1))
			t.expect(pull(p, ctx, 1).data.pity).toEqual(pity(0, 2, 2))
			t.expect(pull(p, ctx, 1).data.pity).toEqual(pity(0, 0, 3))
			t.expect(pull(p, ctx, 1).data.pity).toEqual(pity(0, 0, 0))
			t.expect(p.wallet.FREE_GEMS).toBe(0)
			t.expect(Counters.get(p, "life", "SUMMONS_PERFORMED")).toBe(4)
		end)

		t.it("counts Mythic pity on its own", function()
			local ctx = Fixtures.ctx({ previewUnits = true }, { 0 })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 10000 })
			local rarities = {}
			for _ = 1, 10 do
				for _, got in pull(p, ctx, 10).data.pulls do
					table.insert(rarities, got.rarity)
				end
			end
			t.expect(rarities[35]).toBe("LEGENDARY")
			t.expect(rarities[70]).toBe("LEGENDARY")
			t.expect(rarities[89]).toBe("RARE")
			t.expect(rarities[90]).toBe("MYTHIC")
			-- The Mythic reset all three counters; an Epic since.
			t.expect(p.pity.main).toEqual(pity(0, 10, 10))
		end)

		t.it("keeps the 10 and 35 pull promises with the worst luck possible", function()
			local ctx = Fixtures.ctx({ previewUnits = true }, { 0 })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 7000 })
			local rarities = {}
			for _ = 1, 7 do
				for _, got in pull(p, ctx, 10).data.pulls do
					table.insert(rarities, got.rarity)
				end
			end
			for i, rarity in rarities do
				local expected = if i % 35 == 0 then "LEGENDARY" elseif i % 35 % 10 == 0 then "EPIC" else "RARE"
				t.expect(rarity).toBe(expected)
			end
		end)

		t.it("ten single pulls equal one ten-pull", function()
			local a, b = Fixtures.ctx(), Fixtures.ctx()
			local pa, pb = Fixtures.profile(a, { FREE_GEMS = 1000 }), Fixtures.profile(b, { FREE_GEMS = 1000 })
			pull(pa, a, 10)
			for _ = 1, 10 do
				pull(pb, b, 1)
			end
			t.expect(pa.roster).toEqual(pb.roster)
			t.expect(pa.pity).toEqual(pb.pity)
			t.expect(pa.wallet).toEqual(pb.wallet)
		end)

		t.it("pulls at the published rates, pity included", function()
			local ctx = Fixtures.ctx({ previewUnits = true })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 2000000 })
			local expected, got, total = 0, 0, 0
			for _ = 1, 2000 do
				expected += Summon.odds(Banners.standard(true), Summon.pity(p, Banners.standard(true))).rarity.LEGENDARY
				if pull(p, ctx, 1).data.pulls[1].rarity == "LEGENDARY" then
					got += 100
				end
				total += 1
				table.clear(ctx.log)
			end
			t.expect(got / total).toBeCloseTo(expected / total, 2)
		end)

		t.it("shares pity between Gem banners, pays points and keeps extra copies", function()
			local ctx = Fixtures.ctx(nil, { 0 })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 900 })
			local first = pull(p, ctx, 1).data.pulls[1]
			t.expect(first).toEqual({ unitId = "gale_ronin", rarity = "RARE", new = true })
			local second = pull(p, ctx, 1, "featured")
			t.expect(second.data.pity).toEqual(pity(2, 2, 2))
			t.expect(second.data.pulls[1]).toEqual({
				unitId = "gale_ronin",
				rarity = "RARE",
				new = false,
				copy = Table.sortedKeys(p.copies)[1],
			})
			for _ = 1, 4 do
				pull(p, ctx, 1)
			end
			t.expect(#Table.sortedKeys(p.copies)).toBe(Economy.GRADE_MAX)
			t.expect(pull(p, ctx, 1).data.pulls[1].gold).toBe(Economy.DUPLICATE_GOLD.RARE)
			t.expect(p.wallet.GOLD).toBe(Economy.DUPLICATE_GOLD.RARE)
			t.expect(p.wallet.SUMMON_POINTS).toBe(7)
		end)

		t.it("the paid summon takes Paid Gems, ten at a time, and keeps to itself", function()
			local ctx = Fixtures.ctx(nil, { 0 }) -- always the lowest rarity allowed
			local p = Fixtures.profile(ctx, { FREE_GEMS = 5000, PAID_GEMS = 2500 })
			t.expect(pull(p, ctx, 1, "paid").err).toBe("BAD_ARGS")
			local rarities = {}
			for _ = 1, 5 do
				for _, got in pull(p, ctx, 10, "paid").data.pulls do
					table.insert(rarities, got.rarity)
				end
			end
			for i, rarity in rarities do
				t.expect(rarity).toBe(if i == 50 then "MYTHIC" elseif i % 10 == 0 then "LEGENDARY" else "EPIC")
			end
			t.expect(p.wallet.PAID_GEMS).toBe(0)
			t.expect(p.wallet.FREE_GEMS).toBe(5000)
			t.expect(p.wallet.SUMMON_POINTS).toBe(0)
			t.expect(p.pity.main).toBe(nil)
			t.expect(pull(p, ctx, 10, "paid").err).toBe("NOT_ENOUGH_PAID_GEMS")
			pull(p, ctx, 10)
			t.expect(p.pity.paid).toEqual(pity(0, 0, 0))
		end)

		t.it("marks spare copies from the paid summon as paid", function()
			local ctx = Fixtures.ctx(nil, { 0.9 }) -- always a Legendary
			local p = Fixtures.profile(ctx, { FREE_GEMS = 1000, PAID_GEMS = 500 })
			for _, id in Units.roster do
				p.roster[id] = p.roster[id] or Table.clone(p.roster.yellow_flash)
				p.roster[id].grade = Economy.GRADE_MAX
			end
			local uid = pull(p, ctx, 10, "paid").data.pulls[1].copy
			t.expect(p.copies[uid].paid).toBe(true)
			t.expect(p.copies[uid].originSource).toBe("paid_summon")
			local free = Fixtures.ctx(nil, { 0.95 })
			free.newId = ctx.newId
			uid = pull(p, free, 1).data.pulls[1].copy
			t.expect(p.copies[uid].paid).toBe(false)
		end)

		t.it("refuses the paid summon to restricted players, who keep every other one", function()
			local ctx = Fixtures.ctx({ restricted = true })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 2000, PAID_GEMS = 500 })
			local before = Table.clone(p)
			t.expect(pull(p, ctx, 10, "paid").err).toBe("PAID_SUMMON_RESTRICTED")
			t.expect(p).toEqual(before)
			t.expect(pull(p, ctx, 10).ok).toBe(true)
			t.expect(pull(p, ctx, 10, "featured").ok).toBe(true)
			local off = Fixtures.ctx({ flags = {} })
			t.expect(pull(p, off, 10, "paid").err).toBe("FEATURE_OFF")
		end)

		t.it("never gives test units outside Studio previews", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx, { FREE_GEMS = 20000 })
			for _ = 1, 20 do
				for _, got in pull(p, ctx, 10).data.pulls do
					t.expect(Units.byId[got.unitId].isFixture).toBe(nil)
				end
			end
		end)

		t.it("refuses other counts, unknown or closed banners and empty wallets", function()
			local ctx = Fixtures.ctx({ flags = {} })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 999 })
			local before = Table.clone(p)
			t.expect(pull(p, ctx, 2).err).toBe("BAD_ARGS")
			t.expect(pull(p, ctx, -1).err).toBe("BAD_ARGS")
			t.expect(pull(p, ctx, 10).err).toBe("NOT_ENOUGH_FREE_GEMS")
			t.expect(pull(p, ctx, 1, "nope").err).toBe("UNKNOWN_BANNER")
			t.expect(pull(p, ctx, 1, "featured").err).toBe("FEATURE_OFF")
			t.expect(p).toEqual(before)
		end)
	end)
end
