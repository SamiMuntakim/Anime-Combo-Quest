--!strict
-- What one product hands over, and how a refund takes it back. Domains/Store
-- decides whether that may happen and keeps the receipts.

local Ledger = require("./Ledger")
local Products = require("../Data/Products")
local Seasons = require("../Data/Seasons")
local Table = require("./Table")
local Types = require("./Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type ProductDef = Products.ProductDef

-- What really arrived, for the popup.
export type Delivery = {
	granted: Ledger.Granted?,
	vouchers: { string }, -- tiers, in place of what was already owned
	perks: { string },
	helperWins: number?,
	revives: number?,
	season: string?,
	celebration: number?,
}

local Purchases = {}

local seasons: { [string]: Seasons.SeasonDef } = {}
for _, def in Seasons.list do
	seasons[def.id] = def
end

---------------------------------------------------------------------------
-- Vouchers. Each is good for one skin of its tier.
---------------------------------------------------------------------------

-- The voucher that pays for a product with this price.
function Purchases.tierFor(price: number): string
	local prices = Products.SKIN_PRICE
	return if price <= prices.RECOLOR then "RECOLOR" elseif price <= prices.EDITION then "EDITION" else "SHOWPIECE"
end

-- Vouchers worth at least this price.
function Purchases.vouchersFor(price: number): { string }
	local out = {}
	local left = math.ceil((price + 1) / 100) -- skins cost 1, 5 and 6 of these
	for _, tier in { { "SHOWPIECE", 6 }, { "EDITION", 5 }, { "RECOLOR", 1 } } :: { { any } } do
		while left >= tier[2] do
			table.insert(out, tier[1])
			left -= tier[2]
		end
	end
	return out
end

local function addVouchers(p: Profile, ctx: Ctx, price: number, source: string, out: { string })
	for _, tier in Purchases.vouchersFor(price) do
		p.commerce.vouchers[tier] = (p.commerce.vouchers[tier] or 0) + 1
		table.insert(ctx.log, { name = "voucher_granted", fields = { tier = tier, source = source } })
		table.insert(out, tier)
	end
end

-- For a purchase that can't be handed over any other way.
function Purchases.inVouchers(p: Profile, ctx: Ctx, product: ProductDef, receipt: Types.Receipt): Delivery
	local out: Delivery = { vouchers = {}, perks = {} }
	addVouchers(p, ctx, product.basePrice, `robux:{product.skuId}`, out.vouchers)
	receipt.voucher = true
	return out
end

---------------------------------------------------------------------------
-- Handing over
---------------------------------------------------------------------------

-- What this player gets for it right now, and whether that is the double first
-- pack. Gifts are never doubled.
function Purchases.contents(
	p: Profile,
	product: ProductDef,
	restricted: boolean,
	gift: boolean?
): (Products.Grants, boolean)
	local grants = Products.version(product, restricted).grants
	if product.category ~= "CURRENCY" or gift or (p.commerce.bought[product.skuId] or 0) > 0 then
		return grants, false
	end
	local doubled = table.clone(grants)
	local resources = {}
	for id, amount in grants.resources :: { [string]: number } do
		resources[id] = amount * 2
	end
	doubled.resources = resources
	return doubled, true
end

local function owns(ctx: Ctx, skuId: string): boolean
	return ctx.passes[skuId] == true and not ctx.trials[skuId]
end

-- Gives everything in a product. A look or a pass the player already has becomes
-- vouchers, and a unit they have an extra copy. `receipt` is already in the
-- profile; it notes what a refund needs to know. A voucher has none.
function Purchases.deliver(
	p: Profile,
	ctx: Ctx,
	product: ProductDef,
	entitlement: Types.EntitlementSource,
	receipt: Types.Receipt?,
	fromName: string?
): Delivery
	local source = `robux:{product.skuId}`
	local out: Delivery = { vouchers = {}, perks = {} }
	local gift = entitlement == "GIFT"
	local grants = Purchases.contents(p, product, ctx.restricted, gift)
	local purchaseId = if receipt then receipt.purchaseId else nil

	local cosmetics: { string } = {}
	for _, partId in product.contains or { product.skuId } do
		local part = Products.byId[partId]
		if part.kind == "PASS" then
			if owns(ctx, partId) then
				addVouchers(p, ctx, part.worth, source, out.vouchers)
			else
				p.commerce.perks[partId] = { purchaseId = purchaseId or "", at = ctx.now, fromName = fromName }
				table.insert(out.perks, partId)
			end
			continue
		end
		local missing = 0
		for _, cosmeticId in part.grants.cosmetics or {} do
			p.commerce.wishlist[cosmeticId] = nil
			if not p.cosmetics[cosmeticId] then
				missing += 1
				table.insert(cosmetics, cosmeticId)
			end
		end
		if part.grants.cosmetics and missing == 0 then
			addVouchers(p, ctx, part.worth, source, out.vouchers)
		end
	end
	if grants.helperWins then
		table.insert(p.commerce.xpHelper, { purchaseId = purchaseId or ctx.newId(), winsLeft = grants.helperWins })
		out.helperWins = grants.helperWins
	end
	if grants.revives then
		p.commerce.revives += grants.revives
		out.revives = grants.revives
	end
	if grants.season then
		if p.season.id == grants.season and not p.season.premium then
			p.season.premium = true
			out.season = grants.season
		else -- the season ended first, or its premium track was already open
			addVouchers(p, ctx, product.worth, source, out.vouchers)
			if receipt then
				receipt.voucher = true
			end
		end
	end
	out.celebration = grants.celebration
	if Products.hasGems(grants) then
		p.commerce.robuxGems = true
	end

	local granted = Ledger.grant(
		p,
		ctx,
		{ resources = grants.resources, cosmetics = cosmetics, units = grants.units },
		source,
		{ entitlement = entitlement, purchaseId = purchaseId }
	)
	out.granted = granted
	if receipt then
		local gave: { [string]: number } = table.clone(grants.resources or {})
		for _, unit in granted.units do
			if unit.gold then
				gave.GOLD = (gave.GOLD or 0) + unit.gold
			end
		end
		receipt.gave = if next(gave) then gave else nil
		if product.once or (product.category == "CURRENCY" and not gift) then
			p.commerce.bought[product.skuId] = (p.commerce.bought[product.skuId] or 0) + 1
			receipt.counted = true
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Taking back
---------------------------------------------------------------------------

local function removeUnit(p: Profile, unitId: string)
	p.roster[unitId] = nil
	for _, preset in p.teams.presets do
		for i, slot in preset.slots do
			if slot == unitId then
				preset.slots[i] = ""
			end
		end
	end
	local defender = table.find(p.arena.defence, unitId)
	if defender then
		table.remove(p.arena.defence, defender)
	end
	if p.teams.showcase == unitId then
		p.teams.showcase = Table.sortedKeys(p.roster)[1] or ""
	end
end

-- One fewer of this unit, whichever came first: a copy in the bag, a used one, or
-- the unit itself. False when it can't go without taking something earned with it.
local function takeUnit(p: Profile, ctx: Ctx, unitId: string): boolean
	local unit = p.roster[unitId]
	if not unit then
		return false
	end
	local copy: string? = nil
	for _, uid in Table.sortedKeys(p.copies) do
		local each = p.copies[uid]
		if each.unitId == unitId and (copy == nil or (each.paid and not p.copies[copy].paid)) then
			copy = uid
		end
	end
	if copy then
		p.copies[copy] = nil
		table.insert(ctx.log, { name = "copy_removed", fields = { uid = copy, unit = unitId, source = "refund" } })
	elseif unit.grade > 0 then
		unit.grade -= 1
	elseif unit.level == 1 and unit.awakening == 0 then
		removeUnit(p, unitId)
	else
		return false
	end
	return true
end

export type TakenBack = {
	lost: { string }, -- cosmetics that are gone
	passes: { string }, -- perks that are gone; Roblox may still say the pass is owned
	review: { string }, -- what couldn't be taken back, for a person to look at
}

-- Takes back what one purchase gave, and nothing the player earned.
function Purchases.takeBack(p: Profile, ctx: Ctx, receipt: Types.Receipt): TakenBack
	local product = Products.byId[receipt.skuId]
	local lost: { string }, review: { string } = {}, {}
	local out: TakenBack = { lost = lost, passes = {}, review = review }
	local grants = product.grants
	local function takeVouchers(price: number)
		for _, tier in Purchases.vouchersFor(price) do
			local count = p.commerce.vouchers[tier] or 0
			if count > 0 then
				p.commerce.vouchers[tier] = if count > 1 then count - 1 else nil
			else
				table.insert(review, `{tier} voucher already used`)
			end
		end
	end

	for i, item in p.commerce.inbox do
		if item.purchaseId == receipt.purchaseId and item.skuId then
			table.remove(p.commerce.inbox, i) -- a gift nobody opened yet
			return out
		end
	end
	local season = if grants.season then seasons[grants.season] else nil
	-- Bought after its season: it became vouchers. An archived receipt only has
	-- the date to go by.
	local late = season ~= nil and (receipt.at < season.startsAt or receipt.at >= season.endsAt)
	if receipt.voucher or late then
		takeVouchers(product.basePrice)
		return out
	end

	for _, partId in product.contains or { product.skuId } do
		local part = Products.byId[partId]
		if part.kind == "PASS" then
			local perk = p.commerce.perks[partId]
			if perk and perk.purchaseId == receipt.purchaseId then
				p.commerce.perks[partId] = nil
				table.insert(out.passes, partId)
			else
				takeVouchers(part.worth)
			end
			continue
		end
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
			takeVouchers(part.worth)
		end
	end

	local gave: { [string]: number } = receipt.gave or grants.resources or {}
	for _, resource in Table.sortedKeys(gave) do
		local missing = Ledger.reclaim(p, ctx, resource, gave[resource], "refund")
		if missing > 0 then
			table.insert(review, `{missing} {resource} already used`)
		end
	end
	for _, unitId in grants.units or {} do
		-- A duplicate that turned into Gold went back with `gave`.
		if not gave.GOLD and not takeUnit(p, ctx, unitId) then
			local unit = p.roster[unitId]
			table.insert(review, if unit then `{unitId} kept at level {unit.level}` else `{unitId} is gone`)
		end
	end
	if grants.helperWins then
		local left = 0
		for i, helper in p.commerce.xpHelper do
			if helper.purchaseId == receipt.purchaseId then
				left = helper.winsLeft
				table.remove(p.commerce.xpHelper, i)
				break
			end
		end
		if left < grants.helperWins then
			table.insert(review, `{grants.helperWins - left} helper wins already used`)
		end
	end
	if grants.revives then
		local left = p.commerce.revives - grants.revives
		p.commerce.revives = math.max(0, left)
		if left < 0 then
			table.insert(review, `{-left} revives already used`)
		end
	end
	if season then
		if p.season.id == season.id then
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
	if receipt.counted then
		local left = (p.commerce.bought[product.skuId] or 1) - 1
		p.commerce.bought[product.skuId] = if left > 0 then left else nil
	end
	return out
end

return table.freeze(Purchases)
