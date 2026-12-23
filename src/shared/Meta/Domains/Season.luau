--!strict
-- Season pass tiers and claims. Season XP comes from quest rewards. Premium is
-- switched on by the shop only (Store), and opens the tiers already reached.

local Data = require("../../Data/Seasons")
local Ledger = require("../Ledger")
local LiveOps = require("../LiveOps")
local Tasks = require("../Tasks")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Reward = Types.Reward
type Track = "FREE" | "PAID"

export type SlotView = { reward: Reward, claimed: boolean, ready: boolean }
export type TierView = { tier: number, reached: boolean, free: SlotView, paid: SlotView }

export type View = {
	id: string,
	name: string,
	blurb: string,
	tint: { number },
	focusText: string, -- the quests that pay more this season
	endsAt: number,
	tier: number, -- tiers reached, 0..10
	tierXp: number, -- XP into the next tier; full at the last one
	tierXpNeeded: number,
	premium: boolean,
	tiers: { TierView },
}

type Slot = { tier: number, track: Track, reward: Reward }

local Season = {}

local function tiersReached(xp: number): number
	return math.min(xp // Data.TIER_XP, Data.TIERS)
end

local function claimedOn(p: Profile, track: Track): { [string]: boolean }
	return if track == "FREE" then p.season.free else p.season.paid
end

-- Rewards the player has reached and not taken.
local function waiting(p: Profile, def: Data.SeasonDef): { Slot }
	local out: { Slot } = {}
	for tier = 1, tiersReached(p.season.xp) do
		if not p.season.free[tostring(tier)] then
			local slot: Slot = { tier = tier, track = "FREE", reward = def.tiers[tier].free }
			table.insert(out, slot)
		end
		if p.season.premium and not p.season.paid[tostring(tier)] then
			local slot: Slot = { tier = tier, track = "PAID", reward = def.tiers[tier].paid }
			table.insert(out, slot)
		end
	end
	return out
end

-- Paid-track cosmetics are marked as bought, so a refund can find them.
local function pay(p: Profile, ctx: Ctx, slots: { Slot }): Types.Result
	local claimed = {}
	local rewards: { [Track]: { Reward } } = { FREE = {}, PAID = {} }
	for _, slot in slots do
		claimedOn(p, slot.track)[tostring(slot.tier)] = true
		table.insert(claimed, { tier = slot.tier, track = slot.track })
		table.insert(rewards[slot.track], slot.reward)
	end
	local granted = Ledger.grant(p, ctx, Tasks.merge(rewards.FREE), "season")
	local paid = Ledger.grant(p, ctx, Tasks.merge(rewards.PAID), "season_paid", { entitlement = "PRODUCT" })
	table.move(paid.cosmetics, 1, #paid.cosmetics, #granted.cosmetics + 1, granted.cosmetics)
	return { ok = true, data = { claimed = claimed, granted = granted } }
end

-- nil when no season is on. Pure.
function Season.view(p: Profile, ctx: Ctx): View?
	local def = LiveOps.season(ctx.now, ctx.flags)
	if not def then
		return nil
	end
	-- Until the server moves the profile into this season, it holds the last one's.
	local mine = p.season.id == def.id
	local xp = if mine then p.season.xp else 0
	local premium = mine and p.season.premium
	local reached = tiersReached(xp)
	local tiers = {}
	for tier, rewards in def.tiers do
		local open = tier <= reached
		local free = mine and p.season.free[tostring(tier)] == true
		local paid = mine and p.season.paid[tostring(tier)] == true
		table.insert(tiers, {
			tier = tier,
			reached = open,
			free = { reward = rewards.free, claimed = free, ready = open and not free },
			paid = { reward = rewards.paid, claimed = paid, ready = open and premium and not paid },
		})
	end
	return {
		id = def.id,
		name = def.name,
		blurb = def.blurb,
		tint = def.tint,
		focusText = def.focusText,
		endsAt = def.endsAt,
		tier = reached,
		tierXp = if reached == Data.TIERS then Data.TIER_XP else xp - reached * Data.TIER_XP,
		tierXpNeeded = Data.TIER_XP,
		premium = premium,
		tiers = tiers,
	}
end

-- Sends rewards the player reached but never collected to their inbox. Must run
-- when a profile leaves a season, before p.season is cleared.
function Season.settle(p: Profile, ctx: Ctx)
	for _, def in Data.list do
		if def.id == p.season.id then
			local rewards = { FREE = {}, PAID = {} } :: { [string]: { Types.Reward } }
			for _, slot in waiting(p, def) do
				claimedOn(p, slot.track)[tostring(slot.tier)] = true
				table.insert(rewards[slot.track], slot.reward)
			end
			-- Apart, so a refund of the premium track finds what it paid for.
			local body = "You earned these but had not collected them yet."
			if #rewards.FREE > 0 then
				Tasks.mail(p, ctx, `{def.name} has ended`, body, rewards.FREE)
			end
			if #rewards.PAID > 0 then
				Tasks.mail(p, ctx, `{def.name} premium has ended`, body, rewards.PAID, `paid:{def.id}`)
			end
		end
	end
end

Season.actions = {
	claim = {
		args = { tier = "number", track = "string" },
		run = function(p: Profile, ctx: Ctx, args: any): Types.Result
			local def = LiveOps.season(ctx.now, ctx.flags)
			if not def then
				return { ok = false, err = "NO_SEASON" }
			end
			local rewards = def.tiers[args.tier]
			if not rewards then
				return { ok = false, err = "UNKNOWN_TIER" }
			elseif args.track ~= "FREE" and args.track ~= "PAID" then
				return { ok = false, err = "UNKNOWN_TRACK" }
			elseif args.track == "PAID" and not p.season.premium then
				return { ok = false, err = "PREMIUM_REQUIRED" }
			elseif claimedOn(p, args.track)[tostring(args.tier)] then
				return { ok = false, err = "ALREADY_CLAIMED" }
			elseif args.tier > tiersReached(p.season.xp) then
				return { ok = false, err = "NOT_REACHED" }
			end
			local reward = if args.track == "FREE" then rewards.free else rewards.paid
			return pay(p, ctx, { { tier = args.tier, track = args.track, reward = reward } })
		end,
	},
	claimAll = {
		args = {},
		run = function(p: Profile, ctx: Ctx): Types.Result
			local def = LiveOps.season(ctx.now, ctx.flags)
			if not def then
				return { ok = false, err = "NO_SEASON" }
			end
			local slots = waiting(p, def)
			if #slots == 0 then
				return { ok = false, err = "NOTHING_TO_CLAIM" }
			end
			return pay(p, ctx, slots)
		end,
	},
} :: { [string]: Types.Action }

return Season
