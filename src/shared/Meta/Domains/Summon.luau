--!strict
-- Banner odds, pity and pulls. `Summon.odds` is both what the Details view shows
-- and the table a pull is rolled on, so the published odds are the real ones.

local Banners = require("../../Data/Banners")
local Counters = require("../Counters")
local Economy = require("../../Data/Economy")
local Ledger = require("../Ledger")
local Types = require("../Types")
local Units = require("../../Data/Units")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Rarity = Types.Rarity
type Result = Types.Result
type Banner = Banners.Banner

-- Pulls since the last unit of at least that rarity.
export type Pity = { epic: number, legendary: number, mythic: number }
export type UnitOdds = { unitId: string, rarity: Rarity, chance: number }
export type Odds = {
	rarity: { [Rarity]: number }, -- percent; sums to 100
	units: { UnitOdds }, -- percent; sums to 100
	guaranteed: Rarity?, -- the next pull is at least this
}

local TIERS: { Rarity } = { "RARE", "EPIC", "LEGENDARY", "MYTHIC" }
local GUARANTEES: { { tier: number, key: string } } = {
	{ tier = 4, key = "mythic" },
	{ tier = 3, key = "legendary" },
	{ tier = 2, key = "epic" },
}

local Summon = {}

local function byTier(banner: Banner): { { string } }
	local out: { { string } } = { {}, {}, {}, {} }
	for _, id in banner.units do
		table.insert(out[table.find(TIERS, Units.byId[id].rarity) :: number], id)
	end
	return out
end

-- The lowest tier with units that keeps a promise of "at least `tier`", or the
-- best tier there is when nothing that high exists yet.
local function reachable(tiers: { { string } }, tier: number): number
	for t = tier, #TIERS do
		if #tiers[t] > 0 then
			return t
		end
	end
	for t = tier, 1, -1 do
		if #tiers[t] > 0 then
			return t
		end
	end
	error("a banner needs units")
end

-- Chances for the next pull. Leave `pity` out for the base odds.
function Summon.odds(banner: Banner, pity: Pity?): Odds
	local tiers = byTier(banner)

	-- 1. The highest guarantee that is due sets the lowest tier allowed.
	local floor, guaranteed = 1, false
	for _, g in GUARANTEES do
		local misses = if pity then (pity :: any)[g.key] else 0
		if misses + 1 >= (Economy.PITY :: any)[TIERS[g.tier]] then
			floor, guaranteed = reachable(tiers, g.tier), true
			break
		end
	end

	-- 2. Chances below the floor move up into it. A tier without units gives its
	-- chance to the nearest lower tier that has some, else the nearest higher.
	local chances = { 0, 0, 0, 0 }
	for t, rarity in TIERS do
		local to = math.max(t, floor)
		while to > floor and #tiers[to] == 0 do
			to -= 1
		end
		chances[reachable(tiers, to)] += (Economy.RARITY_WEIGHT :: any)[rarity]
	end

	-- 3. Shared equally within a tier, except that a featured unit takes its half.
	local out: Odds = { rarity = {}, units = {}, guaranteed = if guaranteed then TIERS[floor] else nil }
	for t, rarity in TIERS do
		out.rarity[rarity] = chances[t]
		local featured = if table.find(tiers[t], banner.featured :: any) then banner.featured else nil
		for _, id in tiers[t] do
			local chance = chances[t] / #tiers[t]
			if featured and #tiers[t] > 1 then
				chance = if id == featured
					then chances[t] * Banners.FEATURED_SHARE
					else chances[t] * (1 - Banners.FEATURED_SHARE) / (#tiers[t] - 1)
			end
			table.insert(out.units, { unitId = id, rarity = rarity, chance = chance })
		end
	end
	return out
end

function Summon.pity(p: Profile, banner: Banner): Pity
	local saved = p.pity[banner.family]
	return if saved then table.clone(saved) else { epic = 0, legendary = 0, mythic = 0 }
end

-- What the pity counters promise, best first: "LEGENDARY or better within 12
-- pulls". Leaves out promises that every pull keeps anyway.
function Summon.guarantees(banner: Banner, pity: Pity): { { rarity: Rarity, within: number } }
	local tiers = byTier(banner)
	local lowest = reachable(tiers, 1)
	local out = {}
	for _, g in GUARANTEES do
		if #tiers[g.tier] > 0 and g.tier > lowest then
			local rarity = TIERS[g.tier]
			table.insert(out, { rarity = rarity, within = (Economy.PITY :: any)[rarity] - (pity :: any)[g.key] })
		end
	end
	return out
end

local function pick(odds: Odds, roll: number): UnitOdds
	local left = roll * 100
	local last = odds.units[1]
	for _, entry in odds.units do
		if entry.chance > 0 then
			last = entry
			left -= entry.chance
			if left < 0 then
				break
			end
		end
	end
	return last
end

local function find(ctx: Ctx, bannerId: string): (Banner?, string)
	if bannerId == "featured" and not ctx.flags.FEATURED_BANNER then
		return nil, "FEATURE_OFF"
	end
	for _, banner in Banners.open(ctx.now, ctx.flags, ctx.previewUnits) do
		if banner.id == bannerId then
			return banner, ""
		end
	end
	return nil, "UNKNOWN_BANNER"
end

local function pull(p: Profile, ctx: Ctx, args: any): Result
	local banner, err = find(ctx, args.bannerId)
	if not banner then
		return { ok = false, err = err }
	elseif args.count ~= 1 and args.count ~= 10 then
		return { ok = false, err = "BAD_ARGS" }
	elseif not Ledger.spend(p, ctx, { FREE_GEMS = Economy.PULL_COST * args.count }, "summon") then
		return { ok = false, err = "NOT_ENOUGH_FREE_GEMS" }
	end

	local tiers = byTier(banner)
	local pity = Summon.pity(p, banner)
	local pulls = {}
	for _ = 1, args.count do
		local odds = Summon.odds(banner, pity)
		local got = pick(odds, ctx.roll())
		local tier = table.find(TIERS, got.rarity) :: number
		-- A promise is also kept by the best tier there is, while its own is empty.
		for _, g in GUARANTEES do
			local kept = tier >= reachable(tiers, g.tier);
			(pity :: any)[g.key] = if kept then 0 else (pity :: any)[g.key] + 1
		end
		local added = Ledger.addUnit(p, ctx, got.unitId, "summon")
		table.insert(pulls, {
			unitId = got.unitId,
			rarity = got.rarity,
			new = added.new,
			grade = added.grade,
			copy = added.copy,
			gold = added.gold,
		})
		table.insert(ctx.log, {
			name = "summon_pull",
			fields = {
				banner = banner.id,
				unit = got.unitId,
				rarity = got.rarity,
				new = added.new,
				guaranteed = odds.guaranteed or "",
			},
		})
	end
	p.pity[banner.family] = pity
	Ledger.grant(p, ctx, { resources = { SUMMON_POINTS = Economy.POINTS_PER_PULL * args.count } }, "summon")
	Counters.add(p, "SUMMONS_PERFORMED", args.count)
	return { ok = true, data = { pulls = pulls, pity = table.clone(pity) } }
end

local actions: { [string]: Types.Action } = {
	pull = { args = { bannerId = "string", count = "number" }, run = pull },
}

Summon.actions = actions

return Summon
