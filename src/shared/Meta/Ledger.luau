--!strict
-- The only code that adds or removes anything a player owns. Every change
-- names its source and is logged.

local Auction = require("./State/Auction")
local Boosts = require("./Boosts")
local Counters = require("./Counters")
local Economy = require("../Data/Economy")
local GearData = require("../Data/Gear")
local Pets = require("../Data/Pets")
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
	pets: { { id: string, new: boolean } }, -- `new`: the first of its kind
	cosmetics: { string }, -- newly owned
	eventTokens: number,
	seasonXp: number,
	toInbox: number, -- gear that didn't fit in the bag
	petsToInbox: number,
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

-- Sets Gold aside for a purchase that may still fall through. Not "spent" for
-- quests: it only moves to another player.
function Ledger.hold(p: Profile, ctx: Ctx, gold: number, source: string): boolean
	if not Ledger.has(p, "GOLD", gold) then
		return false
	end
	change(p, ctx, "GOLD", -gold, source)
	return true
end

-- For a refund: takes `amount` back as far as the player still has it. Gems they
-- already spent come off the next ones they get (see `grant`); anything else that
-- is missing is returned.
function Ledger.reclaim(p: Profile, ctx: Ctx, resource: string, amount: number, source: string): number
	local taken = math.min(p.wallet[resource], amount)
	if taken > 0 then
		change(p, ctx, resource, -taken, source)
	end
	local missing = amount - taken
	if missing > 0 and (resource == "FREE_GEMS" or resource == "PAID_GEMS") then
		p.commerce.gemDebt[resource] = (p.commerce.gemDebt[resource] or 0) + missing
		return 0
	end
	return missing
end

-- What is left of a gain once gems owed from a refund are paid back.
local function settleDebt(p: Profile, ctx: Ctx, resource: string, gained: number): number
	local owed = math.min(p.commerce.gemDebt[resource] or 0, gained)
	if owed > 0 then
		local left = p.commerce.gemDebt[resource] - owed
		p.commerce.gemDebt[resource] = if left > 0 then left else nil
		change(p, ctx, resource, -owed, "refund_debt")
	end
	return gained - owed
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
-- Mythic becomes a spare copy, and a Rare or Epic becomes Gold. `from` is the
-- spare copy it came as, if another player sold it: one that stays a copy keeps
-- its id and its history.
function Ledger.addUnit(
	p: Profile,
	ctx: Ctx,
	unitId: string,
	source: string,
	purchaseId: string?,
	from: Auction.Item?
): Added
	assert(Units.byId[unitId], `unknown unit {unitId}`)
	-- The last door: a unit that isn't out yet can't be handed out by mistake, whatever asks.
	assert(ctx.previewUnits or not Units.byId[unitId].upcoming, `{unitId} isn't out yet`)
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
	end
	local got = Upgrades.duplicate(p, unitId)
	if got.grade then
		owned.grade = got.grade
		table.insert(ctx.log, {
			name = "unit_graded",
			fields = { unit = unitId, grade = owned.grade, source = source },
		})
		return { id = unitId, new = false, grade = owned.grade }
	end
	if got.gold then
		change(p, ctx, "GOLD", got.gold, source)
		return { id = unitId, new = false, gold = got.gold }
	end
	local uid = if from then from.uid else ctx.newId()
	p.copies[uid] = if from
		then { unitId = unitId, originSource = from.origin, paid = from.paid, createdAt = from.createdAt }
		else {
			unitId = unitId,
			originSource = source,
			paid = mayBePaid(p, source, purchaseId),
			createdAt = ctx.now,
		}
	table.insert(ctx.log, { name = "copy_obtained", fields = { uid = uid, unit = unitId, source = source } })
	return { id = unitId, new = false, copy = uid }
end

-- A spare copy or a piece of gear as the auction house handles it. nil if the
-- player has no such thing.
function Ledger.item(p: Profile, uid: string): Auction.Item?
	local copy, gear = p.copies[uid], p.gear[uid]
	if gear then
		return {
			kind = "GEAR",
			uid = uid,
			id = gear.defId,
			origin = gear.origin,
			paid = gear.paidDerived,
			createdAt = gear.createdAt,
			level = gear.level,
			secondary = gear.secondary,
		}
	elseif copy then
		return {
			kind = "COPY",
			uid = uid,
			id = copy.unitId,
			origin = copy.originSource,
			paid = copy.paid,
			createdAt = copy.createdAt,
		}
	end
	return nil
end

-- Takes one out of the profile.
function Ledger.takeItem(p: Profile, ctx: Ctx, uid: string, source: string): Auction.Item
	local item = Ledger.item(p, uid)
	assert(item, "no such item")
	if item.kind == "GEAR" then
		Ledger.removeGear(p, ctx, uid, source)
	else
		p.copies[uid] = nil
		table.insert(ctx.log, { name = "copy_removed", fields = { uid = uid, unit = item.id, source = source } })
	end
	return item
end

-- The other way. It may go past the room in the bag: what a player paid for or
-- couldn't sell must always arrive. A copy going `back` to its seller stays one;
-- a bought one counts as one more of its unit.
function Ledger.putItem(p: Profile, ctx: Ctx, item: Auction.Item, source: string, back: boolean): Added?
	if item.kind == "GEAR" then
		p.gear[item.uid] = {
			defId = item.id,
			level = item.level :: number,
			secondary = item.secondary :: Types.StatId,
			origin = item.origin,
			paidDerived = item.paid,
			bound = false,
			favorite = false,
			createdAt = item.createdAt,
		}
		table.insert(ctx.log, {
			name = "gear_obtained",
			fields = { uid = item.uid, item = item.id, source = source },
		})
		return nil
	elseif back then
		p.copies[item.uid] =
			{ unitId = item.id, originSource = item.origin, paid = item.paid, createdAt = item.createdAt }
		table.insert(ctx.log, {
			name = "copy_obtained",
			fields = { uid = item.uid, unit = item.id, source = source },
		})
		return nil
	end
	return Ledger.addUnit(p, ctx, item.id, source, nil, item)
end

local function gearInMail(p: Profile): number
	local count = 0
	for _, item in p.commerce.inbox do
		count += if item.reward and item.reward.gear then #item.reward.gear else 0
	end
	return count
end

function Ledger.petCapacity(ctx: Ctx): number
	return Economy.PET_SLOTS_FREE + (if ctx.passes.PASS_PET_BAG then Economy.PET_SLOTS_PASS else 0)
end

function Ledger.petCount(p: Profile): number
	local n = 0
	for _ in p.pets.owned do
		n += 1
	end
	return n
end

function Ledger.removePet(p: Profile, ctx: Ctx, uid: string, source: string)
	local pet = p.pets.owned[uid]
	assert(pet, "no such pet")
	p.pets.owned[uid] = nil
	table.insert(ctx.log, { name = "pet_removed", fields = { uid = uid, pet = pet.petId, source = source } })
end

-- Adds a pet at level 1. The very first one starts helping right away. Without
-- room it waits in the inbox, and if that is full too it becomes Gold.
local function addPet(p: Profile, ctx: Ctx, petId: string, source: string, purchaseId: string?, out: Granted)
	local def = Pets.byId[petId]
	assert(def, `unknown pet {petId}`)
	if Ledger.petCount(p) >= Ledger.petCapacity(ctx) then
		local waiting = 0
		for _, item in p.commerce.inbox do
			waiting += if item.reward and item.reward.pets then #item.reward.pets else 0
		end
		if waiting >= Economy.PET_MAIL_MAX then
			local gold = (Economy.PET_RELEASE_GOLD :: { [string]: number })[def.rarity]
			change(p, ctx, "GOLD", gold, source)
			out.resources.GOLD = (out.resources.GOLD or 0) + gold
			return
		end
		local mail: Types.InboxItem = {
			id = ctx.newId(),
			kind = "SYSTEM",
			title = "Your pet home was full",
			body = "Make some room, then collect this.",
			reward = { pets = { petId } },
			purchaseId = purchaseId,
			at = ctx.now,
		}
		table.insert(p.commerce.inbox, mail)
		out.petsToInbox += 1
		return
	end
	local uid = ctx.newId()
	p.pets.owned[uid] = {
		petId = petId,
		level = 1,
		hearts = 0,
		favorite = false,
		origin = source,
		paidDerived = purchaseId ~= nil,
		createdAt = ctx.now,
	}
	if p.pets.active == "" then
		p.pets.active = uid
	end
	local new = not p.pets.found[petId]
	if new then
		p.pets.found[petId] = true
		local kinds = 0
		for _ in p.pets.found do
			kinds += 1
		end
		Counters.add(p, "PETS_FOUND", kinds)
	end
	table.insert(ctx.log, { name = "pet_obtained", fields = { uid = uid, pet = petId, source = source } })
	-- Pets earned before they are switched on wait quietly until then.
	if ctx.flags.PETS then
		table.insert(out.pets, { id = petId, new = new })
	end
end

-- Gear from battles you can win again and again may be sold to other players.
-- One-time and bought gear is bound, and so is gear that waited in the inbox.
-- (Story stages only give gear the first time.)
local SELLABLE = { waves = true, event = true, raid = true }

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
		pets = {},
		cosmetics = {},
		eventTokens = 0,
		seasonXp = 0,
		toInbox = 0,
		petsToInbox = 0,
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
			local kept = settleDebt(p, ctx, resource, amount)
			out.resources[resource] = if kept > 0 then kept else nil
		end
	end
	local free = Ledger.gearCapacity(ctx) - Ledger.gearCount(p)
	local earned = #(base.gear or {}) -- the rest is there because of 2x Drops
	for i, item in reward.gear or {} do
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
			secondary = item.secondary or GearData.secondary(item.defId),
			origin = source,
			paidDerived = opts.purchaseId ~= nil or i > earned,
			bound = not SELLABLE[source],
			favorite = false,
			createdAt = ctx.now,
		}
		table.insert(out.gear, uid)
	end
	for _, unitId in reward.units or {} do
		table.insert(out.units, Ledger.addUnit(p, ctx, unitId, source, opts.purchaseId))
	end
	for _, petId in reward.pets or {} do
		addPet(p, ctx, petId, source, opts.purchaseId, out)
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
