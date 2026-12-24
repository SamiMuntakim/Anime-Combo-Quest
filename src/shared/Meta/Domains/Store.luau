--!strict
-- Shop: receipts, refunds, vouchers, gifts, wishlist, inbox and the daily VIP
-- mail. Also what the shop screen shows (shelf) and whether something may be
-- bought (canBuy) or given (canGift); the server and the UI ask the same
-- functions. What a product hands over is in Meta/Purchases.

local Calendar = require("../Calendar")
local Cosmetics = require("../../Data/Cosmetics")
local Economy = require("../../Data/Economy")
local Ftue = require("./Ftue")
local Ledger = require("../Ledger")
local LiveOps = require("../LiveOps")
local Loadout = require("./Loadout")
local Products = require("../../Data/Products")
local Purchases = require("../Purchases")
local Rotation = require("../Rotation")
local Types = require("../Types")
local Units = require("../../Data/Units")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result
type ProductDef = Products.ProductDef

-- What the shop needs to know about one player's session. Matches
-- Protocol.Session.
export type ShopCtx = {
	now: number,
	flags: { [string]: boolean },
	passes: { [string]: boolean }, -- gifted ones included
	trials: { [string]: boolean }?, -- passes active only through a free trial
	restricted: boolean, -- as in Types.Ctx
	policyPending: boolean?,
	isStudio: boolean, -- products without a Roblox id can be test-bought
	disabled: { [string]: boolean }?, -- SKUs taken off sale by live config
	disabledArt: { [string]: boolean }?, -- units whose art was taken down
	celebration: { fromName: string, endsAt: number }?, -- endsAt covers the whole queue
}

export type Card = {
	skuId: string,
	name: string,
	text: string, -- for this player's version
	icon: string,
	category: Products.Category,
	price: number?, -- live; nil until Roblox answers
	owned: boolean,
	err: string?, -- why it can't be bought right now, from canBuy
	grants: Products.Grants, -- what this player really gets, already doubled
	doubled: boolean, -- the first pack of its size
	owed: { [string]: number }?, -- gems that go to a refund first
	needsUnits: { string }, -- unit ids to get first
	waits: { string }, -- unit ids that a look inside is waiting for
	cosmeticId: string?, -- for the preview and the wishlist
	unitId: string?,
	wished: boolean,
	voucher: string?, -- tier of a voucher the player could use on it
	contains: { string }?, -- names, for sets
	saving: number?, -- Robux saved against buying the parts one by one
	freeRoute: string?, -- how to get it without Robux
	giftSkuId: string?,
}
export type Section = { id: string, title: string, cards: { Card }, endsAt: number? }

local RECEIPT_CAP = 200 -- older ones live on in the server's archive
local VIP_GEMS = 50 -- a day
local VIP_DAYS_MAX = 7 -- days that can wait for a VIP who is away
local VIP_STACK = "vip"

local Store = {}

Store.CELEBRATION_QUEUE_MAX = 45 * 60 -- seconds, counting the one running
Store.SPEND_CONFIRM = 799 -- Robux in one session before asking "are you sure?"
Store.SPEND_STOP = 2999 -- Robux in one session before we stop offering

local function fail(err: string): Result
	return { ok = false, err = err }
end

local function note(ctx: Ctx, name: string, fields: { [string]: any })
	table.insert(ctx.log, { name = name, fields = fields })
end

local function findReceipt(p: Profile, purchaseId: string): Types.Receipt?
	for _, receipt in p.commerce.receipts do
		if receipt.purchaseId == purchaseId then
			return receipt
		end
	end
	return nil
end

local function addReceipt(p: Profile, ctx: Ctx, skuId: string, args: any): Types.Receipt
	local product = Products.byId[skuId]
	local receipt: Types.Receipt = {
		purchaseId = args.purchaseId,
		skuId = skuId,
		at = ctx.now,
		robux = args.robux or 0,
		grantVersion = if product then product.grantVersion else 0,
		refunded = false,
		placement = args.placement,
	}
	table.insert(p.commerce.receipts, receipt)
	while #p.commerce.receipts > RECEIPT_CAP do
		table.remove(p.commerce.receipts, 1)
	end
	return receipt
end

-- A product that is something else for players barred from paid random items
-- can only be handled once Roblox has said who that is.
local function mustWait(product: ProductDef, pending: boolean?): boolean
	return pending == true and product.gemFree ~= nil
end

-- One Robux purchase, once. With `fromName` it is a gift arriving from a
-- friend: it waits in the inbox, saved under the SKU they get. A gift product
-- without `fromName` is one we can't match to a friend, so the buyer gets
-- vouchers instead.
local function grantPurchase(p: Profile, ctx: Ctx, args: any): Result
	local product = Products.byId[args.skuId]
	if not product then
		return fail("UNKNOWN_SKU")
	elseif product.kind == "PASS" then
		return fail("IS_A_PASS") -- asked for live, never saved as owned
	end
	local seen = findReceipt(p, args.purchaseId)
	if seen then
		return { ok = true, data = { duplicate = true, refunded = seen.refunded, vouchers = {}, perks = {} } }
	elseif not product.giftOf and mustWait(product, ctx.policyPending) then
		return fail("NOT_READY")
	end

	if product.giftOf and args.fromName then
		local item = Products.byId[product.giftOf]
		table.insert(p.commerce.inbox, {
			id = ctx.newId(),
			kind = "GIFT" :: "GIFT",
			title = `A gift from {args.fromName}`,
			body = `{item.name}. Open it to get it.`,
			skuId = item.skuId,
			fromName = args.fromName,
			purchaseId = args.purchaseId,
			at = ctx.now,
		})
		addReceipt(p, ctx, item.skuId, args)
		note(ctx, "gift_received", { sku = item.skuId, purchaseId = args.purchaseId })
		return { ok = true, data = { vouchers = {}, perks = {} } }
	end
	local receipt = addReceipt(p, ctx, product.giftOf or product.skuId, args)
	local data = if product.giftOf
		then Purchases.inVouchers(p, ctx, product, receipt)
		else Purchases.deliver(p, ctx, product, "PRODUCT", receipt)
	note(ctx, "purchase_granted", {
		sku = product.skuId,
		placement = args.placement,
		value = args.robux,
		purchaseId = args.purchaseId,
	})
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
		addReceipt(p, ctx, args.skuId, args)
		note(ctx, "gift_sent", {
			sku = args.skuId,
			placement = args.placement,
			value = args.robux,
			purchaseId = args.purchaseId,
		})
	end
	return { ok = true, data = { duplicate = seen ~= nil } }
end

local GEM_NAMES: { [string]: string } = { FREE_GEMS = "Gems", PAID_GEMS = "Paid Gems" }

-- Roblox gave the Robux back. Safe to run twice, and safe to run before the
-- purchase itself arrives: the purchase then gives nothing. `skuId` and `at`
-- come from the server's archive, for purchases too old for the profile's list.
-- `at` is unix time as text: Meta.run takes no numbers that big.
local function refundPurchase(p: Profile, ctx: Ctx, args: any): Result
	local receipt = findReceipt(p, args.purchaseId)
	local nothing: Purchases.TakenBack = { lost = {}, passes = {}, review = {} }
	if receipt and receipt.refunded then
		return { ok = true, data = nothing }
	elseif not receipt then
		addReceipt(p, ctx, args.skuId or "", args).refunded = true
		local at = tonumber(args.at or "")
		if not args.skuId or not at then
			return { ok = true, data = nothing }
		end
		local archived = table.clone(p.commerce.receipts[#p.commerce.receipts])
		archived.at = at
		receipt = archived
	end
	local entry = receipt :: Types.Receipt
	entry.refunded = true
	local product = Products.byId[entry.skuId]
	local data = nothing
	if product and not product.giftOf then -- a sent gift is taken back from the friend
		local owed = table.clone(p.commerce.gemDebt)
		data = Purchases.takeBack(p, ctx, entry)
		Loadout.dropUnowned(p, ctx.passes, data.lost)
		local body = `{product.name} was refunded by Roblox, so it was taken back.`
		for id, name in GEM_NAMES do
			local more = (p.commerce.gemDebt[id] or 0) - (owed[id] or 0)
			if more > 0 then
				body ..= ` You had already used {more} of the {name}, so the next {more} you get go toward that.`
			end
		end
		table.insert(p.commerce.inbox, {
			id = ctx.newId(),
			kind = "REFUND_NOTICE" :: "REFUND_NOTICE",
			title = "A purchase was refunded",
			body = body,
			at = ctx.now,
		})
	end
	note(ctx, "purchase_refunded", {
		sku = entry.skuId,
		placement = entry.placement or "unknown",
		value = entry.robux,
		purchaseId = args.purchaseId,
		review = table.concat(data.review, "; "),
	})
	return { ok = true, data = data }
end

local function hasVip(passes: { [string]: boolean }, trials: { [string]: boolean }): boolean
	return passes.PASS_VIP == true and not trials.PASS_VIP
end

-- Run after a complete live pass check: takes off what an ended pass or trial
-- gave, and stops counting VIP days while there is no VIP.
local function syncPasses(p: Profile, ctx: Ctx): Result
	if p.commerce.vipDay >= 0 and not hasVip(ctx.passes, ctx.trials) then
		p.commerce.vipDay = math.max(p.commerce.vipDay, Calendar.day(ctx.now) - 1)
	end
	return { ok = true, data = { dropped = Loadout.dropUnowned(p, ctx.passes) } }
end

local function claimInbox(p: Profile, ctx: Ctx, args: any): Result
	for i, item in p.commerce.inbox do
		if item.id ~= args.id then
			continue
		end
		local product = if item.skuId then Products.byId[item.skuId] else nil
		local vip = item.stack == VIP_STACK
		if (product and mustWait(product, ctx.policyPending)) or (vip and ctx.policyPending) then
			return fail("NOT_READY")
		elseif product and product.grants.perks and ctx.passesPending then
			return fail("NOT_READY") -- a pass they already have becomes vouchers
		end
		local reward = item.reward
		if reward and reward.gear and #reward.gear > Ledger.gearCapacity(ctx) - Ledger.gearCount(p) then
			return fail("GEAR_BAG_FULL")
		elseif reward and reward.pets and #reward.pets > Ledger.petCapacity(ctx) - Ledger.petCount(p) then
			return fail("PET_ROOM_FULL")
		end
		table.remove(p.commerce.inbox, i)
		if product then
			-- The list of receipts is capped, so a very old gift may have none.
			local receipt: Types.Receipt = findReceipt(p, item.purchaseId or "")
				or {
					purchaseId = item.purchaseId or "",
					skuId = product.skuId,
					at = item.at,
					robux = 0,
					grantVersion = product.grantVersion,
					refunded = false,
				}
			return { ok = true, data = Purchases.deliver(p, ctx, product, "GIFT", receipt, item.fromName) }
		end
		local data: Purchases.Delivery = { vouchers = {}, perks = {} }
		if reward then
			if vip and ctx.restricted then
				reward = { resources = Products.withoutGems(reward.resources or {}) } :: Types.Reward
			elseif vip then
				p.commerce.robuxGems = true
			end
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
	local tier = Purchases.tierFor(product.basePrice)
	local count = p.commerce.vouchers[tier] or 0
	if count < 1 then
		return fail("NO_VOUCHER")
	end
	p.commerce.vouchers[tier] = if count > 1 then count - 1 else nil
	note(ctx, "voucher_used", { tier = tier, cosmetic = args.cosmeticId })
	return { ok = true, data = Purchases.deliver(p, ctx, product, "PRODUCT", nil) }
end

-- The daily VIP gems, by mail. They pile up in one letter while a VIP is away,
-- for up to a week. A trial gets none. See ROLLERS in Meta/init.
function Store.refresh(p: Profile, ctx: Ctx)
	if ctx.policyPending or not hasVip(ctx.passes, ctx.trials) then
		return
	end
	local today = Calendar.day(ctx.now)
	local last = p.commerce.vipDay
	local days = if last < 0 then 1 else math.min(today - last, VIP_DAYS_MAX)
	if days <= 0 then
		return
	end
	p.commerce.vipDay = today
	local daily: { [string]: number } = { FREE_GEMS = VIP_GEMS * days }
	if ctx.restricted then
		daily = Products.withoutGems(daily)
	end
	for _, item in p.commerce.inbox do
		if item.stack == VIP_STACK then
			local waiting = (item.reward :: Types.Reward).resources :: { [string]: number }
			for id, amount in daily do
				waiting[id] = (waiting[id] or 0) + amount
			end
			item.at = ctx.now
			return
		end
	end
	table.insert(p.commerce.inbox, {
		id = ctx.newId(),
		kind = "SYSTEM" :: "SYSTEM",
		title = "Your daily VIP gift",
		body = "There is one for every day. They wait here for you.",
		reward = { resources = daily },
		stack = VIP_STACK,
		at = ctx.now,
	})
end

local actions: { [string]: Types.Action } = {
	grantPurchase = {
		internal = true,
		args = {
			purchaseId = "string",
			skuId = "string",
			robux = "number",
			placement = "string?",
			fromName = "string?",
		},
		run = grantPurchase,
	},
	recordGift = {
		internal = true,
		args = { purchaseId = "string", skuId = "string", robux = "number", placement = "string?" },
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

local function contains(list: { string }?, value: string): boolean
	return list ~= nil and table.find(list, value) ~= nil
end

local function usesArtOf(product: ProductDef, disabledArt: { [string]: boolean }): boolean
	for _, unitId in product.grants.units or {} do
		if disabledArt[unitId] then
			return true
		end
	end
	for _, cosmeticId in product.grants.cosmetics or {} do
		local unitId = Cosmetics.byId[cosmeticId].unitId
		if unitId and disabledArt[unitId] then
			return true
		end
	end
	return false
end

-- Whether it is in the shop at all for this player.
local function available(product: ProductDef, ctx: ShopCtx): boolean
	local disabled: { [string]: boolean } = ctx.disabled or {}
	local open = ctx.flags[product.flag]
		-- Players who can't use paid summons can always pick a unit instead.
		or (product.category == "DIRECT_UNLOCK" and ctx.restricted and not ctx.policyPending)
	if
		not open
		or disabled[product.skuId]
		or (product.robloxId == 0 and not ctx.isStudio)
		or (product.isPaidRandomItem and ctx.restricted)
		or usesArtOf(product, ctx.disabledArt or {})
	then
		return false
	end
	local grants = Products.version(product, ctx.restricted).grants
	if grants.resources and grants.resources.PAID_GEMS and not ctx.flags.PAID_SUMMON then
		return false -- there would be nothing to use them on
	elseif grants.season then
		local season = LiveOps.season(ctx.now, ctx.flags)
		return season ~= nil and season.id == grants.season
	end
	return true
end

-- Whether the shop has it at all right now, for this player.
function Store.sells(ctx: ShopCtx, skuId: string): boolean
	local product = Products.byId[skuId]
	return product ~= nil and available(product, ctx)
end

-- How many of the things in it the player already has, and how many it holds.
-- Things that can be bought again (gems, helpers, celebrations) are 0 of 0.
local function ownedParts(p: Profile, ctx: ShopCtx, product: ProductDef): (number, number)
	if product.once then
		return math.min(1, p.commerce.bought[product.skuId] or 0), 1
	end
	local have, total = 0, 0
	local function count(has: boolean)
		total += 1
		have += if has then 1 else 0
	end
	for _, skuId in product.grants.perks or {} do
		-- Someone trying a pass out may still buy it.
		count(ctx.passes[skuId] == true and not (ctx.trials and ctx.trials[skuId]))
	end
	if not product.grants.perks then -- the looks in a pass come with the pass
		for _, cosmeticId in product.grants.cosmetics or {} do
			count(p.cosmetics[cosmeticId] ~= nil)
		end
	end
	for _, unitId in product.grants.units or {} do
		count(p.roster[unitId] ~= nil)
	end
	if product.grants.season then
		count(p.season.id == product.grants.season and p.season.premium)
	end
	return have, total
end

-- Units this player has to get before the looks in it can be worn.
local function missingUnits(p: Profile, product: ProductDef): { string }
	local missing = {}
	for _, cosmeticId in product.grants.cosmetics or {} do
		local unitId = Cosmetics.byId[cosmeticId].unitId
		if unitId and not p.roster[unitId] and not table.find(missing, unitId) then
			table.insert(missing, unitId)
		end
	end
	return missing
end

-- The Starter Bundle is worth it before its skin fits, so it only says so.
-- Nothing else sells a look that can't be worn yet.
local function unitsNeeded(p: Profile, product: ProductDef): { string }
	return if product.once then {} else missingUnits(p, product)
end

-- A season's premium track is no use to someone who can't open the Season screen yet.
local function tooEarly(p: Profile, product: ProductDef): boolean
	return product.grants.season ~= nil and not Ftue.unlocked(p, "SEASON")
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
	elseif mustWait(product, ctx.policyPending) then
		return fail("NOT_READY")
	elseif product.isPaidRandomItem and ctx.restricted then
		return fail("PAID_GEMS_RESTRICTED")
	elseif not available(product, ctx) then
		return fail("NOT_AVAILABLE")
	elseif product.giftOf then
		return fail("GIFT_NEEDS_FRIEND") -- see canGift
	elseif tooEarly(p, product) then
		return fail("SEASON_LOCKED")
	end
	local have, total = ownedParts(p, ctx, product)
	if total > 0 and have == total then
		return fail("ALREADY_OWNED")
	elseif have > 0 then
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

-- Whether two products hold some of the same thing that nobody needs twice.
local function overlap(a: ProductDef, b: ProductDef): boolean
	if a.skuId == b.skuId and (a.once or a.grants.season) then
		return true
	end
	for _, kind in { "cosmetics", "units", "perks" } do
		for _, id in (a.grants :: any)[kind] or {} do
			if contains((b.grants :: any)[kind], id) then
				return true
			end
		end
	end
	return false
end

-- Whether it holds gems, or a pass that gives them.
local function leadsToGems(product: ProductDef): boolean
	for _, partId in product.contains or {} do
		if leadsToGems(Products.byId[partId]) then
			return true
		end
	end
	return product.gemFree ~= nil
end

-- May this player be given `skuId` (the gift product)? `friend` and `ctx` are
-- theirs. `fromRestricted`: the buyer is barred from paid random items, so they
-- can't buy gems for a friend either.
function Store.canGift(friend: Profile, ctx: ShopCtx, skuId: string, fromRestricted: boolean): Result
	local product = Products.byId[skuId]
	if not product or not product.giftOf then
		return fail("UNKNOWN_SKU")
	end
	local item = Products.byId[product.giftOf]
	if mustWait(item, ctx.policyPending) then
		return fail("NOT_READY")
	elseif item.isPaidRandomItem and ctx.restricted then
		return fail("GIFT_REGION")
	elseif not available(product, ctx) or not available(item, ctx) then
		return fail("NOT_AVAILABLE")
	elseif fromRestricted and not ctx.restricted and leadsToGems(item) then
		return fail("PAID_GEMS_RESTRICTED")
	elseif friend.settings.refuseGifts then
		return fail("GIFTS_REFUSED")
	elseif tooEarly(friend, item) then
		return fail("FRIEND_NO_SEASON")
	elseif ownedParts(friend, ctx, item) > 0 then
		return fail("FRIEND_OWNS_IT")
	end
	for _, mail in friend.commerce.inbox do
		if mail.skuId and overlap(item, Products.byId[mail.skuId]) then
			return fail("FRIEND_OWNS_IT") -- waiting in their inbox
		end
	end
	if #unitsNeeded(friend, item) > 0 then
		return fail("FRIEND_NEEDS_UNIT")
	end
	return { ok = true, data = { skuId = skuId } }
end

local SECTIONS: { { id: string, title: string, categories: { string } } } = {
	{ id = "GEMS", title = "Paid Gems", categories = { "CURRENCY" } },
	{ id = "BUNDLES", title = "Bundles", categories = { "STARTER", "BUNDLE" } },
	{ id = "PASSES", title = "Passes", categories = { "VIP", "BOOST", "SLOTS" } },
	{ id = "SKINS", title = "Skins", categories = { "SKIN" } },
	{ id = "UNITS", title = "Units", categories = { "DIRECT_UNLOCK" } },
	{ id = "STYLE", title = "Sounds, auras and trails", categories = { "COSMETIC" } },
	{ id = "HELPERS", title = "Helpers", categories = { "HELPER", "SERVER_TREAT" } },
	{ id = "SEASON", title = "This season", categories = { "SEASON" } },
}

-- A set's price against its parts, both live. Nil if a price is missing.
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
	local parts: { string }? = nil
	if product.contains then
		saved = saving(product, prices)
		if have > 0 or not saved or saved <= 0 then
			return nil -- only offer a set while it is really cheaper
		end
		parts = {}
		for _, partId in product.contains do
			table.insert(parts :: { string }, Products.byId[partId].name)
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
	local tier = Purchases.tierFor(product.basePrice)
	local canVoucher = cosmeticId and Products.byCosmetic[cosmeticId] == product and not owned
	local gift = Products.giftFor[product.skuId]
	local grants, doubled = Purchases.contents(p, product, ctx.restricted)
	local owed: { [string]: number }? = nil
	for id in grants.resources or {} do
		local debt = p.commerce.gemDebt[id]
		if debt then
			owed = owed or {}
			(owed :: { [string]: number })[id] = debt
		end
	end
	return {
		skuId = product.skuId,
		name = product.name,
		text = Products.version(product, ctx.restricted).text,
		icon = product.icon,
		category = product.category,
		price = prices[product.skuId],
		owned = owned,
		err = if result.ok then nil else result.err,
		grants = grants,
		doubled = doubled,
		owed = owed,
		needsUnits = unitsNeeded(p, product),
		waits = if product.once then missingUnits(p, product) else {},
		cosmeticId = cosmeticId,
		unitId = unitId,
		wished = cosmeticId ~= nil and p.commerce.wishlist[cosmeticId] == true,
		voucher = if canVoucher and (p.commerce.vouchers[tier] or 0) > 0 then tier else nil,
		contains = parts,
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
			local shown = available(product, ctx) and not tooEarly(p, product)
			if shown and table.find(section.categories, product.category) then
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
