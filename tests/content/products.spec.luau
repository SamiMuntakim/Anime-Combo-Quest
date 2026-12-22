--!strict
-- Compliance audit: follows everything Robux can buy to the end and fails on
-- anything that isn't fixed and listed, or that could bring gems to a player
-- Roblox bars from paid random items.

local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Economy = require("../../src/shared/Data/Economy")
local Flags = require("../../src/shared/Meta/Flags")
local MenuIconData = require("../../src/client/UI/MenuIconData")
local Products = require("../../src/shared/Data/Products")
local Profile = require("../../src/shared/Meta/Profile")
local Purchases = require("../../src/shared/Meta/Purchases")
local Seasons = require("../../src/shared/Data/Seasons")
local ShopCosmetics = require("../../src/shared/Data/Cosmetics/Shop")
local SoundIds = require("../../src/client/Battle/SoundIds")
local StandInArt = require("../../src/shared/Data/StandInArt")
local Units = require("../../src/shared/Data/Units")

local CEILING = 1999
-- The only things a product may hold. No gear, tokens, points or dice.
local ALLOWED = {
	resources = true,
	cosmetics = true,
	units = true,
	perks = true,
	helperWins = true,
	revives = true,
	season = true,
	celebration = true,
}
local RESOURCES = { PAID_GEMS = true, FREE_GEMS = true, GOLD = true, UNIT_XP = true, GEAR_ORE = true }
-- How a text writes the resources it lists.
local WORDS =
	{ PAID_GEMS = "Paid Gems", FREE_GEMS = "Gems", GOLD = "Gold", UNIT_XP = "Training XP", GEAR_ORE = "Forge Ore" }
local PRESSURE = { "hurry", "last chance", "limited", "only today", "don't miss", "best value", "lucky", "chance" }

return function(t)
	local function each(check: (def: Products.ProductDef) -> string?)
		for _, skuId in Products.order do
			local problem = check(Products.byId[skuId])
			if problem then
				error(`{skuId}: {problem}`, 0)
			end
		end
	end

	t.describe("Product audit", function()
		t.it("holds only fixed, allowed contents", function()
			each(function(def)
				if next(def.grants) == nil then
					return "gives nothing"
				end
				for key in def.grants :: any do
					if not ALLOWED[key] then
						return `may not give {key}`
					end
				end
				for _, id in def.grants.cosmetics or {} do
					if not Cosmetics.byId[id] then
						return `unknown cosmetic {id}`
					end
				end
				for id in def.grants.resources or {} do
					if not RESOURCES[id] then
						return `may not give {id}`
					end
				end
				for _, id in def.grants.perks or {} do
					if Products.byId[id].kind ~= "PASS" then
						return `{id} is not a pass`
					end
				end
				for _, id in def.grants.units or {} do
					local unit = Units.byId[id]
					if not unit or unit.isFixture then
						return `can't sell unit {id}`
					end
				end
				return nil
			end)
		end)

		t.it("everything with gems has a gem-free version of its own", function()
			each(function(def)
				local free = def.gemFree
				if not Products.hasGems(def.grants) then
					return if free
							and def.skuId ~= "PASS_VIP"
							and def.giftOf ~= "PASS_VIP"
						then "has two versions but no gems"
						else nil
				elseif not free or Products.hasGems(free.grants) then
					return "needs a version without gems"
				elseif free.text == def.text and not def.giftOf then
					return "the gem-free version needs its own text"
				elseif def.isPaidRandomItem ~= (Products.byId[def.giftOf or def.skuId].category == "CURRENCY") then
					return "only packs of nothing but gems are closed to restricted players"
				end
				for key, value in def.grants :: any do
					if key ~= "resources" then
						t.expect((free.grants :: any)[key]).toEqual(value)
					end
				end
				return nil
			end)
		end)

		t.it("lists the exact amounts in the text, in both versions", function()
			local function written(amount: number): string
				return if amount >= 1000 then string.format("%d,%03d", amount // 1000, amount % 1000) else `{amount}`
			end
			each(function(def)
				if def.category ~= "STARTER" and def.category ~= "BUNDLE" then
					return nil
				end
				for _, version in { { text = def.text, grants = def.grants }, def.gemFree or def } :: { any } do
					for id, amount in version.grants.resources or {} do
						local words = `{written(amount)} {(WORDS :: any)[id]}`
						if not string.find(version.text, words, 1, true) then
							return `the text doesn't say "{words}"`
						end
					end
					for _, id in version.grants.cosmetics or {} do
						local name = Cosmetics.byId[id].name
						local last = string.match(name, "%a+$") :: string
						if not string.find(version.text, last, 1, true) and Cosmetics.byId[id].kind ~= "TITLE" then
							return `the text doesn't name {name}`
						end
					end
				end
				return nil
			end)
		end)

		t.it("Paid Gem packs come out clean against the paid 10x summon", function()
			local ten = Economy.PAID_PULL_COST * 10
			local best = 0
			for _, skuId in { "PRODUCT_GEMS_79", "PRODUCT_GEMS_199", "PRODUCT_GEMS_399", "PRODUCT_GEMS_999" } do
				local def = Products.byId[skuId]
				local gems = (def.grants.resources :: any).PAID_GEMS
				t.expect(gems / def.basePrice > best).toBe(true) -- a bigger pack is never worse
				best = gems / def.basePrice
				t.expect(def.flag).toBe("PAID_SUMMON")
			end
			t.expect((Products.byId.PRODUCT_GEMS_999.grants.resources :: any).PAID_GEMS % ten).toBe(0)
			t.expect((Products.byId.PRODUCT_GEMS_199.grants.resources :: any).PAID_GEMS * 2).toBe(ten)
		end)

		t.it("season premium tracks hold cosmetics and nothing else", function()
			for _, season in Seasons.list do
				t.expect(Products.byId[`{string.upper(season.id)}_PREMIUM`].grants.season).toBe(season.id)
				for i, tier in season.tiers do
					for key in tier.paid :: any do
						if key ~= "cosmetics" then
							error(`{season.id} tier {i}: premium may not give {key}`, 0)
						end
					end
					for _, id in tier.paid.cosmetics or {} do
						if not Cosmetics.byId[id] then
							error(`{season.id} tier {i}: unknown cosmetic {id}`, 0)
						elseif Products.byCosmetic[id] then
							error(`{season.id} tier {i}: {id} is also sold, so a refund could take the wrong one`, 0)
						end
					end
				end
			end
		end)

		t.it("costs a whole number of Robux up to the ceiling", function()
			each(function(def)
				local price = def.basePrice
				return if price < 1 or price > CEILING or price % 1 ~= 0 then `price {price}` else nil
			end)
		end)

		t.it("has an icon, a name and a calm description", function()
			each(function(def)
				if not (MenuIconData.glyphs :: any)[def.icon] or def.name == "" or #def.text < 15 then
					return "needs an icon, a name and a description"
				end
				for _, word in PRESSURE do
					if string.find(string.lower(`{def.name} {def.text}`), word, 1, true) then
						return `says "{word}"`
					end
				end
				return nil
			end)
		end)

		t.it("belongs to a real feature flag", function()
			each(function(def)
				return if Flags.list[def.flag] then nil else `unknown flag {def.flag}`
			end)
		end)

		t.it("only the three test products are live at first", function()
			local live = {}
			for _, skuId in Products.order do
				if Products.byId[skuId].flag == "SHOP_CORE" then
					table.insert(live, `{skuId} {Products.byId[skuId].basePrice}`)
				end
			end
			t.expect(live).toEqual({ "PASS_COMBO_SOUND 35", "BUNDLE_STARTER 99", "PRODUCT_XP_5 29" })
		end)

		t.it("lists on Roblox's own shop only what is safe without our checks", function()
			each(function(def)
				if def.kind == "PASS" then
					return if def.listed then nil else "Roblox always lists passes"
				end
				return if def.listed and def.category ~= "HELPER" then "must be unlisted" else nil
			end)
		end)

		t.it("sets are really cheaper than their parts", function()
			local sets = 0
			each(function(def)
				if not def.contains or def.giftOf then
					return nil
				end
				sets += 1
				local total, looks, perks = 0, {}, {}
				for _, partId in def.contains do
					local part = Products.byId[partId]
					if not part or part.contains or part.flag ~= def.flag then
						return `{partId} can't be bought on its own`
					end
					total += part.basePrice
					if part.kind == "PASS" then
						table.insert(perks, partId)
					else
						table.move(part.grants.cosmetics or {}, 1, 9, #looks + 1, looks)
					end
				end
				t.expect(def.grants).toEqual(if #perks > 0 then { perks = perks } else { cosmetics = looks } :: any)
				return if def.basePrice < total then nil else `costs {def.basePrice}, the parts {total}`
			end)
			t.expect(sets).toBe(2)
		end)

		t.it("bundles are one for each account", function()
			each(function(def)
				local bundle = (def.category == "STARTER" or def.category == "BUNDLE") and not def.contains
				return if def.once ~= bundle then "only bundles, and every bundle" else nil
			end)
		end)

		t.it("everything but the server celebration has a gift version at the same price", function()
			each(function(def)
				if (def.giftOf ~= nil) ~= (def.category == "GIFT") then
					return "gift without an item, or an item marked as a gift"
				elseif def.giftOf then
					local item = Products.byId[def.giftOf]
					t.expect(def.basePrice).toBe(item.basePrice)
					t.expect(def.grants).toEqual(item.grants)
					t.expect(def.gemFree).toEqual(item.gemFree)
					t.expect(def.kind).toBe("DEV_PRODUCT")
				elseif (Products.giftFor[def.skuId] ~= nil) ~= (def.category ~= "SERVER_TREAT") then
					return "needs a gift version"
				end
				return nil
			end)
		end)

		t.it("sells every unit with its own art at its rarity's price, except the starters", function()
			local price: { [string]: number } = { EPIC = 149, LEGENDARY = 399, MYTHIC = 799 }
			for _, unitId in Units.roster do
				local def = Products.byId[`UNLOCK_{string.upper(unitId)}`]
				local sold = price[Units.byId[unitId].rarity]
					and not table.find(Profile.STARTERS, unitId)
					and not table.find(StandInArt, unitId)
				t.expect(def ~= nil).toBe(sold ~= nil and sold ~= false)
				if def then
					t.expect(def.basePrice).toBe(price[Units.byId[unitId].rarity])
				end
			end
		end)

		t.it("sells nothing for units on stand-in art", function()
			each(function(def)
				for _, id in def.grants.cosmetics or {} do
					local unitId = Cosmetics.byId[id].unitId
					if unitId and table.find(StandInArt, unitId) then
						return `{id} is a palette of art that will be replaced`
					end
				end
				return nil
			end)
		end)

		t.it("every price has a voucher for skins", function()
			for tier, price in Products.SKIN_PRICE :: any do
				t.expect(Purchases.tierFor(price)).toBe(tier)
				t.expect(Purchases.vouchersFor(price)).toEqual({ tier })
			end
		end)

		t.it("every cosmetic is sold by one product, never by a pass and a product", function()
			local seller: { [string]: string } = {}
			each(function(def)
				if def.contains or def.giftOf then
					return nil
				end
				for _, id in def.grants.cosmetics or {} do
					if seller[id] then
						return `{id} is also in {seller[id]}`
					end
					seller[id] = def.skuId
				end
				return nil
			end)
			for _, cosmetic in ShopCosmetics do
				if not seller[cosmetic.id] then
					error(`{cosmetic.id} is in the shop list but nothing sells it`, 0)
				end
			end
		end)

		t.it("ids fit in a saved action argument", function()
			each(function(def)
				return if #def.skuId > 64 then "id too long" else nil
			end)
		end)
	end)

	t.describe("Shop cosmetics", function()
		t.it("every unit with art has a recolor and an edition for sale", function()
			for _, unitId in Units.roster do
				local tiers: { [string]: boolean } = {}
				for _, def in ShopCosmetics do
					if def.unitId == unitId and Products.byCosmetic[def.id] then
						tiers[def.tier] = true
					end
				end
				if not table.find(StandInArt, unitId) and not (tiers.RECOLOR and tiers.EDITION) then
					error(`{unitId}: needs a recolor and an edition`, 0)
				end
			end
		end)

		t.it("skins are complete and look different from each other", function()
			local looks: { [string]: { any } } = {}
			for _, def in ShopCosmetics do
				if def.kind ~= "SKIN" then
					continue
				end
				t.expect(Units.byId[def.unitId] ~= nil).toBe(true)
				if (def.tier == "RECOLOR") == (def.color ~= nil and def.color2 ~= nil) then
					error(`{def.id}: editions and showpieces glow, recolors don't`, 0)
				end
				looks[def.unitId] = looks[def.unitId] or { { hue = 0, saturation = 1 } }
				for _, other in looks[def.unitId] do
					local turn = math.abs((def.recolor.hue - other.hue + 180) % 360 - 180)
					if turn < 25 and math.abs(def.recolor.saturation - other.saturation) < 0.4 then
						error(`{def.id}: too close to another look`, 0)
					end
				end
				table.insert(looks[def.unitId], def.recolor)
			end
		end)

		t.it("sounds on sale exist", function()
			for _, def in ShopCosmetics do
				if def.kind == "FINISHER_SOUND" and not SoundIds[def.sound] then
					error(`{def.id}: no sound {def.sound}`, 0)
				end
			end
		end)

		t.it("a finisher sound is its own sound, and uploaded before it is sold", function()
			local used: { [string]: string } = {}
			for id, def in Cosmetics.byId do
				if def.kind == "FINISHER_SOUND" then
					local key = def.sound :: string
					t.expect(string.sub(key, 1, 9)).toBe("finisher_")
					t.expect(used[key]).toBe(nil)
					used[key] = id
					local entry = SoundIds[key]
					for other, against in SoundIds do
						if other ~= key and against.standIn == entry.standIn then
							t.expect(math.abs(against.standInSpeed - entry.standInSpeed) >= 0.25).toBe(true)
						end
					end
				end
			end
			for _, product in Products.byId do
				for _, id in product.grants.cosmetics or {} do
					local key = Cosmetics.byId[id].sound
					if key and product.robloxId ~= 0 and SoundIds[key].id == 0 then
						error(`{product.skuId} is on sale but {key} isn't uploaded`, 0)
					end
				end
			end
		end)
	end)
end
