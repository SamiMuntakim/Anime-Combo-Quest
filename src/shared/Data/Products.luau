--!strict
-- Everything sold for Robux. Contents are fixed: a product can never hold gems,
-- gear, event tokens or anything random, directly or through a bundle, season
-- or gift (tests/content/products.spec checks). Players only ever see live
-- prices from Roblox.

local Cosmetics = require("./Cosmetics")
local Profile = require("../Meta/Profile")
local Seasons = require("./Seasons")
local ShopCosmetics = require("./Cosmetics/Shop")
local Units = require("./Units")

export type Kind = "PASS" | "DEV_PRODUCT"
export type Category =
	"STARTER"
	| "VIP"
	| "SKIN"
	| "COSMETIC"
	| "BUNDLE"
	| "SLOTS"
	| "HELPER"
	| "SERVER_TREAT"
	| "SEASON"
	| "DIRECT_UNLOCK"
	| "GIFT"

-- What happens when Roblox refunds it.
export type Refund =
	"PASS" -- Roblox takes the pass back; the live check does the rest
	| "STORAGE_PASS" -- same; gear over the limit stays, no room for more
	| "PRESETS_PASS" -- same; extra teams stay, read-only
	| "COSMETIC" -- taken back and unequipped
	| "XP_HELPER" -- wins not used yet are taken back
	| "UNIT" -- taken back if it was never upgraded
	| "SEASON" -- premium track closes and its cosmetics are taken back
	| "GIFT" -- taken back from the friend who got it
	| "NONE" -- already enjoyed by the whole server

export type Grants = {
	cosmetics: { string }?,
	units: { string }?,
	helperWins: number?, -- wins with double base Training XP
	season: string?, -- opens this season's premium track
	celebration: number?, -- seconds
	teamPresets: number?, -- passes; read from Ctx.passes, listed here for the audit
	gearSlots: number?,
}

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
	refund: Refund,
	listed: boolean, -- also sold on Roblox's own shop page, where we can't check anything first
	contains: { string }?, -- bundles: the SKUs inside
	giftOf: string?, -- gifts: the SKU the friend gets
	grantVersion: number, -- raise it when `grants` changes
}

-- Paste ids here after creating the pass or product on Roblox. Anything with a
-- sound needs that sound uploaded first (Battle/SoundIds); a test checks.
local ROBLOX_IDS: { [string]: number } = {}

local byId: { [string]: ProductDef } = {}
local order: { string } = {}

local function add(
	skuId: string,
	price: number,
	fields: {
		kind: Kind?,
		category: Category,
		flag: string?,
		name: string,
		text: string,
		icon: string, -- key in the client's MenuIconData
		grants: Grants,
		refund: Refund,
		listed: boolean?,
		contains: { string }?,
		giftOf: string?,
	}
)
	assert(byId[skuId] == nil, `duplicate product {skuId}`)
	local def: ProductDef = {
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
		refund = fields.refund,
		listed = fields.listed or fields.kind == "PASS", -- Roblox always lists passes
		contains = fields.contains,
		giftOf = fields.giftOf,
		grantVersion = 1,
	}
	byId[skuId] = def
	table.insert(order, skuId)
end

-- Public test (M3): exactly these three.
add("PASS_STARTER_STYLE", 49, {
	kind = "PASS",
	category = "STARTER",
	flag = "SHOP_CORE",
	name = "Starter Style",
	text = "Midnight Flash skin for Yellow Flash, the Midnight Frame and the Midnight Trail. Yours to keep.",
	icon = "STAR",
	grants = { cosmetics = { "skin_yellow_flash_midnight", "frame_midnight", "trail_midnight" } },
	refund = "PASS",
})
add("PASS_COMBO_SOUND", 35, {
	kind = "PASS",
	category = "COSMETIC",
	flag = "SHOP_CORE",
	name = "Fanfare Finish",
	text = "A little fanfare when your combo reaches 16 hits. Only you hear it. Yours to keep.",
	icon = "SOUND",
	grants = { cosmetics = { "sound_fanfare" } },
	refund = "PASS",
})
add("PRODUCT_XP_5", 29, {
	category = "HELPER",
	flag = "SHOP_CORE",
	name = "Training Helper x5",
	text = "Double base Training XP on your next 5 wins. It only counts down when you win.",
	icon = "XP",
	grants = { helperWins = 5 },
	refund = "XP_HELPER",
	listed = true,
})

-- Expansion (M4).
add("PRODUCT_XP_15", 79, {
	category = "HELPER",
	name = "Training Helper x15",
	text = "Double base Training XP on your next 15 wins. It only counts down when you win.",
	icon = "XP",
	grants = { helperWins = 15 },
	refund = "XP_HELPER",
	listed = true,
})
add("PASS_PRESETS", 99, {
	kind = "PASS",
	category = "SLOTS",
	name = "More Teams",
	text = "Save 3 more teams, for 6 in total.",
	icon = "TEAM",
	grants = { teamPresets = 3 },
	refund = "PRESETS_PASS",
})
add("PASS_GEAR_BAG", 149, {
	kind = "PASS",
	category = "SLOTS",
	name = "Bigger Gear Bag",
	text = "250 more gear slots, for 400 in total.",
	icon = "WEAPON",
	grants = { gearSlots = 250 },
	refund = "STORAGE_PASS",
})
add("PASS_VIP", 299, {
	kind = "PASS",
	category = "VIP",
	name = "VIP Style",
	text = "Gold nameplate, Golden Frame, Golden Aura and Golden Victory pose. Looks only: no extra power or rewards.",
	icon = "CROWN",
	grants = { cosmetics = { "title_vip", "frame_vip", "aura_vip", "pose_vip" } },
	refund = "PASS",
})

add("SOUND_DEEP_BOOM", 35, {
	category = "COSMETIC",
	name = "Deep Boom Finish",
	text = "A deep boom when your combo reaches 16 hits. Only you hear it. Yours to keep.",
	icon = "SOUND",
	grants = { cosmetics = { "sound_deep_boom" } },
	refund = "COSMETIC",
})
for _, id in { "aura_firefly", "aura_storm" } do
	local def = Cosmetics.byId[id]
	add(string.upper(id), 49, {
		category = "COSMETIC",
		name = def.name,
		text = `{def.text} Yours to keep.`,
		icon = "BOLT",
		grants = { cosmetics = { id } },
		refund = "COSMETIC",
	})
end

-- One product per skin in Cosmetics/Shop, except the one in Starter Style.
local SKIN_PRICE = { RECOLOR = 49, EDITION = 199, SHOWPIECE = 399 }
local SKIN_EXTRAS: { [string]: { string } } = {
	skin_lightning_avenger_tempest = { "aura_emerald_tempest", "frame_emerald_tempest" },
	skin_limitless_frost_cosmic = { "aura_cosmic_frost", "frame_cosmic_frost" },
}

local function skinSku(cosmeticId: string): string
	local def = Cosmetics.byId[cosmeticId]
	return `SKIN_{def.tier}_{string.upper(string.sub(cosmeticId, #"skin_" + 1))}`
end

for _, def in ShopCosmetics do
	local id: string = def.id
	local inPass = table.find(byId.PASS_STARTER_STYLE.grants.cosmetics :: { string }, id)
	if def.kind ~= "SKIN" or inPass then
		continue
	end
	local contents = { id }
	local text = `For {Units.byId[def.unitId :: string].name}. {def.text}`
	if SKIN_EXTRAS[id] then
		table.move(SKIN_EXTRAS[id], 1, #SKIN_EXTRAS[id], 2, contents)
		text ..= " Comes with a matching aura and frame for your profile."
	end
	add(skinSku(id), SKIN_PRICE[def.tier :: string], {
		category = "SKIN",
		name = def.name,
		text = text,
		icon = "STAR",
		grants = { cosmetics = contents },
		refund = "COSMETIC",
	})
end

local function bundle(skuId: string, price: number, name: string, text: string, parts: { string })
	local cosmetics = {}
	for _, part in parts do
		for _, id in byId[part].grants.cosmetics or {} do
			table.insert(cosmetics, id)
		end
	end
	add(skuId, price, {
		category = "BUNDLE",
		name = name,
		text = text,
		icon = "SHOP",
		grants = { cosmetics = cosmetics },
		refund = "COSMETIC",
		contains = parts,
	})
end

bundle(
	"BUNDLE_COSMETIC_STARTER",
	99,
	"Fresh Look Bundle",
	"Tidal Fox skin for Orange Fox Ninja, Deep Boom Finish and Firefly Aura. Yours to keep.",
	{ "SKIN_RECOLOR_ORANGE_FOX_NINJA_TIDAL", "SOUND_DEEP_BOOM", "AURA_FIREFLY" }
)
bundle(
	"BUNDLE_FESTIVAL_LANTERN",
	799,
	"Lantern Festival Set",
	"All five Lantern skins: Flash, Thunder, Fox, Crow and Frost. Yours to keep.",
	{
		"SKIN_EDITION_YELLOW_FLASH_LANTERN",
		"SKIN_EDITION_LIGHTNING_AVENGER_LANTERN",
		"SKIN_EDITION_ORANGE_FOX_NINJA_LANTERN",
		"SKIN_EDITION_CRIMSON_CROW_LANTERN",
		"SKIN_EDITION_LIMITLESS_FROST_LANTERN",
	}
)

-- Everyone already has the four starters, so those are never sold. Units
-- without sprites wait here: nobody should pay for a placeholder.
local NO_ART = { "cherry_blossom_medic" }
local UNLOCK_PRICE: { [string]: number } = { EPIC = 149, LEGENDARY = 399 }
for _, unitId in Units.roster do
	local unit = Units.byId[unitId]
	if UNLOCK_PRICE[unit.rarity] and not table.find(Profile.STARTERS, unitId) and not table.find(NO_ART, unitId) then
		add(`UNLOCK_{string.upper(unitId)}`, UNLOCK_PRICE[unit.rarity], {
			category = "DIRECT_UNLOCK",
			flag = "DIRECT_UNLOCK",
			name = unit.name,
			text = `{unit.name} joins your team at level 1. No luck involved.`,
			icon = "TEAM",
			grants = { units = { unitId } },
			refund = "UNIT",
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
	refund = "NONE",
})

for _, season in Seasons.list do
	add(`{string.upper(season.id)}_PREMIUM`, 299, {
		category = "SEASON",
		flag = "SEASON_PASS",
		name = `{season.name} Premium`,
		text = "Opens the premium track for this season: looks only. Tiers you already reached open right away.",
		icon = "SEASON",
		grants = { season = season.id },
		refund = "SEASON",
	})
end

-- Editions and showpieces can be given to a friend. Roblox needs a separate
-- product for that.
local giftFor: { [string]: string } = {}
for _, skuId in table.clone(order) do
	local def = byId[skuId]
	if def.category == "SKIN" and def.basePrice >= SKIN_PRICE.EDITION then
		local giftSku = `GIFT_{skuId}`
		giftFor[skuId] = giftSku
		add(giftSku, def.basePrice, {
			category = "GIFT",
			flag = "GIFTS",
			name = `Gift: {def.name}`,
			text = `Your friend gets {def.name}. If they get it another way first, they get a voucher for a skin of the same value.`,
			icon = "GIFT",
			grants = def.grants,
			refund = "GIFT",
			giftOf = skuId,
		})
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

return table.freeze({
	byId = table.freeze(byId),
	order = table.freeze(order),
	passes = table.freeze(passes),
	byProductId = table.freeze(byProductId),
	byCosmetic = table.freeze(byCosmetic),
	giftFor = table.freeze(giftFor), -- skuId -> the product that gifts it
})
