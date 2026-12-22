--!strict
-- Compliance audit: follows everything Robux can buy to the end and fails on
-- anything that isn't a fixed cosmetic, unit, helper or slot.

local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Flags = require("../../src/shared/Meta/Flags")
local MenuIconData = require("../../src/client/UI/MenuIconData")
local Products = require("../../src/shared/Data/Products")
local Seasons = require("../../src/shared/Data/Seasons")
local ShopCosmetics = require("../../src/shared/Data/Cosmetics/Shop")
local SoundIds = require("../../src/client/Battle/SoundIds")
local Units = require("../../src/shared/Data/Units")

local CEILING = 1299
-- The only things a product may hold. No resources, gear, tokens or dice.
local ALLOWED = {
	cosmetics = true,
	units = true,
	helperWins = true,
	season = true,
	celebration = true,
	gearSlots = true,
}
-- Safe to sell where we can't check anything first.
local LISTABLE = { XP_HELPER = true }
-- Drawn with stand-in art for now.
local NO_ART =
	{ iron_monk = true, gale_ronin = true, venom_shade = true, lotus_sage = true, cherry_blossom_medic = true }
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
				for _, id in def.grants.units or {} do
					local unit = Units.byId[id]
					if not unit or unit.isFixture then
						return `can't sell unit {id}`
					end
				end
				return nil
			end)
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
			t.expect(live).toEqual({ "PASS_STARTER_STYLE 49", "PASS_COMBO_SOUND 35", "PRODUCT_XP_5 29" })
		end)

		t.it("lists on Roblox's own shop only what is safe without our checks", function()
			each(function(def)
				if def.kind == "PASS" then
					return if def.listed then nil else "Roblox always lists passes"
				end
				return if def.listed and not LISTABLE[def.refund] then "must be unlisted" else nil
			end)
		end)

		t.it("bundles are really cheaper than their parts", function()
			local bundles = 0
			each(function(def)
				if not def.contains then
					return if def.category == "BUNDLE" then "bundle without parts" else nil
				end
				bundles += 1
				local total, contents = 0, {}
				for _, partId in def.contains do
					local part = Products.byId[partId]
					if not part or part.kind == "PASS" or part.contains or part.flag ~= def.flag then
						return `{partId} can't be bought on its own`
					end
					total += part.basePrice
					for _, id in part.grants.cosmetics or {} do
						table.insert(contents, id)
					end
				end
				t.expect(def.grants).toEqual({ cosmetics = contents })
				return if def.basePrice < total then nil else `costs {def.basePrice}, the parts {total}`
			end)
			t.expect(bundles).toBe(2)
		end)

		t.it("gifts match what they give and are cosmetic", function()
			each(function(def)
				if (def.giftOf ~= nil) ~= (def.category == "GIFT") then
					return "gift without an item, or an item marked as a gift"
				end
				if def.giftOf then
					local item = Products.byId[def.giftOf]
					if item.category ~= "SKIN" or item.basePrice ~= def.basePrice or def.refund ~= "GIFT" then
						return "must cost the same as a skin and refund as a gift"
					end
					t.expect(def.grants).toEqual(item.grants)
				end
				return nil
			end)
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
				if not NO_ART[unitId] and not (tiers.RECOLOR and tiers.EDITION) then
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
