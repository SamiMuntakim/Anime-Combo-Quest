--!strict
-- Promo codes. The list itself is server-only (src/server/DataPrivate/Codes)
-- and reaches this file through ctx.findCode.

local Calendar = require("../Calendar")
local Economy = require("../../Data/Economy")
local Ledger = require("../Ledger")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx

export type CodeDef = {
	id: string, -- the code in capitals; ctx.findCode(id) finds it again
	firstDay: { number }?, -- the first UTC day it works; until then it is unknown
	lastDay: { number }, -- { year, month, day }: the last UTC day it works
	reward: Types.Reward,
}

local function startOf(day: { number }): number
	return Calendar.utc(day[1], day[2], day[3])
end

local GEM_WINDOW = 28 * Calendar.DAY

local Codes = {}

local function gems(def: CodeDef?): number
	return if def and def.reward.resources then def.reward.resources.FREE_GEMS or 0 else 0
end

local function recentGems(p: Profile, ctx: Ctx): number
	local total = 0
	for id, at in p.codes do
		if at > ctx.now - GEM_WINDOW then
			total += gems(ctx.findCode(id))
		end
	end
	return total
end

Codes.actions = {
	redeem = {
		args = { code = "string" },
		run = function(p: Profile, ctx: Ctx, args: any): Types.Result
			local def: CodeDef? = ctx.findCode(args.code)
			if not def or (def.firstDay and ctx.now < startOf(def.firstDay)) then
				return { ok = false, err = "UNKNOWN_CODE" }
			elseif p.codes[def.id] then
				return { ok = false, err = "CODE_USED" }
			end
			if ctx.now >= startOf(def.lastDay) + Calendar.DAY then
				return { ok = false, err = "CODE_EXPIRED" }
			end
			local extra = gems(def)
			if extra > 0 and recentGems(p, ctx) + extra > Economy.CODE_GEMS_PER_28_DAYS then
				return { ok = false, err = "CODE_GEM_LIMIT" } -- the code stays usable later
			end
			p.codes[def.id] = ctx.now
			return { ok = true, data = { code = def.id, granted = Ledger.grant(p, ctx, def.reward, "code") } }
		end,
	},
} :: { [string]: Types.Action }

return Codes
