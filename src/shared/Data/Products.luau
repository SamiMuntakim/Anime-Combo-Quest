--!strict
-- Everything sold for Robux. Contents are fixed and listed: the one random thing
-- Robux can lead to is a summon, through the gems in a product. Roblox bars some
-- players from that, so everything with gems also has a gem-free version of the
-- same worth, and Paid Gem packs aren't sold to them at all
-- (tests/content/products.spec checks). Players only ever see live prices from
-- Roblox.

local Cosmetics = require("./Cosmetics")
local Profile = require("../Meta/Profile")
local Seasons = require("./Seasons")
local ShopCosmetics = require("./Cosmetics/Shop")
local StandInArt = require("./StandInArt")
local Units = require("./Units")

export type Kind = "PASS" | "DEV_PRODUCT"
export type Category =
	"CURRENCY" -- Paid Gems
	| "STARTER"
	| "BUNDLE"
	| "VIP"
	| "BOOST"
	| "SLOTS"
	| "SKIN"
	| "COSMETIC"
	| "HELPER"
	| "SERVER_TREAT"
	| "SEASON"
	| "DIRECT_UNLOCK"
	| "GIFT"

export type Grants = {
	resources: { [string]: number }?,
	cosmetics: { string }?,
	units: { string }?,
	perks: { string }?, -- pass SKUs; a pass lists itself
	helperWins: number?, -- wins with double base Training XP
	revives: number?, -- for Infinite Waves
	season: string?, -- opens this season's premium track
	celebration: number?, -- seconds
}

-- What one buyer gets and reads. The server picks which version that is.
export type Version = { text: string, grants: Grants }

export type ProductDef = {
	skuId: string, -- never reuse or rename; saved in receipts
	robloxId: number, -- 0 until it is created on Roblox
	kind: Kind,
	category: Category,
	flag: string, -- see Meta/Flags
	name: string,
	text: string, -- exactly what you get, in plain words
	icon: string, -- key in the client's MenuIconData
	basePrice: number, -- what to set on Roblox. Never shown to players.
	grants: Grants,
	gemFree: Version?, -- for players barred from paid random items; always there if gems are
	isPaidRandomItem: boolean, -- gems and nothing else: never sold to those players
	once: boolean, -- one for each account
	worth: number, -- Robux of vouchers for its looks or perk, if the player already has them
	listed: boolean, -- also sold on Roblox's own shop page, where we can't check anything first
	contains: { string }?, -- sets: the SKUs inside
	giftOf: string?, -- gifts: the SKU the friend gets
	grantVersion: number, -- raise it when `grants` changes
}

-- Paste ids here after creating the pass or product on Roblox. Anything with a
-- sound needs that sound uploaded first (Battle/SoundIds); a test checks.
local ROBLOX_IDS: { [string]: number } = {}

local SKIN_PRICE = { RECOLOR = 99, EDITION = 499, SHOWPIECE = 599 }

-- What a gem becomes in a gem-free version.
local INSTEAD: { [string]: { [string]: number } } = {
	FREE_GEMS = { GOLD = 10, UNIT_XP = 2, GEAR_ORE = 0.2 },
	PAID_GEMS = { GOLD = 30, UNIT_XP = 5, GEAR_ORE = 0.5 },
}

local byId: { [string]: ProductDef } = {}
local order: { string } = {}

-- The same resources without gems, and something of equal worth in their place.
local function withoutGems(resources: { [string]: number }): { [string]: number }
	local out: { [string]: number } = {}
	for id, amount in resources do
		for other, each in INSTEAD[id] or { [id] = 1 } do
			out[other] = (out[other] or 0) + math.floor(amount * each)
		end
	end
	return out
end

local function hasGems(grants: Grants): boolean
	local resources: { [string]: number } = grants.resources or {}
	return resources.FREE_GEMS ~= nil or resources.PAID_GEMS ~= nil
end

local function add(
	skuId: string,
	price: number,
	fields: {
		kind: Kind?,
		category: Category,
		flag: string?,
		name: string,
		text: string,
		gemFreeText: string?,
		icon: string,
		grants: Grants,
		once: boolean?,
		contains: { string }?,
		giftOf: string?,
	}
)
	assert(byId[skuId] == nil, `duplicate product {skuId}`)
	local gemFree: Version? = nil
	if fields.gemFreeText then
		local grants = table.clone(fields.grants)
		grants.resources = if grants.resources then withoutGems(grants.resources) else nil
		gemFree = { text = fields.gemFreeText, grants = grants }
	end
	local worth = price
	if fields.grants.resources then
		-- The resources are handed over again; only the looks need replacing.
		worth = SKIN_PRICE.RECOLOR
		for _, id in fields.grants.cosmetics or {} do
			worth = math.max(worth, (SKIN_PRICE :: any)[Cosmetics.byId[id].tier or "RECOLOR"])
		end
	end
	byId[skuId] = {
		skuId = skuId,
		robloxId = ROBLOX_IDS[skuId] or 0,
		kind = fields.kind or "DEV_PRODUCT",
		category = fields.category,
		flag = fields.flag or "SHOP_EXPANDED",
		name = fields.name,
		text = fields.text,
		icon = fields.icon,
		basePrice = price,
		grants = fields.grants,
		gemFree = gemFree,
		isPaidRandomItem = fields.category == "CURRENCY",
		once = fields.once or false,
		worth = worth,
		listed = fields.kind == "PASS" or fields.category == "HELPER", -- Roblox always lists passes
		contains = fields.contains,
		giftOf = fields.giftOf,
		grantVersion = 1,
	}
	table.insert(order, skuId)
end

---------------------------------------------------------------------------
-- Paid Gems. The first pack of each size is doubled (Meta/Purchases).
---------------------------------------------------------------------------

for _, pack in { { 79, 90 }, { 199, 250 }, { 399, 550 }, { 999, 1500 } } do
	local price, gems = pack[1], pack[2]
	add(`PRODUCT_GEMS_{price}`, price, {
		category = "CURRENCY",
		flag = "PAID_SUMMON",
		name = `{if gems >= 1000 then "1,500" else gems} Paid Gems`,
		text = "For the paid 10x summon. The first time you buy this pack, you get twice as many.",
		gemFreeText = "Gold, Training XP and Forge Ore for your team.",
		icon = "PAID_GEMS",
		grants = { resources = { PAID_GEMS = gems } },
	})
end

---------------------------------------------------------------------------
-- Passes
---------------------------------------------------------------------------

local function pass(
	skuId: string,
	price: number,
	category: Category,
	name: string,
	icon: string,
	text: string,
	more: { cosmetics: { string }?, flag: string?, gemFreeText: string? }?
)
	local extra: any = more or {}
	add(skuId, price, {
		kind = "PASS",
		category = category,
		flag = extra.flag,
		name = name,
		text = text,
		gemFreeText = extra.gemFreeText,
		icon = icon,
		grants = { perks = { skuId }, cosmetics = extra.cosmetics },
	})
end

pass(
	"PASS_COMBO_SOUND",
	35,
	"COSMETIC",
	"Fanfare Finish",
	"SOUND",
	"A little fanfare when your combo reaches 16 hits. Only you hear it. Yours to keep.",
	{ flag = "SHOP_CORE", cosmetics = { "sound_fanfare" } }
)
pass(
	"PASS_VIP",
	199,
	"VIP",
	"VIP",
	"CROWN",
	"25% more Gems from playing and 50 Gems every day. Plus the gold VIP nameplate, frame, aura and victory pose.",
	{
		cosmetics = { "title_vip", "frame_vip", "aura_vip", "pose_vip" },
		gemFreeText = "25% more Gold from playing, and Gold, Training XP and Forge Ore every day. Plus the gold VIP nameplate, frame, aura and victory pose.",
	}
)
pass(
	"PASS_DOUBLE_DROPS",
	399,
	"BOOST",
	"2x Drops",
	"CHEST",
	"Twice the plain gear and Forge Ore from every battle you win. It doesn't change unique items or summons."
)
pass(
	"PASS_SPEED_3X",
	149,
	"BOOST",
	"3x Speed",
	"BOLT",
	"Adds 3x to the speed button in battles. 1x and 2x are free for everyone."
)
pass("PASS_GEAR_BAG", 149, "SLOTS", "Bigger Gear Bag", "WEAPON", "250 more gear slots, for 400 in total.")
pass(
	"PASS_SKIP_SUMMON",
	99,
	"BOOST",
	"Quick Summons",
	"SUMMON",
	"Skip summon animations and go straight to who you got. Mythic scenes still play. Turn it on or off in Settings."
)
pass("PASS_PET_BAG", 149, "SLOTS", "More Pet Room", "HEART", "Room for 100 more pets.", { flag = "PETS" })

---------------------------------------------------------------------------
-- Bundles: one for each account
---------------------------------------------------------------------------

add("BUNDLE_STARTER", 99, {
	category = "STARTER",
	flag = "SHOP_CORE",
	name = "Starter Bundle",
	text = "1,000 Gems for 10 summons, double Training XP on your next 5 wins, the Midnight Flash skin, and the Midnight Frame and Trail.",
	gemFreeText = "10,000 Gold, 2,000 Training XP, 200 Forge Ore, double Training XP on your next 5 wins, the Midnight Flash skin, and the Midnight Frame and Trail.",
	icon = "GIFT",
	grants = {
		resources = { FREE_GEMS = 1000 },
		helperWins = 5,
		cosmetics = { "skin_yellow_flash_midnight", "frame_midnight", "trail_midnight" },
	},
	once = true,
})
add("BUNDLE_HERO", 499, {
	category = "BUNDLE",
	name = "Hero Bundle",
	text = "500 Paid Gems for one paid 10x summon, 1,000 Gems, 2,000 Training XP, double Training XP on your next 15 wins, and the Hero Frame and Trail.",
	gemFreeText = "25,000 Gold, 6,500 Training XP, 450 Forge Ore, double Training XP on your next 15 wins, and the Hero Frame and Trail.",
	icon = "BOLT",
	grants = {
		resources = { PAID_GEMS = 500, FREE_GEMS = 1000, UNIT_XP = 2000 },
		helperWins = 15,
		cosmetics = { "frame_hero", "trail_hero" },
	},
	once = true,
})
add("BUNDLE_LEGEND", 1499, {
	category = "BUNDLE",
	name = "Legend Bundle",
	text = "2,000 Paid Gems for four paid 10x summons, 3,000 Gems, 6,000 Training XP, 600 Forge Ore, and the Legend Nameplate, Frame and Aura.",
	gemFreeText = "90,000 Gold, 22,000 Training XP, 2,200 Forge Ore, and the Legend Nameplate, Frame and Aura.",
	icon = "CROWN",
	grants = {
		resources = { PAID_GEMS = 2000, FREE_GEMS = 3000, UNIT_XP = 6000, GEAR_ORE = 600 },
		cosmetics = { "title_legend", "frame_legend", "aura_legend" },
	},
	once = true,
})

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

for _, helper in { { 5, 29, "SHOP_CORE" }, { 15, 79, "SHOP_EXPANDED" } } :: { { any } } do
	local wins, price, flag = helper[1], helper[2], helper[3]
	add(`PRODUCT_XP_{wins}`, price, {
		category = "HELPER",
		flag = flag,
		name = `Training Helper x{wins}`,
		text = `Double base Training XP on your next {wins} wins. It only counts down when you win.`,
		icon = "XP",
		grants = { helperWins = wins },
	})
end
add("PRODUCT_REVIVE", 49, {
	category = "HELPER",
	name = "Wave Revive",
	text = "Lost a wave in Infinite Waves? Go on from that wave instead of your checkpoint. Up to 3 times in one run. It waits until you use it.",
	icon = "HEART",
	grants = { revives = 1 },
})

---------------------------------------------------------------------------
-- Looks
---------------------------------------------------------------------------

add("SOUND_DEEP_BOOM", 35, {
	category = "COSMETIC",
	name = "Deep Boom Finish",
	text = "A deep boom when your combo reaches 16 hits. Only you hear it. Yours to keep.",
	icon = "SOUND",
	grants = { cosmetics = { "sound_deep_boom" } },
})
for _, id in { "aura_firefly", "aura_storm", "aura_blossom_rain", "trail_bubbles" } do
	local def = Cosmetics.byId[id]
	add(string.upper(id), 49, {
		category = "COSMETIC",
		name = def.name,
		text = `{def.text} Yours to keep.`,
		icon = "BOLT",
		grants = { cosmetics = { id } },
	})
end

-- One product per skin in Cosmetics/Shop, except the one in the Starter Bundle.
local SKIN_EXTRAS: { [string]: { string } } = {
	skin_lightning_avenger_tempest = { "aura_emerald_tempest", "frame_emerald_tempest" },
	skin_limitless_frost_cosmic = { "aura_cosmic_frost", "frame_cosmic_frost" },
}

for _, def in ShopCosmetics do
	local id: string = def.id
	if def.kind ~= "SKIN" or table.find(byId.BUNDLE_STARTER.grants.cosmetics :: { string }, id) then
		continue
	end
	local contents = { id }
	local text = `For {Units.byId[def.unitId :: string].name}. {def.text}`
	if SKIN_EXTRAS[id] then
		table.move(SKIN_EXTRAS[id], 1, #SKIN_EXTRAS[id], 2, contents)
		text ..= " Aura and frame included."
	end
	add(`SKIN_{def.tier}_{string.upper(string.sub(id, #"skin_" + 1))}`, (SKIN_PRICE :: any)[def.tier], {
		category = "SKIN",
		name = def.name,
		text = text,
		icon = "STAR",
		grants = { cosmetics = contents },
	})
end

---------------------------------------------------------------------------
-- Sets: the same things cheaper together
---------------------------------------------------------------------------

add("BUNDLE_PASSES", 799, {
	category = "BUNDLE",
	name = "Five Pass Bundle",
	text = "Five passes in one: VIP, 2x Drops, 3x Speed, Bigger Gear Bag and Quick Summons. Yours to keep.",
	icon = "STAR",
	grants = { perks = { "PASS_VIP", "PASS_DOUBLE_DROPS", "PASS_SPEED_3X", "PASS_GEAR_BAG", "PASS_SKIP_SUMMON" } },
	contains = { "PASS_VIP", "PASS_DOUBLE_DROPS", "PASS_SPEED_3X", "PASS_GEAR_BAG", "PASS_SKIP_SUMMON" },
})
local lantern, lanternSkins = {}, {}
for _, unitId in { "yellow_flash", "lightning_avenger", "orange_fox_ninja", "crimson_crow", "limitless_frost" } do
	table.insert(lantern, `SKIN_EDITION_{string.upper(unitId)}_LANTERN`)
	table.insert(lanternSkins, `skin_{unitId}_lantern`)
end
add("BUNDLE_FESTIVAL_LANTERN", 1999, {
	category = "BUNDLE",
	name = "Lantern Festival Set",
	text = "All five Lantern skins: Flash, Thunder, Fox, Crow and Frost. Yours to keep.",
	icon = "SHOP",
	grants = { cosmetics = lanternSkins },
	contains = lantern,
})

---------------------------------------------------------------------------
-- Units at a fixed price. Everyone already has the starters.
---------------------------------------------------------------------------

local UNIT_PRICE: { [string]: number } = { EPIC = 149, LEGENDARY = 399, MYTHIC = 799 }
for _, unitId in Units.roster do
	local unit = Units.byId[unitId]
	if UNIT_PRICE[unit.rarity] and not table.find(Profile.STARTERS, unitId) and not table.find(StandInArt, unitId) then
		add(`UNLOCK_{string.upper(unitId)}`, UNIT_PRICE[unit.rarity], {
			category = "DIRECT_UNLOCK",
			flag = "DIRECT_UNLOCK",
			name = unit.name,
			text = `{unit.name} joins your team at level 1. No luck involved.`,
			icon = "TEAM",
			grants = { units = { unitId } },
		})
	end
end

add("PRODUCT_SERVER_CELEBRATION", 49, {
	category = "SERVER_TREAT",
	flag = "SERVER_CELEBRATION",
	name = "Server Celebration",
	text = "Fireworks for this server, and everyone here gets 1.5x Training XP from battles for 15 minutes.",
	icon = "EVENT",
	grants = { celebration = 15 * 60 },
})

for _, season in Seasons.list do
	add(`{string.upper(season.id)}_PREMIUM`, 299, {
		category = "SEASON",
		flag = "SEASON_PASS",
		name = `{season.name} Premium`,
		text = "Opens the premium track for this season: looks only. Tiers you already reached open right away.",
		icon = "SEASON",
		grants = { season = season.id },
	})
end

---------------------------------------------------------------------------
-- Gifts. Roblox needs a separate product to give a friend the same thing.
---------------------------------------------------------------------------

local VOUCHERS = " If they already have it by then, they get skin vouchers of the same value."
local IF_OWNED: { [string]: string } = {
	VIP = VOUCHERS,
	BOOST = VOUCHERS,
	SLOTS = VOUCHERS,
	SKIN = VOUCHERS,
	COSMETIC = VOUCHERS,
	SEASON = VOUCHERS,
	STARTER = " If they already have the looks in it by then, they get a skin voucher for those.",
	BUNDLE = " If they already have a part of it by then, they get skin vouchers for that part.",
	DIRECT_UNLOCK = " If they already have this unit by then, it counts as a duplicate.",
}

local giftFor: { [string]: string } = {}
for _, skuId in table.clone(order) do
	local def = byId[skuId]
	if def.category ~= "SERVER_TREAT" then
		local giftSku = `GIFT_{skuId}`
		giftFor[skuId] = giftSku
		add(giftSku, def.basePrice, {
			category = "GIFT",
			flag = "GIFTS",
			name = `Gift: {def.name}`,
			text = `Your friend gets {def.name} in their inbox.{IF_OWNED[def.category] or ""}`,
			icon = "GIFT",
			grants = def.grants,
			giftOf = skuId,
		})
		byId[giftSku].isPaidRandomItem = def.isPaidRandomItem
		byId[giftSku].gemFree = def.gemFree
	end
end

local passes: { string } = {}
local byProductId: { [number]: ProductDef } = {} -- developer products only
local byCosmetic: { [string]: ProductDef } = {} -- the single item that sells it
for _, skuId in order do
	local def = byId[skuId]
	if def.kind == "PASS" then
		table.insert(passes, skuId)
	elseif def.robloxId ~= 0 then
		assert(byProductId[def.robloxId] == nil, `{skuId} shares its Roblox id`)
		byProductId[def.robloxId] = def
	end
	if def.category == "SKIN" or (def.category == "COSMETIC" and def.kind == "DEV_PRODUCT") then
		byCosmetic[(def.grants.cosmetics :: { string })[1]] = def
	end
end

-- What this product is for one player. `restricted` as in Ctx.
local function version(product: ProductDef, restricted: boolean): Version
	return if restricted and product.gemFree then product.gemFree else { text = product.text, grants = product.grants }
end

return table.freeze({
	SKIN_PRICE = table.freeze(SKIN_PRICE),
	byId = table.freeze(byId),
	order = table.freeze(order),
	passes = table.freeze(passes),
	byProductId = table.freeze(byProductId),
	byCosmetic = table.freeze(byCosmetic),
	giftFor = table.freeze(giftFor), -- skuId -> the product that gifts it
	version = version,
	hasGems = hasGems,
	withoutGems = withoutGems,
})
