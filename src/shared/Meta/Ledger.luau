--!strict
-- The only code that adds or removes anything a player owns. Every change
-- names its source and is logged.

local Boosts = require("./Boosts")
local Counters = require("./Counters")
local Economy = require("../Data/Economy")
local Types = require("./Types")
local Units = require("../Data/Units")
local Upgrades = require("./Upgrades")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Reward = Types.Reward

-- What became of one more unit: new, a higher grade, a spare copy or Gold.
export type Added = { id: string, new: boolean, grade: number?, copy: string?, gold: number? }

-- What a grant really did, for reward popups.
export type Granted = {
	resources: { [string]: number },
	gear: { string }, -- uids
	units: { Added },
	cosmetics: { string }, -- newly owned
	eventTokens: number,
	seasonXp: number,
	toInbox: number, -- gear that didn't fit in the bag
}

local Ledger = {}

function Ledger.has(p: Profile, resource: string, amount: number): boolean
	return (p.wallet[resource] or 0) >= amount
end

local function change(p: Profile, ctx: Ctx, resource: string, delta: number, source: string, boost: number?)
	assert(p.wallet[resource], `unknown resource {resource}`)
	assert(delta == math.floor(delta), "resources are whole numbers")
	p.wallet[resource] += delta
	table.insert(ctx.log, {
		name = if delta >= 0 then "economy_grant" else "economy_spend",
		fields = {
			resource = resource,
			amount = math.abs(delta),
			balance = p.wallet[resource],
			source = source,
			boost = boost or 0, -- how much of `amount` came from a boost
		},
	})
end

-- Takes every cost or none of them.
function Ledger.spend(p: Profile, ctx: Ctx, costs: { [string]: number }, source: string): boolean
	for resource, amount in costs do
		assert(amount >= 0, "a cost can't be negative")
		if not Ledger.has(p, resource, amount) then
			return false
		end
	end
	for _, resource in Economy.RESOURCES do
		local amount = costs[resource]
		if amount and amount > 0 then
			change(p, ctx, resource, -amount, source)
			if resource == "GOLD" then
				Counters.add(p, "GOLD_SPENT", amount)
			end
		end
	end
	return true
end

function Ledger.gearCapacity(ctx: Ctx): number
	return Economy.GEAR_SLOTS_FREE + (if ctx.passes.PASS_GEAR_BAG then Economy.GEAR_SLOTS_PASS else 0)
end

function Ledger.gearCount(p: Profile): number
	local n = 0
	for _ in p.gear do
		n += 1
	end
	return n
end

function Ledger.removeGear(p: Profile, ctx: Ctx, uid: string, source: string)
	local item = p.gear[uid]
	assert(item, "no such gear")
	p.gear[uid] = nil
	table.insert(ctx.log, { name = "gear_removed", fields = { uid = uid, item = item.defId, source = source } })
end

-- Robux may have paid for this unit: it came from a purchase or a paid summon,
-- or from gems that may include some a bundle gave.
local function mayBePaid(p: Profile, source: string, purchaseId: string?): boolean
	return purchaseId ~= nil or source == "paid_summon" or (source == "summon" and p.commerce.robuxGems)
end

-- Adds a unit. A duplicate raises its grade up to 5; after that a Legendary or
-- Mythic becomes a spare copy, and a Rare or Epic becomes Gold.
function Ledger.addUnit(p: Profile, ctx: Ctx, unitId: string, source: string, purchaseId: string?): Added
	local def = Units.byId[unitId]
	assert(def, `unknown unit {unitId}`)
	local owned = p.roster[unitId]
	if not owned then
		p.roster[unitId] = { level = 1, awakening = 0, grade = 0, obtainedAt = ctx.now }
		local count = 0
		for _ in p.roster do
			count += 1
		end
		Counters.add(p, "UNITS_OWNED", count)
		table.insert(ctx.log, { name = "unit_obtained", fields = { unit = unitId, source = source } })
		return { id = unitId, new = true }
	elseif owned.grade < Economy.GRADE_MAX then
		owned.grade += 1
		table.insert(ctx.log, {
			name = "unit_graded",
			fields = { unit = unitId, grade = owned.grade, source = source },
		})
		return { id = unitId, new = false, grade = owned.grade }
	end
	local gold = (Economy.DUPLICATE_GOLD :: { [string]: number })[def.rarity]
	if gold then
		change(p, ctx, "GOLD", gold, source)
		return { id = unitId, new = false, gold = gold }
	end
	local uid = ctx.newId()
	p.copies[uid] =
		{ unitId = unitId, originSource = source, paid = mayBePaid(p, source, purchaseId), createdAt = ctx.now }
	table.insert(ctx.log, { name = "copy_obtained", fields = { uid = uid, unit = unitId, source = source } })
	return { id = unitId, new = false, copy = uid }
end

local function gearInMail(p: Profile): number
	local count = 0
	for _, item in p.commerce.inbox do
		count += if item.reward and item.reward.gear then #item.reward.gear else 0
	end
	return count
end

export type GrantOptions = {
	boost: { [string]: number }?, -- part of the reward that came from a boost
	entitlement: Types.EntitlementSource?, -- for cosmetics; default EARNED
	purchaseId: string?,
}

function Ledger.grant(p: Profile, ctx: Ctx, base: Reward, source: string, options: GrantOptions?): Granted
	local reward, bonus = Boosts.passes(p, ctx, base, source)
	local opts: GrantOptions = options or {}
	local out: Granted = {
		resources = {},
		gear = {},
		units = {},
		cosmetics = {},
		eventTokens = 0,
		seasonXp = 0,
		toInbox = 0,
	}
	local resources = reward.resources or {}
	for _, resource in Economy.RESOURCES do
		local amount = resources[resource]
		if amount and amount > 0 then
			change(
				p,
				ctx,
				resource,
				amount,
				source,
				(bonus[resource] or 0) + (if opts.boost then opts.boost[resource] or 0 else 0)
			)
			out.resources[resource] = amount
		end
	end
	local free = Ledger.gearCapacity(ctx) - Ledger.gearCount(p)
	for _, item in reward.gear or {} do
		if free <= 0 and gearInMail(p) >= Economy.GEAR_MAIL_MAX then
			-- The inbox can't grow forever, so the rest arrives as ore.
			local ore = Upgrades.salvageOre(item.defId)
			change(p, ctx, "GEAR_ORE", ore, source)
			out.resources.GEAR_ORE = (out.resources.GEAR_ORE or 0) + ore
			continue
		elseif free <= 0 then
			-- Never thrown away: it waits in the inbox until there's room.
			local waiting: Types.InboxItem = {
				id = ctx.newId(),
				kind = "SYSTEM",
				title = "Your gear bag was full",
				body = "Make some room, then collect this.",
				reward = { gear = { item } },
				at = ctx.now,
			}
			table.insert(p.commerce.inbox, waiting)
			out.toInbox += 1
			continue
		end
		free -= 1
		local uid = ctx.newId()
		p.gear[uid] = {
			defId = item.defId,
			level = 0,
			secondary = item.secondary or "CRIT_RATE",
			origin = source,
			paidDerived = opts.purchaseId ~= nil,
			bound = true,
			favorite = false,
			createdAt = ctx.now,
		}
		table.insert(out.gear, uid)
	end
	for _, unitId in reward.units or {} do
		table.insert(out.units, Ledger.addUnit(p, ctx, unitId, source, opts.purchaseId))
	end
	for _, cosmeticId in reward.cosmetics or {} do
		if not p.cosmetics[cosmeticId] then
			p.cosmetics[cosmeticId] =
				{ source = opts.entitlement or "EARNED", purchaseId = opts.purchaseId, at = ctx.now }
			table.insert(out.cosmetics, cosmeticId)
		end
	end
	if reward.eventTokens and p.event.id ~= "" then
		p.event.tokens += reward.eventTokens
		out.eventTokens = reward.eventTokens
	end
	if reward.seasonXp and p.season.id ~= "" then
		p.season.xp += reward.seasonXp
		out.seasonXp = reward.seasonXp
	end
	return out
end

return table.freeze(Ledger)
