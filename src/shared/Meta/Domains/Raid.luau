--!strict
-- Co-op raids, one player's side: which teams can still attack, the battle
-- against the shared boss, and what a finished raid pays. The raid everyone
-- shares is in server/Lib/RaidRoom; RaidService calls everything `internal`.

local Calendar = require("../Calendar")
local Codex = require("./Codex")
local Counters = require("../Counters")
local Drops = require("../../Data/Drops")
local Ftue = require("./Ftue")
local Gear = require("../../Data/Gear")
local GuildPoints = require("../GuildPoints")
local Ledger = require("../Ledger")
local Moves = require("../../Data/Moves")
local Pets = require("./Pets")
local Raids = require("../../Data/Raids")
local Snapshot = require("../../Content/Snapshot")
local Tasks = require("../Tasks")
local Teams = require("./Teams")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result
type Reward = Types.Reward

-- What the Battle screen may want to show next to the fight.
export type Mode = {
	kind: "RAID",
	raidId: string,
	name: string, -- of the boss
	difficulty: string,
	hp: number, -- of the shared pool when the battle began
	max: number,
	skins: { [string]: string }, -- battle unit id -> skin
}

export type Lineup = { index: number, name: string, units: { string }, power: number }

-- What a raid pays, part by part.
-- `item`: the unique item that drops on top; how good it is, is rolled as it is paid.
export type Payout = { own: Reward, kill: Reward?, weekly: Reward?, item: string?, total: Reward }

local PAID_KEPT = 12

local Raid = {}

local function fail(code: string): Result
	return { ok = false, err = code }
end

function Raid.isOpen(p: Profile, ctx: Ctx): boolean
	return ctx.flags.RAIDS == true and Ftue.unlocked(p, "RAIDS")
end

-- See ROLLERS in Meta/init.
function Raid.refresh(p: Profile, ctx: Ctx)
	local raid, day, week = p.raid, Calendar.day(ctx.now), Calendar.week(ctx.now)
	if raid.day ~= day then
		raid.day, raid.done = day, 0
	end
	if raid.week ~= week then
		raid.week, raid.gems = week, {}
	end
end

---------------------------------------------------------------------------
-- Teams
---------------------------------------------------------------------------

-- The units that attack with team `index`: a saved team without the units that
-- already fought in this raid, or for 0 the strongest four that are left.
function Raid.lineup(p: Profile, index: number, spent: { string }): { string }
	local out = {}
	if index == 0 then
		local power = {}
		for id in p.roster do
			if not table.find(spent, id) then
				power[id] = Snapshot.unitPower(p, id)
				table.insert(out, id)
			end
		end
		table.sort(out, function(a, b)
			return if power[a] == power[b] then a < b else power[a] > power[b]
		end)
		return table.move(out, 1, Teams.SIZE, 1, {})
	end
	local preset = p.teams.presets[index]
	for _, id in if preset then preset.slots else {} do
		if p.roster[id] and not table.find(spent, id) then
			table.insert(out, id)
		end
	end
	return out
end

-- Units that can still fight in this raid.
function Raid.unitsLeft(p: Profile, spent: { string }): number
	local left = 0
	for id in p.roster do
		left += if table.find(spent, id) then 0 else 1
	end
	return left
end

local function sameUnits(a: { string }, b: { string }): boolean
	for _, id in a do
		if not table.find(b, id) then
			return false
		end
	end
	return #a == #b
end

-- Every different team the player can attack with next: the saved ones first, the
-- active one at the top, and then the strongest of all that are left.
function Raid.lineups(p: Profile, spent: { string }): { Lineup }
	local out: { Lineup } = {}
	local function add(index: number, name: string)
		local units = Raid.lineup(p, index, spent)
		if #units == 0 then
			return
		end
		for _, other in out do
			if sameUnits(other.units, units) then
				return
			end
		end
		table.insert(out, { index = index, name = name, units = units, power = Snapshot.teamPower(p, units) })
	end
	add(p.teams.active, Teams.active(p).name)
	for i, preset in p.teams.presets do
		add(i, preset.name)
	end
	add(0, "Best of the rest")
	return out
end

---------------------------------------------------------------------------
-- Rewards
---------------------------------------------------------------------------

-- Raids that still pay today.
function Raid.rewardsLeft(p: Profile, ctx: Ctx): number
	local done = if p.raid.day == Calendar.day(ctx.now) then p.raid.done else 0
	return math.max(0, Raids.REWARDED - done)
end

-- Whether a win at this difficulty would pay the bonus of the week.
function Raid.weeklyLeft(p: Profile, ctx: Ctx, difficultyId: string): boolean
	return p.raid.week ~= Calendar.week(ctx.now) or not p.raid.gems[difficultyId]
end

-- `fair` is an equal part of the damage. Everyone who fought is in some tier.
function Raid.tier(damage: number, fair: number): Raids.TierDef
	for _, tier in Raids.TIERS do
		if damage >= fair * tier.from then
			return tier
		end
	end
	return Raids.TIERS[#Raids.TIERS]
end

local function scaled(reward: Reward, share: number): Reward
	local resources = {}
	for resource, amount in reward.resources or {} do
		resources[resource] = math.ceil(amount * share)
	end
	return { resources = resources }
end

-- What this raid would pay the player now, as if there were rewards left today.
function Raid.payout(
	p: Profile,
	ctx: Ctx,
	boss: Raids.BossDef,
	difficulty: Raids.DifficultyDef,
	tier: Raids.TierDef,
	won: boolean
): Payout
	local own = scaled(difficulty.reward, tier.share)
	local parts = { own }
	local out: Payout = { own = own, total = own }
	if won then
		local kill: Reward = table.clone(difficulty.kill)
		if difficulty.title then
			kill.cosmetics = table.clone(kill.cosmetics or {})
			table.insert(kill.cosmetics :: { string }, `title_{boss.id}`)
		end
		out.kill = kill
		table.insert(parts, kill)
		if Raid.weeklyLeft(p, ctx, difficulty.id) then
			local weekly: Reward = table.clone(difficulty.weekly)
			weekly.pets = if difficulty.pet then { boss.pet } else nil
			out.weekly = weekly
			table.insert(parts, weekly)
		end
		if difficulty.odds and p.raid.gearDay ~= Calendar.day(ctx.now) then
			out.item = boss.item
		end
	end
	out.total = Tasks.merge(parts)
	return out
end

-- Pays one raid, once: asking again with the same id changes nothing. A raid that
-- ended still pays after raids are switched off.
local function settle(p: Profile, ctx: Ctx, args: any): Result
	local raid = p.raid
	local boss, difficulty = Raids.bosses[args.boss], Raids.difficulties[args.difficulty]
	if table.find(raid.paid, args.raidId) then
		return fail("ALREADY_CLAIMED")
	elseif not boss or not difficulty then
		return fail("BAD_ARGS")
	end
	table.insert(raid.paid, args.raidId)
	if #raid.paid > PAID_KEPT then
		table.remove(raid.paid, 1)
	end
	Codex.record(p, { boss.id }, args.won)
	local tier = Raids.TIERS[#Raids.TIERS]
	for _, def in Raids.TIERS do
		tier = if def.id == args.tier then def else tier
	end
	if args.won then
		Counters.add(p, "BATTLES_WON")
		Counters.add(p, "RAIDS_WON")
		if args.party > 1 then
			Counters.add(p, "RAIDS_TOGETHER")
		end
	end
	local data: any = { raidId = args.raidId, tier = tier.id, rewarded = Raid.rewardsLeft(p, ctx) > 0 }
	if data.rewarded then
		local payout = Raid.payout(p, ctx, boss, difficulty, tier, args.won)
		raid.done += 1
		GuildPoints.earn(p, ctx, "RAID")
		if payout.weekly then
			raid.gems[difficulty.id] = true
		end
		local total = payout.total
		if payout.item then
			raid.gearDay = Calendar.day(ctx.now)
			local quality = Drops.quality(Drops.ODDS[difficulty.odds :: string], ctx.roll())
			total = Tasks.merge({ total, { gear = { { defId = Gear.itemId(payout.item, quality) } } } })
		end
		data.weekly = payout.weekly ~= nil
		data.gear = payout.item ~= nil
		data.granted = Ledger.grant(p, ctx, total, "raid")
	end
	data.left = Raid.rewardsLeft(p, ctx)
	table.insert(ctx.log, {
		name = "raid_result",
		fields = {
			boss = boss.id,
			difficulty = difficulty.id,
			won = args.won,
			party = args.party,
			tier = tier.id,
			rewarded = data.rewarded,
		},
	})
	return { ok = true, data = data }
end

---------------------------------------------------------------------------
-- Battles
---------------------------------------------------------------------------

-- A Protocol.BattleTicket against the boss as it is now. `stageId` is "raid-"
-- and a team's index (Raid.lineup). Nothing is saved.
local function begin(p: Profile, ctx: Ctx, args: any): Result
	if not Raid.isOpen(p, ctx) then
		return fail(if ctx.flags.RAIDS then "RAID_LOCKED" else "FEATURE_OFF")
	end
	local index = tonumber(string.match(args.stageId, "^raid%-(%d)$"))
	if not index then
		return fail("BAD_ARGS")
	end
	local units = Raid.lineup(p, index, args.spent)
	if #units == 0 then
		return fail(if Raid.unitsLeft(p, args.spent) == 0 then "NO_UNITS_LEFT" else "EMPTY_TEAM")
	end
	local boss, difficulty = Raids.bosses[args.boss], Raids.difficulties[args.difficulty]
	local skins = {}
	for i, id in units do
		skins[`A{i}`] = p.roster[id].skin
	end
	local mode: Mode = {
		kind = "RAID",
		raidId = args.raidId,
		name = boss.name,
		difficulty = difficulty.id,
		hp = args.hp,
		max = args.max,
		skins = skins,
	}
	return {
		ok = true,
		data = {
			battleId = args.battleId,
			stageId = args.stageId,
			teamA = Snapshot.teamFromProfile(p, units),
			teamB = Raids.team(boss, difficulty, Moves, args.hp, args.max),
			seed = args.seed,
			options = {
				opener = "A",
				manual = { A = true },
				maxRounds = Raids.ROUNDS,
				pets = { A = Pets.forBattle(p, ctx) },
			},
			mode = mode,
		},
	}
end

local actions: { [string]: Types.Action } = {
	begin = {
		args = {
			stageId = "string",
			battleId = "string",
			seed = "number",
			raidId = "string",
			boss = "string",
			difficulty = "string",
			hp = "number",
			max = "number",
			spent = "data",
		},
		internal = true,
		run = begin,
	},
	-- One battle is over; the raid may go on.
	fought = {
		args = { maxCombo = "number", chases = "number" },
		internal = true,
		run = function(p, _ctx, args)
			Counters.add(p, "CHASES_TRIGGERED", args.chases)
			Counters.add(p, "MAX_COMBO_REACHED", args.maxCombo)
			return { ok = true, data = {} }
		end,
	},
	started = {
		args = { boss = "string", difficulty = "string", party = "number" },
		internal = true,
		run = function(_p, ctx, args)
			table.insert(ctx.log, { name = "raid_start", fields = table.clone(args) })
			return { ok = true, data = {} }
		end,
	},
	settle = {
		args = {
			raidId = "string",
			boss = "string",
			difficulty = "string",
			tier = "string",
			won = "boolean",
			party = "number",
		},
		internal = true,
		run = settle,
	},
}

Raid.actions = actions

return Raid
