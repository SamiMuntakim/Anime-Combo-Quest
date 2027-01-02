--!strict
-- Guilds, one player's side: which guild they are in, what they did for it, the attack
-- on the weekly boss, and what they may collect. The guild everyone shares is a record
-- of its own (server/Lib/GuildBook); GuildService calls everything `internal`.

local ArenaTeam = require("../../Content/ArenaTeam")
local Calendar = require("../Calendar")
local Counters = require("../Counters")
local Data = require("../../Data/Guilds")
local Ftue = require("./Ftue")
local GuildPoints = require("../GuildPoints")
local Ledger = require("../Ledger")
local Moves = require("../../Data/Moves")
local Raids = require("../../Data/Raids")
local State = require("../State/Guild")
local Tasks = require("../Tasks")
local Teams = require("./Teams")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

-- What the whole guild did, from its record: this week and the last, and all it ever did.
export type Progress = { weeks: { { week: number, points: number, damage: number } }, total: number }
-- What the Battle screen may want to show next to the fight.
export type Mode = { kind: "GUILD", name: string, skins: { [string]: string } }
export type Kind = "CHEST" | "BOSS"
export type Claim = { week: number, kind: Kind, tier: number, reward: Types.Reward }

local LAST_LEVEL = #Data.LEVELS

local Guild = {}

local function fail(code: string): Result
	return { ok = false, err = code }
end

function Guild.isOpen(p: Profile, ctx: Ctx): boolean
	return ctx.flags.GUILDS == true and Ftue.unlocked(p, "GUILDS")
end

-- Why this player can't be in guilds now; nil if they can.
function Guild.closed(p: Profile, ctx: Ctx): string?
	if not ctx.flags.GUILDS then
		return "FEATURE_OFF"
	end
	return if Ftue.unlocked(p, "GUILDS") then nil else "GUILD_LOCKED"
end

-- See ROLLERS in Meta/init.
function Guild.refresh(p: Profile, ctx: Ctx)
	local guild, day, week = p.guild, Calendar.day(ctx.now), Calendar.week(ctx.now)
	if guild.day ~= day then
		guild.day, guild.today = day, {}
	end
	for key in table.clone(guild.weeks) do
		if (tonumber(key) :: number) < week - 1 then
			guild.weeks[key] = nil
		end
	end
	for key in table.clone(guild.claimed) do
		if (tonumber(string.match(key, "^%d+")) :: number) < week - 1 then
			guild.claimed[key] = nil
		end
	end
	if guild.battle and guild.battle.week < week - 1 then
		guild.battle = nil
	end
end

---------------------------------------------------------------------------
-- Coming and going
---------------------------------------------------------------------------

-- Seconds until the player may join another guild.
function Guild.cooldown(p: Profile, now: number): number
	return if p.guild.leftAt == 0 then 0 else math.max(0, p.guild.leftAt + Data.COOLDOWN - now)
end

-- Why this player can't join one; nil if they can.
function Guild.cantJoin(p: Profile, ctx: Ctx): string?
	local closed = Guild.closed(p, ctx)
	if closed then
		return closed
	elseif p.guild.id ~= "" then
		return "IN_A_GUILD"
	end
	return if Guild.cooldown(p, ctx.now) > 0 then "GUILD_COOLDOWN" else nil
end

local function enter(p: Profile, guildId: string, weeks: { [string]: State.Work })
	local guild = p.guild
	guild.id, guild.asked, guild.leftAt = guildId, "", 0
	guild.weeks = table.clone(weeks)
	guild.battle = nil
end

---------------------------------------------------------------------------
-- Collecting
---------------------------------------------------------------------------

-- Every reward the guild has reached and this player has earned and not collected yet.
function Guild.claims(p: Profile, now: number, progress: Progress): { Claim }
	local out: { Claim } = {}
	local this = Calendar.week(now)
	for _, of in progress.weeks do
		local work = p.guild.weeks[tostring(of.week)]
		if not work or of.week > this or of.week < this - 1 then
			continue
		end
		local function add(kind: Kind, tiers: { Data.Tier }, reached: number, earned: boolean)
			for i, tier in tiers do
				if earned and reached >= tier.need and not p.guild.claimed[`{of.week}:{kind}:{i}`] then
					table.insert(out, { week = of.week, kind = kind, tier = i, reward = tier.reward })
				end
			end
		end
		add("CHEST", Data.CHEST, of.points, work.points >= Data.OWN_POINTS)
		add("BOSS", Data.BOSS, of.damage, work.attacks >= Data.ATTACKS_NEEDED)
	end
	return out
end

-- The frame for being in a guild of the last level, while it is still missing.
local function frame(p: Profile, progress: Progress): Types.Reward?
	local due = Data.level(progress.total) >= LAST_LEVEL and not p.cosmetics[Data.TOP_FRAME]
	return if due then { cosmetics = { Data.TOP_FRAME } } else nil
end

function Guild.ready(p: Profile, now: number, progress: Progress): boolean
	return #Guild.claims(p, now, progress) > 0 or frame(p, progress) ~= nil
end

-- Pays all of it. nil if there was nothing.
local function pay(p: Profile, ctx: Ctx, progress: Progress): Ledger.Granted?
	local rewards = {}
	for _, claim in Guild.claims(p, ctx.now, progress) do
		p.guild.claimed[`{claim.week}:{claim.kind}:{claim.tier}`] = true
		table.insert(rewards, claim.reward)
		table.insert(ctx.log, { name = "guild_reward", fields = { kind = claim.kind, tier = claim.tier } })
	end
	local look = frame(p, progress)
	if look then
		table.insert(rewards, look)
	end
	return if #rewards > 0 then Ledger.grant(p, ctx, Tasks.merge(rewards), "guild") else nil
end

---------------------------------------------------------------------------
-- The boss
---------------------------------------------------------------------------

function Guild.canAttack(p: Profile, ctx: Ctx): boolean
	return p.guild.battle ~= nil or p.guild.attackDay ~= Calendar.day(ctx.now)
end

local function ticket(battle: State.Battle): Result
	local boss = Data.boss(battle.week)
	local skins = {}
	for i, look in ArenaTeam.looks(battle.team) do
		if look.skin then
			skins[`A{i}`] = look.skin
		end
	end
	local mode: Mode = { kind = "GUILD", name = boss.name, skins = skins }
	return {
		ok = true,
		data = {
			battleId = battle.id,
			stageId = "guild-boss",
			teamA = ArenaTeam.snapshot(battle.team),
			teamB = Raids.team(boss, Raids.difficulties[Data.DIFFICULTY], Moves, Data.BOSS_HP, Data.BOSS_HP),
			seed = battle.seed,
			options = {
				opener = "A",
				manual = { A = true },
				maxRounds = Raids.ROUNDS,
				pets = { A = ArenaTeam.pet(battle.team) },
			},
			mode = mode,
		},
	}
end

-- A Protocol.BattleTicket. An attack that broke off goes first, exactly as it was.
local function begin(p: Profile, ctx: Ctx, args: any): Result
	local guild = p.guild
	if not ctx.flags.GUILDS or not ctx.flags.GUILD_BOSS then
		return fail("FEATURE_OFF")
	elseif guild.id == "" then
		return fail("NO_GUILD")
	end
	local open = guild.battle
	if open then
		if open.tries >= Data.TRIES then
			return fail("GUILD_SPENT") -- the server runs `giveUp`
		end
		open.tries += 1
		return ticket(open)
	elseif not Guild.canAttack(p, ctx) then
		return fail("GUILD_ATTACKED")
	end
	local team = ArenaTeam.pack(p, Teams.active(p).slots, ctx.flags.PETS)
	if #team == 0 then
		return fail("EMPTY_TEAM")
	end
	guild.attackDay = Calendar.day(ctx.now)
	local battle: State.Battle =
		{ id = args.battleId, week = Calendar.week(ctx.now), team = team, seed = args.seed, tries = 1 }
	guild.battle = battle
	table.insert(ctx.log, { name = "guild_attack", fields = { boss = Data.boss(battle.week).id } })
	return ticket(battle)
end

-- The attack is over: its damage counts for the week it was started in.
local function settle(p: Profile, ctx: Ctx, args: any): Result
	local battle = p.guild.battle
	if not battle or battle.id ~= args.battleId then
		return fail("BATTLE_NOT_FOUND")
	end
	p.guild.battle = nil
	local work = GuildPoints.work(p, battle.week)
	work.damage += args.damage
	work.attacks += 1
	Counters.add(p, "CHASES_TRIGGERED", args.chases)
	Counters.add(p, "MAX_COMBO_REACHED", args.maxCombo)
	table.insert(ctx.log, { name = "guild_result", fields = { boss = Data.boss(battle.week).id, value = args.damage } })
	return {
		ok = true,
		data = {
			damage = args.damage,
			week = battle.week,
			granted = Ledger.grant(p, ctx, Data.ATTACK_REWARD, "guild"),
		},
	}
end

---------------------------------------------------------------------------

Guild.actions = {
	-- The record is made already; this pays for it.
	create = {
		args = { guildId = "string" },
		internal = true,
		run = function(p, ctx, args)
			local no = Guild.cantJoin(p, ctx)
			if no then
				return fail(no)
			elseif not Ledger.spend(p, ctx, { GOLD = Data.COST }, "guild") then
				return fail("NOT_ENOUGH_GOLD")
			end
			enter(p, args.guildId, {})
			table.insert(ctx.log, { name = "guild_join", fields = { how = "CREATE" } })
			return { ok = true, data = {} }
		end,
	},
	-- In the record by now. `weeks`: what they did there before they once left.
	join = {
		args = { guildId = "string", weeks = "data" },
		internal = true,
		run = function(p, ctx, args)
			if p.guild.id ~= "" then
				return fail("IN_A_GUILD")
			end
			enter(p, args.guildId, args.weeks)
			table.insert(ctx.log, { name = "guild_join", fields = { how = "JOIN" } })
			return { ok = true, data = {} }
		end,
	},
	ask = {
		args = { guildId = "string" }, -- "": takes it back
		internal = true,
		run = function(p, _ctx, args)
			p.guild.asked = args.guildId
			return { ok = true, data = {} }
		end,
	},
	-- Left, or was sent away. What was reached until now is paid either way.
	leave = {
		args = { progress = "data", sent = "boolean" },
		internal = true,
		run = function(p, ctx, args)
			if p.guild.id == "" then
				return fail("NO_GUILD")
			end
			local granted = pay(p, ctx, args.progress)
			p.guild.id, p.guild.weeks, p.guild.battle = "", {}, nil
			p.guild.leftAt = if args.sent then 0 else ctx.now
			return { ok = true, data = { granted = granted } }
		end,
	},
	collect = {
		args = { progress = "data" },
		internal = true,
		run = function(p, ctx, args)
			if p.guild.id == "" then
				return fail("NO_GUILD")
			end
			local granted = pay(p, ctx, args.progress)
			return if granted then { ok = true, data = { granted = granted } } else fail("NOTHING_TO_CLAIM")
		end,
	},
	begin = { args = { battleId = "string", seed = "number" }, internal = true, run = begin },
	settle = {
		args = { battleId = "string", damage = "number", maxCombo = "number", chases = "number" },
		internal = true,
		run = settle,
	},
	-- Walked out, or it broke off too often: no damage. Without an id, whatever is spent.
	giveUp = {
		args = { battleId = "string?" },
		internal = true,
		run = function(p, _ctx, args)
			local battle: State.Battle? = p.guild.battle
			if not battle then
				return fail("BATTLE_NOT_FOUND")
			elseif battle.id ~= args.battleId and (args.battleId or battle.tries < Data.TRIES) then
				return fail("BATTLE_NOT_FOUND")
			end
			p.guild.battle = nil
			return { ok = true, data = {} }
		end,
	},
} :: { [string]: Types.Action }

return Guild
