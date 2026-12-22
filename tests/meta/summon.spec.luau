--!strict
-- Odds, the three pity counters, and pulls.

local Banners = require("../../src/shared/Data/Banners")
local Counters = require("../../src/shared/Meta/Counters")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Summon = require("../../src/shared/Meta/Domains/Summon")
local Table = require("../../src/shared/Meta/Table")
local Units = require("../../src/shared/Data/Units")

return function(t)
	-- Every tier filled: the odds in the design doc.
	local full: Banners.Banner = {
		id = "full",
		name = "Full",
		family = "main",
		units = { "gale_ronin", "iron_monk", "flame_fist", "lotus_sage", "yellow_flash", "crimson_crow" },
	}
	local function pity(epic: number, legendary: number, mythic: number)
		return { epic = epic, legendary = legendary, mythic = mythic }
	end
	local function rates(banner: Banners.Banner, state: any?): { number }
		local r: any = Summon.odds(banner, state).rarity
		return { r.RARE, r.EPIC, r.LEGENDARY, r.MYTHIC }
	end
	-- No Mythic exists yet, so one unit plays the part for the rules that need it.
	local function withMythic(body: () -> ())
		local unit = Units.byId.crimson_crow
		unit.rarity = "MYTHIC"
		local ok, err = pcall(body)
		unit.rarity = "LEGENDARY"
		if not ok then
			error(err, 0)
		end
	end

	t.describe("Summon odds", function()
		t.it("always sum to 100, per rarity and per unit", function()
			local banners = {
				full,
				Banners.standard(false),
				Banners.standard(true),
				Banners.featured(Fixtures.NOW, false),
				Banners.featured(Fixtures.NOW, true),
			}
			for _, banner in banners do
				for _, state in { pity(0, 0, 0), pity(9, 9, 9), pity(3, 29, 40), pity(9, 29, 74) } do
					local odds = Summon.odds(banner, state)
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
			t.expect(rates(full)).toEqual({ 60, 30, 10, 0 })
			t.expect(rates(Banners.standard(false))).toEqual({ 0, 90, 10, 0 })
			t.expect(rates(Banners.standard(true))).toEqual({ 60, 30, 10, 0 })
			local gap = table.clone(full)
			gap.units = { "gale_ronin", "yellow_flash" }
			t.expect(rates(gap)).toEqual({ 90, 0, 10, 0 })
			t.expect(rates(gap, pity(9, 0, 0))).toEqual({ 0, 0, 100, 0 })
		end)

		t.it("move lower chances up when a guarantee is due, highest guarantee first", function()
			t.expect(rates(full, pity(8, 0, 0))).toEqual({ 60, 30, 10, 0 })
			t.expect(rates(full, pity(9, 0, 0))).toEqual({ 0, 90, 10, 0 })
			t.expect(rates(full, pity(9, 29, 0))).toEqual({ 0, 0, 100, 0 })
			t.expect(rates(full, pity(9, 29, 74))).toEqual({ 0, 0, 100, 0 })
			t.expect(Summon.odds(full, pity(9, 0, 0)).guaranteed).toBe("EPIC")
			t.expect(Summon.odds(full, pity(0, 0, 0)).guaranteed).toBe(nil)
		end)

		t.it("match the design doc exactly once all four rarities exist", function()
			withMythic(function()
				t.expect(rates(full)).toEqual({ 60, 30, 9, 1 })
				t.expect(rates(full, pity(9, 0, 0))).toEqual({ 0, 90, 9, 1 })
				t.expect(rates(full, pity(0, 29, 0))).toEqual({ 0, 0, 99, 1 })
				t.expect(rates(full, pity(9, 29, 74))).toEqual({ 0, 0, 0, 100 })
				t.expect(Summon.guarantees(full, pity(0, 0, 70))[1]).toEqual({ rarity = "MYTHIC", within = 5 })
			end)
		end)

		t.it("give the featured unit half of its rarity", function()
			local banner = Banners.featured(Fixtures.NOW, true)
			for _, entry in Summon.odds(banner).units do
				if entry.unitId == banner.featured then
					t.expect(entry.chance).toBeCloseTo(5)
				elseif entry.rarity == "LEGENDARY" then
					t.expect(entry.chance).toBeCloseTo(5 / 4)
				end
			end
		end)

		t.it("only promise rarities that exist and mean something", function()
			local real = Summon.guarantees(Banners.standard(false), pity(0, 12, 0))
			t.expect(real).toEqual({ { rarity = "LEGENDARY", within = 18 } })
			t.expect(#Summon.guarantees(full, pity(0, 0, 0))).toBe(2)
		end)
	end)

	t.describe("Banners", function()
		t.it("feature a new unit every four weeks and never a test unit", function()
			local first = Banners.featured(Banners.FEATURED_EPOCH, true)
			t.expect(first.startsAt).toBe(Banners.FEATURED_EPOCH)
			local seen = {}
			for i = 0, 4 do
				local banner = Banners.featured(Banners.FEATURED_EPOCH + i * Banners.FEATURED_SECONDS + 5, true)
				t.expect(seen[banner.featured :: string]).toBe(nil)
				seen[banner.featured :: string] = true
				t.expect(Units.byId[banner.featured :: string].isFixture).toBe(nil)
			end
			t.expect(first.family).toBe(Banners.standard(false).family)
		end)
	end)

	t.describe("Summon.pull", function()
		local function pull(p: any, ctx: any, count: number, bannerId: string?): any
			return (Meta.run(p, ctx, "Summon.pull", { bannerId = bannerId or "standard", count = count }, true))
		end

		t.it("resets every counter the result satisfies", function()
			-- Rolls land on: Rare, Epic, Legendary.
			local ctx = Fixtures.ctx({ previewUnits = true }, { 0, 0.7, 0.95 })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 300 })
			t.expect(pull(p, ctx, 1).data.pity).toEqual(pity(1, 1, 1))
			t.expect(pull(p, ctx, 1).data.pity).toEqual(pity(0, 2, 2))
			-- No Mythic exists, so the best rarity there is keeps that promise too.
			t.expect(pull(p, ctx, 1).data.pity).toEqual(pity(0, 0, 0))
			t.expect(p.wallet.FREE_GEMS).toBe(0)
			t.expect(Counters.get(p, "life", "SUMMONS_PERFORMED")).toBe(3)
		end)

		t.it("counts Mythic pity on its own once a Mythic exists", function()
			withMythic(function()
				local ctx = Fixtures.ctx({ previewUnits = true }, { 0 })
				local p = Fixtures.profile(ctx, { FREE_GEMS = 8000 })
				local rarities = {}
				for _ = 1, 8 do
					for _, got in pull(p, ctx, 10).data.pulls do
						table.insert(rarities, got.rarity)
					end
				end
				t.expect(rarities[30]).toBe("LEGENDARY")
				t.expect(rarities[60]).toBe("LEGENDARY")
				t.expect(rarities[74]).toBe("RARE")
				t.expect(rarities[75]).toBe("MYTHIC")
				-- The Mythic reset all three counters; five Rares since.
				t.expect(p.pity.main).toEqual(pity(5, 5, 5))
			end)
		end)

		t.it("keeps the 10 and 30 pull promises with the worst luck possible", function()
			local ctx = Fixtures.ctx({ previewUnits = true }, { 0 })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 6000 })
			local rarities = {}
			for _ = 1, 6 do
				for _, got in pull(p, ctx, 10).data.pulls do
					table.insert(rarities, got.rarity)
				end
			end
			for i, rarity in rarities do
				local expected = if i % 30 == 0 then "LEGENDARY" elseif i % 30 % 10 == 0 then "EPIC" else "RARE"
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

		t.it("shares pity between banners and pays shards for duplicates", function()
			local ctx = Fixtures.ctx({ previewUnits = true }, { 0 })
			local p = Fixtures.profile(ctx, { FREE_GEMS = 300 })
			pull(p, ctx, 1)
			local second = pull(p, ctx, 1, "featured")
			t.expect(second.data.pity).toEqual(pity(2, 2, 2))
			t.expect(second.data.pulls[1]).toEqual({
				unitId = "gale_ronin",
				rarity = "RARE",
				new = false,
				shards = 5,
			})
			t.expect(p.wallet.AWAKEN_MAT).toBe(5)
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
