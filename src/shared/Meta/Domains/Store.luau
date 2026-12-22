--!strict
-- Shop: receipts, helpers, refunds, vouchers, gifts, wishlist, inbox. Also what
-- the shop screen shows (shelf) and whether something may be bought (canBuy);
-- the server and the UI ask the same functions.

local Cosmetics = require("../../Data/Cosmetics")
local Economy = require("../../Data/Economy")
local Ledger = require("../Ledger")
local LiveOps = require("../LiveOps")
local Loadout = require("./Loadout")
local Products = require("../../Data/Products")
local Rotation = require("../Rotation")
local Seasons = require("../../Data/Seasons")
local Table = require("../Table")
local Types = require("../Types")
local Units = require("../../Data/Units")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result
type ProductDef = Products.ProductDef

-- What the shop needs to know about the session. Matches Protocol.Session.
export type ShopCtx = {
	now: number,
	flags: { [string]: boolean },
	passes: { [string]: boolean },
	trials: { [string]: boolean }?, -- passes active only through a free trial
	isStudio: boolean, -- products without a Roblox id can be test-bought
	celebration: { fromName: string, endsAt: number }?, -- endsAt covers the whole queue
}

export type Card = {
	skuId: string,
	name: string,
	text: string,
	icon: string,
	category: Products.Category,
	price: number?, -- live; nil until Roblox answers
	owned: boolean,
	err: string?, -- why it can't be bought right now, from canBuy
	needsUnits: { string }, -- unit ids to get first
	cosmeticId: string?, -- for the preview and the wishlist
	unitId: string?,
	wished: boolean,
	voucher: string?, -- tier of a voucher the player could use on it
	contains: { string }?, -- names, for bundles
	saving: number?, -- Robux saved against buying the parts one by one
	freeRoute: string?, -- how to get it without Robux
	giftSkuId: string?,
}
export type Section = { id: string, title: string, cards: { Card }, endsAt: number? }

local RECEIPT_CAP = 200 -- older ones live on in the server's archive

local Store = {}

Store.CELEBRATION_QUEUE_MAX = 45 * 60 -- seconds, counting the one running
Store.SPEND_CONFIRM = 299 -- Robux in one session before asking "are you sure?"
Store.SPEND_STOP = 999 -- Robux in one session before we stop offering

local seasons: { [string]: Seasons.SeasonDef } = {}
for _, def in Seasons.list do
	seasons[def.id] = def
end

local function fail(err: string): Result
	return { ok = false, err = err }
end

local function note(ctx: Ctx, name: string, fields: { [string]: any })
	table.insert(ctx.log, { name = name, fields = fields })
end

-- Voucher tier worth at least as much as something with this price.
local function tierFor(price: number): string
	return if price <= 49 then "RECOLOR" elseif price <= 199 then "EDITION" else "SHOWPIECE"
end

local function findReceipt(p: Profile, purchaseId: string): (Types.Receipt?, number)
	for i, receipt in p.commerce.receipts do
		if receipt.purchaseId == purchaseId then
			return receipt, i
		end
	end
	return nil, 0
end

local function addReceipt(p: Profile, ctx: Ctx, purchaseId: string, skuId: string, robux: number, refunded: boolean)
	local product = Products.byId[skuId]
	table.insert(p.commerce.receipts, {
		purchaseId = purchaseId,
		skuId = skuId,
		at = ctx.now,
		robux = robux,
		grantVersion = if product then product.grantVersion else 0,
		refunded = refunded,
	})
	while #p.commerce.receipts > RECEIPT_CAP do
		table.remove(p.commerce.receipts, 1)
	end
end

local function addVoucher(p: Profile, ctx: Ctx, tier: string, source: string)
	p.commerce.vouchers[tier] = (p.commerce.vouchers[tier] or 0) + 1
	note(ctx, "voucher_granted", { tier = tier, source = source })
end

type GrantData = { granted: Ledger.Granted?, vouchers: { string }, celebration: number? }

-- Hands over what a product holds. Anything already owned becomes a voucher of
-- the same value.
local function deliver(
	p: Profile,
	ctx: Ctx,
	product: ProductDef,
	entitlement: Types.EntitlementSource,
	purchaseId: string?
): GrantData
	local source = `robux:{product.skuId}`
	local cosmetics: { string }, units: { string } = {}, {}
	local vouchers = {}
	local function voucher(price: number)
		local tier = tierFor(price)
		addVoucher(p, ctx, tier, source)
		table.insert(vouchers, tier)
	end

	for _, partId in product.contains or { product.skuId } do
		local part = Products.byId[partId]
		local missing = 0
		for _, cosmeticId in part.grants.cosmetics or {} do
			p.commerce.wishlist[cosmeticId] = nil
			if not p.cosmetics[cosmeticId] then
				missing += 1
				table.insert(cosmetics, cosmeticId)
			end
		end
		if part.grants.cosmetics and missing == 0 then
			voucher(part.basePrice)
		end
	end
	for _, unitId in product.grants.units or {} do
		if p.roster[unitId] then
			voucher(product.basePrice)
		else
			table.insert(units, unitId)
		end
	end
	if product.grants.helperWins then
		table.insert(
			p.commerce.xpHelper,
			{ purchaseId = purchaseId or ctx.newId(), winsLeft = product.grants.helperWins }
		)
	end
	if product.grants.season then
		if p.season.id == product.grants.season and not p.season.premium then
			p.season.premium = true
		else
			voucher(product.basePrice) -- the season ended first, or it was already open
		end
	end
	local reward: Types.Reward = { cosmetics = cosmetics, units = units }
	return {
		granted = Ledger.grant(p, ctx, reward, source, { entitlement = entitlement, purchaseId = purchaseId }),
		vouchers = vouchers,
		celebration = product.grants.celebration,
	}
end

-- One Robux purchase, once. With `fromName` it is a gift arriving from a
-- friend: it waits in the inbox, saved under the SKU they get. A gift product
-- without `fromName` is one we can't match to a friend, so the buyer gets a
-- voucher instead.
local function grantPurchase(p: Profile, ctx: Ctx, args: any): Result
	local product = Products.byId[args.skuId]
	if not product then
		return fail("UNKNOWN_SKU")
	elseif product.kind == "PASS" then
		return fail("IS_A_PASS") -- asked for live, never saved as owned
	end
	local seen = findReceipt(p, args.purchaseId)
	if seen then
		return { ok = true, data = { duplicate = true, refunded = seen.refunded, vouchers = {} } }
	end

	local data: GrantData = { vouchers = {} }
	local savedSku = product.giftOf or product.skuId
	if product.giftOf and args.fromName then
		local item = Products.byId[product.giftOf]
		table.insert(p.commerce.inbox, {
			id = ctx.newId(),
			kind = "GIFT" :: "GIFT",
			title = `A gift from {args.fromName}`,
			body = `{item.name} is yours to keep.`,
			reward = { cosmetics = table.clone(item.grants.cosmetics :: { string }) },
			fromName = args.fromName,
			purchaseId = args.purchaseId,
			at = ctx.now,
		})
	elseif product.giftOf then
		local tier = tierFor(product.basePrice)
		addVoucher(p, ctx, tier, `robux:{product.skuId}`)
		data.vouchers = { tier }
	else
		data = deliver(p, ctx, product, "PRODUCT", args.purchaseId)
	end
	addReceipt(p, ctx, args.purchaseId, savedSku, args.robux, false)
	if product.grants.season and #data.vouchers > 0 then
		p.commerce.receipts[#p.commerce.receipts].voucher = true
	end
	note(ctx, "purchase_granted", { sku = product.skuId, value = args.robux, purchaseId = args.purchaseId })
	return { ok = true, data = data }
end

-- The buyer's side of a gift: they paid, a friend receives it. A gift SKU in
-- `receipts` always means "sent".
local function recordGift(p: Profile, ctx: Ctx, args: any): Result
	local product = Products.byId[args.skuId]
	if not product or not product.giftOf then
		return fail("UNKNOWN_SKU")
	end
	local seen = findReceipt(p, args.purchaseId)
	if not seen then
		addReceipt(p, ctx, args.purchaseId, args.skuId, args.robux, false)
		note(ctx, "gift_sent", { sku = args.skuId, value = args.robux, purchaseId = args.purchaseId })
	end
	return { ok = true, data = { duplicate = seen ~= nil } }
end

local function removeUnit(p: Profile, unitId: string)
	p.roster[unitId] = nil
	for _, preset in p.teams.presets do
		for i, slot in preset.slots do
			if slot == unitId then
				preset.slots[i] = ""
			end
		end
	end
	if p.teams.showcase == unitId then
		p.teams.showcase = Table.sortedKeys(p.roster)[1] or ""
	end
end

-- Takes back what one purchase gave. Returns the cosmetics that are gone and
-- anything that couldn't be taken back, for a person to look at.
local function takeBack(p: Profile, receipt: Types.Receipt): ({ string }, { string })
	local product = Products.byId[receipt.skuId]
	local lost: { string }, review: { string } = {}, {}
	local function takeVoucher(price: number)
		local tier = tierFor(price)
		local count = p.commerce.vouchers[tier] or 0
		if count > 0 then
			p.commerce.vouchers[tier] = if count > 1 then count - 1 else nil
		else
			table.insert(review, `{tier} voucher already used`)
		end
	end

	for i, item in p.commerce.inbox do
		if item.purchaseId == receipt.purchaseId then
			table.remove(p.commerce.inbox, i) -- a gift nobody opened yet
			return lost, review
		end
	end
	for _, partId in product.contains or { product.skuId } do
		local part = Products.byId[partId]
		local found = false
		for _, cosmeticId in part.grants.cosmetics or {} do
			local owned = p.cosmetics[cosmeticId]
			if owned and owned.purchaseId == receipt.purchaseId then
				p.cosmetics[cosmeticId] = nil
				table.insert(lost, cosmeticId)
				found = true
			end
		end
		if part.grants.cosmetics and not found then
			takeVoucher(part.basePrice)
		end
	end
	for _, unitId in product.grants.units or {} do
		local unit = p.roster[unitId]
		if not unit or unit.obtainedAt ~= receipt.at then
			takeVoucher(product.basePrice)
		elseif unit.level == 1 and unit.awakening == 0 then
			removeUnit(p, unitId)
		else
			-- Earned materials went into it, and those aren't ours to take.
			table.insert(review, `{unitId} kept at level {unit.level}`)
		end
	end
	if product.grants.helperWins then
		local left = 0
		for i, helper in p.commerce.xpHelper do
			if helper.purchaseId == receipt.purchaseId then
				left = helper.winsLeft
				table.remove(p.commerce.xpHelper, i)
				break
			end
		end
		if left < product.grants.helperWins then
			table.insert(review, `{product.grants.helperWins - left} helper wins already used`)
		end
	end
	if product.grants.season then
		local season = seasons[product.grants.season]
		if receipt.voucher or receipt.at < season.startsAt or receipt.at >= season.endsAt then
			takeVoucher(product.basePrice)
		else
			if p.season.id == product.grants.season then
				p.season.premium = false
				p.season.paid = {}
			end
			for i = #p.commerce.inbox, 1, -1 do -- paid rewards mailed at the season's end
				if p.commerce.inbox[i].stack == `paid:{season.id}` then
					table.remove(p.commerce.inbox, i)
				end
			end
			for _, tier in season.tiers do
				for _, cosmeticId in tier.paid.cosmetics or {} do
					if p.cosmetics[cosmeticId] then
						p.cosmetics[cosmeticId] = nil
						table.insert(lost, cosmeticId)
					end
				end
			end
		end
	end
	return lost, review
end

-- Roblox gave the Robux back. Safe to run twice, and safe to run before the
-- purchase itself arrives: the purchase then gives nothing. `skuId` and `at`
-- come from the server's archive, for purchases too old for the profile's list.
-- `at` is unix time as text: Meta.run takes no numbers that big.
local function refundPurchase(p: Profile, ctx: Ctx, args: any): Result
	local receipt = findReceipt(p, args.purchaseId)
	if receipt and receipt.refunded then
		return { ok = true, data = { duplicate = true, lost = {}, review = {} } }
	elseif not receipt then
		addReceipt(p, ctx, args.purchaseId, args.skuId or "", 0, true)
		local at = tonumber(args.at or "")
		if not args.skuId or not at then
			return { ok = true, data = { beforeGrant = true, lost = {}, review = {} } }
		end
		local archived = table.clone(p.commerce.receipts[#p.commerce.receipts])
		archived.at = at
		receipt = archived
	end
	local entry = receipt :: Types.Receipt
	entry.refunded = true
	local product = Products.byId[entry.skuId]
	local lost: { string }, review: { string } = {}, {}
	if product and not product.giftOf then -- a sent gift is taken back from the friend
		lost, review = takeBack(p, entry)
		Loadout.dropUnowned(p, ctx.passes, lost)
		table.insert(p.commerce.inbox, {
			id = ctx.newId(),
			kind = "REFUND_NOTICE" :: "REFUND_NOTICE",
			title = "A purchase was refunded",
			body = `{product.name} was refunded by Roblox, so it was taken back.`,
			at = ctx.now,
		})
	end
	note(
		ctx,
		"purchase_refunded",
		{ sku = entry.skuId, purchaseId = args.purchaseId, review = table.concat(review, "; ") }
	)
	return { ok = true, data = { lost = lost, review = review } }
end

-- Run after the live pass check: takes off what an ended pass or trial gave.
local function syncPasses(p: Profile, ctx: Ctx): Result
	return { ok = true, data = { dropped = Loadout.dropUnowned(p, ctx.passes) } }
end

local function claimInbox(p: Profile, ctx: Ctx, args: any): Result
	for i, item in p.commerce.inbox do
		if item.id ~= args.id then
			continue
		end
		local reward = item.reward
		if reward and reward.gear and #reward.gear > Ledger.gearCapacity(ctx) - Ledger.gearCount(p) then
			return fail("GEAR_BAG_FULL")
		end
		table.remove(p.commerce.inbox, i)
		local data: GrantData = { vouchers = {} }
		if item.kind == "GIFT" and reward and reward.cosmetics then
			data = deliver(p, ctx, Products.byCosmetic[reward.cosmetics[1]], "GIFT", item.purchaseId)
		elseif reward then
			data.granted = Ledger.grant(p, ctx, reward, "inbox", { purchaseId = item.purchaseId })
		end
		return { ok = true, data = data }
	end
	return fail("NOT_FOUND")
end

local function wishlist(p: Profile, ctx: Ctx, args: any): Result
	if args.on then
		local product = Products.byCosmetic[args.cosmeticId]
		if not product or not ctx.flags[product.flag] then
			return fail("NOT_FOR_SALE")
		elseif p.cosmetics[args.cosmeticId] then
			return fail("ALREADY_OWNED")
		end
	end
	p.commerce.wishlist[args.cosmeticId] = if args.on then true else nil
	return { ok = true, data = { cosmeticId = args.cosmeticId, on = args.on } }
end

local function useVoucher(p: Profile, ctx: Ctx, args: any): Result
	local product = Products.byCosmetic[args.cosmeticId]
	if not product or not ctx.flags[product.flag] then
		return fail("NOT_FOR_SALE")
	elseif p.cosmetics[args.cosmeticId] then
		return fail("ALREADY_OWNED")
	end
	local unitId = Cosmetics.byId[args.cosmeticId].unitId
	if unitId and not p.roster[unitId] then
		return fail("UNIT_NOT_OWNED")
	end
	local tier = tierFor(product.basePrice)
	local count = p.commerce.vouchers[tier] or 0
	if count < 1 then
		return fail("NO_VOUCHER")
	end
	p.commerce.vouchers[tier] = if count > 1 then count - 1 else nil
	note(ctx, "voucher_used", { tier = tier, cosmetic = args.cosmeticId })
	return { ok = true, data = deliver(p, ctx, product, "PRODUCT", nil) }
end

-- See ROLLERS in Meta/init.
function Store.refresh(_p: Profile, _ctx: Ctx) end

local actions: { [string]: Types.Action } = {
	grantPurchase = {
		internal = true,
		args = { purchaseId = "string", skuId = "string", robux = "number", fromName = "string?" },
		run = grantPurchase,
	},
	recordGift = {
		internal = true,
		args = { purchaseId = "string", skuId = "string", robux = "number" },
		run = recordGift,
	},
	refundPurchase = {
		internal = true,
		args = { purchaseId = "string", skuId = "string?", at = "string?" },
		run = refundPurchase,
	},
	syncPasses = { internal = true, args = {}, run = syncPasses },
	claimInbox = { args = { id = "string" }, run = claimInbox },
	wishlist = { args = { cosmeticId = "string", on = "boolean" }, run = wishlist },
	useVoucher = { args = { cosmeticId = "string" }, run = useVoucher },
}

Store.actions = actions

local function available(product: ProductDef, ctx: ShopCtx): boolean
	if not ctx.flags[product.flag] or (product.robloxId == 0 and not ctx.isStudio) then
		return false
	end
	if product.grants.season then
		local season = LiveOps.season(ctx.now, ctx.flags)
		return season ~= nil and season.id == product.grants.season
	end
	return true
end

-- How many of the things in it the player already has, and how many it holds.
-- Things that can be bought again (helpers, celebrations) count as 0 of 0.
local function ownedParts(p: Profile, ctx: ShopCtx, product: ProductDef): (number, number)
	if product.kind == "PASS" then
		-- Someone trying a pass out may still buy it.
		local trial = ctx.trials ~= nil and ctx.trials[product.skuId] == true
		return if ctx.passes[product.skuId] and not trial then 1 else 0, 1
	end
	local have, total = 0, 0
	for _, cosmeticId in product.grants.cosmetics or {} do
		total += 1
		have += if p.cosmetics[cosmeticId] then 1 else 0
	end
	for _, unitId in product.grants.units or {} do
		total += 1
		have += if p.roster[unitId] then 1 else 0
	end
	if product.grants.season then
		total += 1
		have += if p.season.id == product.grants.season and p.season.premium then 1 else 0
	end
	return have, total
end

local function unitsNeeded(p: Profile, product: ProductDef): { string }
	local needed = {}
	if product.kind ~= "PASS" then -- pass skins are for a unit everyone has
		for _, cosmeticId in product.grants.cosmetics or {} do
			local unitId = Cosmetics.byId[cosmeticId].unitId
			if unitId and not p.roster[unitId] and not table.find(needed, unitId) then
				table.insert(needed, unitId)
			end
		end
	end
	return needed
end

-- Guards against spending a lot in one sitting. `spent` is this session's
-- total, kept by the server. The first purchase is never held up.
function Store.spendCheck(spent: number, price: number, confirmed: boolean): string?
	if spent <= 0 then
		return nil
	elseif spent + price > Store.SPEND_STOP then
		return "SPEND_LIMIT"
	elseif spent + price >= Store.SPEND_CONFIRM and not confirmed then
		return "CONFIRM_SPEND"
	end
	return nil
end

function Store.canBuy(p: Profile, ctx: ShopCtx, skuId: string): Result
	local product = Products.byId[skuId]
	if not product then
		return fail("UNKNOWN_SKU")
	elseif not available(product, ctx) then
		return fail("NOT_AVAILABLE")
	elseif product.giftOf then
		return fail("GIFT_NEEDS_FRIEND") -- see canGift
	end
	local have, total = ownedParts(p, ctx, product)
	if total > 0 and have == total then
		return fail("ALREADY_OWNED")
	elseif product.category == "BUNDLE" and have > 0 then
		return fail("PART_OWNED")
	elseif #unitsNeeded(p, product) > 0 then
		return fail("UNIT_NOT_OWNED")
	end
	if product.grants.celebration and ctx.celebration then
		local queued = math.max(0, ctx.celebration.endsAt - ctx.now)
		if queued + product.grants.celebration > Store.CELEBRATION_QUEUE_MAX then
			return fail("CELEBRATION_FULL")
		end
	end
	return { ok = true, data = { skuId = skuId } }
end

-- May this player be given `skuId` (the gift product)? `friend` is their profile.
function Store.canGift(friend: Profile, ctx: ShopCtx, skuId: string): Result
	local product = Products.byId[skuId]
	if not product or not product.giftOf then
		return fail("UNKNOWN_SKU")
	elseif not available(product, ctx) then
		return fail("NOT_AVAILABLE")
	elseif friend.settings.refuseGifts then
		return fail("GIFTS_REFUSED")
	end
	local main = (product.grants.cosmetics :: { string })[1]
	if friend.cosmetics[main] then
		return fail("FRIEND_OWNS_IT")
	end
	for _, item in friend.commerce.inbox do
		if item.reward and item.reward.cosmetics and table.find(item.reward.cosmetics, main) then
			return fail("FRIEND_OWNS_IT") -- waiting in their inbox
		end
	end
	if #unitsNeeded(friend, product) > 0 then
		return fail("FRIEND_NEEDS_UNIT")
	end
	return { ok = true, data = { skuId = skuId } }
end

local SECTIONS: { { id: string, title: string, categories: { string } } } = {
	{ id = "PICKS", title = "Style picks", categories = { "STARTER", "COSMETIC", "VIP" } },
	{ id = "HELPERS", title = "Training", categories = { "HELPER" } },
	{ id = "SEASON", title = "This season", categories = { "SEASON" } },
	{ id = "BUNDLES", title = "Bundles", categories = { "BUNDLE" } },
	{ id = "SKINS", title = "Skins", categories = { "SKIN" } },
	{ id = "UNITS", title = "Units", categories = { "DIRECT_UNLOCK" } },
	{ id = "EXTRAS", title = "More room", categories = { "SLOTS" } },
	{ id = "PARTY", title = "For everyone", categories = { "SERVER_TREAT" } },
}

-- Bundle price against its parts, both live. Nil if a price is missing.
local function saving(product: ProductDef, prices: { [string]: number }): number?
	local total = 0
	for _, partId in product.contains or {} do
		if not prices[partId] then
			return nil
		end
		total += prices[partId]
	end
	local price = prices[product.skuId]
	return if price then total - price else nil
end

local function card(p: Profile, ctx: ShopCtx, product: ProductDef, prices: { [string]: number }): Card?
	local have, total = ownedParts(p, ctx, product)
	local saved: number? = nil
	local contains: { string }? = nil
	if product.contains then
		saved = saving(product, prices)
		if have > 0 or not saved or saved <= 0 then
			return nil -- only offer a bundle while it is really cheaper
		end
		contains = {}
		for _, partId in product.contains do
			table.insert(contains :: { string }, Products.byId[partId].name)
		end
	end
	local result = Store.canBuy(p, ctx, product.skuId)
	local cosmeticId = if product.contains then nil else (product.grants.cosmetics or {})[1]
	local unitId = if cosmeticId then Cosmetics.byId[cosmeticId].unitId else (product.grants.units or {})[1]
	local owned = total > 0 and have == total
	local freeRoute: string? = nil
	if product.grants.units and not owned then
		local points = (Economy.EXCHANGE_POINTS :: any)[Units.byId[unitId :: string].rarity]
		freeRoute = `or {points} Summon Points`
	end
	local tier = tierFor(product.basePrice)
	local canVoucher = cosmeticId and Products.byCosmetic[cosmeticId] == product and not owned
	local gift = Products.giftFor[product.skuId]
	return {
		skuId = product.skuId,
		name = product.name,
		text = product.text,
		icon = product.icon,
		category = product.category,
		price = prices[product.skuId],
		owned = owned,
		err = if result.ok then nil else result.err,
		needsUnits = unitsNeeded(p, product),
		cosmeticId = cosmeticId,
		unitId = unitId,
		wished = cosmeticId ~= nil and p.commerce.wishlist[cosmeticId] == true,
		voucher = if canVoucher and (p.commerce.vouchers[tier] or 0) > 0 then tier else nil,
		contains = contains,
		saving = saved,
		freeRoute = freeRoute,
		giftSkuId = if gift and available(Products.byId[gift], ctx) then gift else nil,
	}
end

-- What the shop screen draws, top to bottom. `prices` are live Robux prices by
-- SKU. Switched-off features and empty sections are left out.
function Store.shelf(p: Profile, ctx: ShopCtx, prices: { [string]: number }): { Section }
	local out: { Section } = {}
	for _, section in SECTIONS do
		local cards = {}
		for _, skuId in Products.order do
			local product = Products.byId[skuId]
			if table.find(section.categories, product.category) and available(product, ctx) then
				local made = card(p, ctx, product, prices)
				if made then
					table.insert(cards, made)
				end
			end
		end
		if #cards > 0 then
			table.insert(out, { id = section.id, title = section.title, cards = cards })
		end
		if section.id == "SKINS" and ctx.flags.ROTATING_SHOP and #cards > Rotation.SLOTS then
			-- Nothing leaves the shop: every skin stays in its own section too.
			local bySku, skuIds = {}, {}
			for _, made in cards do
				bySku[made.skuId] = made
				table.insert(skuIds, made.skuId)
			end
			local turn = Rotation.current(ctx.now, skuIds)
			local featured = {}
			for _, skuId in turn.items do
				table.insert(featured, bySku[skuId])
			end
			table.insert(out, 1, {
				id = "FEATURED",
				title = "Featured skins",
				cards = featured,
				endsAt = turn.changesAt,
			})
		end
	end
	return out
end

return Store
