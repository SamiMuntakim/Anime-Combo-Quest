--!strict
-- What makes a reward bigger: Training XP helpers and celebrations on PvE wins,
-- the VIP pass and 2x Drops. Boosts add to the base amount and never multiply
-- each other, so stacking them stays predictable.

local Economy = require("../Data/Economy")
local Gear = require("../Data/Gear")
local Types = require("./Types")

type Profile = Types.Profile
type Ctx = Types.Ctx

local Boosts = {}

-- Uses up one XP-helper win if there is one. Returns the XP to pay and how much
-- of it came from boosts. Call only for a win that pays XP.
function Boosts.xp(p: Profile, ctx: Types.Ctx, base: number): (number, number)
	local bonus = math.floor(base * math.max(0, ctx.serverXpMult - 1))
	local helpers = p.commerce.xpHelper
	local first = helpers[1]
	if first then
		bonus += base
		first.winsLeft -= 1
		if first.winsLeft <= 0 then
			table.remove(helpers, 1)
		end
	end
	return base + bonus, bonus
end

function Boosts.helperWins(p: Profile): number
	local wins = 0
	for _, helper in p.commerce.xpHelper do
		wins += helper.winsLeft
	end
	return wins
end

-- Rewards for playing: VIP makes the gems in these bigger. Never codes, mail,
-- purchases or anything traded.
local PLAY = {
	story = true,
	waves = true,
	event = true,
	raid = true,
	arena = true,
	star_chest = true,
	quest = true,
	quests = true,
	check_in = true,
	season = true,
}
local BATTLES = { story = true, waves = true, event = true, raid = true }

local function owned(ctx: Ctx, skuId: string): boolean
	return ctx.passes[skuId] == true and not ctx.trials[skuId]
end

-- The pass bonuses on one reward: the reward with them added, and how much of
-- each resource they are. Ledger calls this for every grant.
function Boosts.passes(p: Profile, ctx: Ctx, reward: Types.Reward, source: string): (Types.Reward, { [string]: number })
	local bonus: { [string]: number } = {}
	local resources: { [string]: number } = reward.resources or {}
	if PLAY[source] and owned(ctx, "PASS_VIP") then
		-- Roblox bars some players from gems that Robux paid for: they get Gold.
		local id = if ctx.restricted then "GOLD" else "FREE_GEMS"
		bonus[id] = math.floor((resources[id] or 0) * Economy.VIP_BONUS)
		if id == "FREE_GEMS" and bonus[id] > 0 then
			p.commerce.robuxGems = true
		end
	end
	local gear = reward.gear
	if BATTLES[source] and owned(ctx, "PASS_DOUBLE_DROPS") then
		bonus.GEAR_ORE = resources.GEAR_ORE or 0
		if gear then
			local more = {}
			for _, item in gear do
				if not Gear.byId[item.defId].item then -- Robux never brings unique items
					table.insert(more, item)
				end
			end
			gear = table.move(more, 1, #more, #gear + 1, table.clone(gear))
		end
	end
	local out = table.clone(reward)
	local total = table.clone(resources)
	for id, amount in bonus do
		if amount > 0 then
			total[id] = (total[id] or 0) + amount
		end
	end
	out.resources, out.gear = total, gear
	return out, bonus
end

return table.freeze(Boosts)
