--!strict
-- Named players to preview screens with. Built with the game's own rules where
-- that is short, so they stay possible.

local Events = require("../../../src/shared/Meta/Domains/Events")
local Flags = require("../../../src/shared/Meta/Flags")
local GearData = require("../../../src/shared/Data/Gear")
local Ledger = require("../../../src/shared/Meta/Ledger")
local Meta = require("../../../src/shared/Meta")
local MetaFixtures = require("../../../tests/lib/MetaFixtures")
local Profile = require("../../../src/shared/Meta/Profile")
local StageData = require("../../../src/shared/Data/Stages")
local Types = require("../../../src/shared/Meta/Types")
local Units = require("../../../src/shared/Data/Units")

export type State = {
	profile: Types.Profile,
	flags: { [string]: boolean },
	passes: { [string]: boolean },
	trials: { [string]: boolean }?, -- passes on a free trial
	now: number,
	celebration: { fromName: string, endsAt: number }?,
}

local States = {}

States.order = { "new", "midgame", "buyer", "rich", "everything" }

local STORY: { string } = {}
for _, chapter in StageData.chapters do
	for _, stageId in chapter.stages do
		table.insert(STORY, stageId)
	end
end

local function clearStory(p: Types.Profile, count: number, stars: number)
	for i = 1, math.min(count, #STORY) do
		p.story.stars[STORY[i]] = if i % 3 == 0 then math.max(1, stars - 1) else stars
	end
	p.counters.life.values.STORY_CLEARED = math.min(count, #STORY)
	p.counters.life.values.BATTLES_WON = count * 2
end

local function giveGear(p: Types.Profile, ctx: Types.Ctx, count: number)
	for i = 1, count do
		local defId = GearData.order[(i * 4) % #GearData.order + 1]
		local secondaries = GearData.legalSecondaries(defId)
		Ledger.grant(p, ctx, { gear = { { defId = defId, secondary = secondaries[i % #secondaries + 1] } } }, "preview")
	end
	local i = 0
	for _, item in p.gear do
		i += 1
		item.level = i % 6
		item.favorite = i % 7 == 0
	end
end

local BUILD: { [string]: (ctx: Types.Ctx) -> Types.Profile } = {
	-- Just won the prologue: four starters, first gems, nothing cleared.
	new = function(ctx)
		local p = MetaFixtures.profile(ctx, { FREE_GEMS = 300 })
		p.ftue.step = "SUMMON"
		return p
	end,
	midgame = function(ctx)
		local p =
			MetaFixtures.profile(ctx, { GOLD = 4820, FREE_GEMS = 640, UNIT_XP = 910, AWAKEN_MAT = 18, GEAR_ORE = 46 })
		p.ftue.step = "DONE"
		clearStory(p, 13, 3)
		p.waves.best, p.waves.checkpoint = 14, 10
		local level = 16
		for _, unitId in Profile.STARTERS do
			p.roster[unitId].level = level
			level -= 3
		end
		giveGear(p, ctx, 14)
		p.checkIn.days, p.checkIn.lastDay = 4, ctx.now // 86400 - 1
		Meta.refresh(p, ctx) -- today's counters
		local day = p.counters.day.values
		day.BATTLES_WON, day.CHASES_TRIGGERED, day.UPGRADES_DONE = 3, 8, 1
		local life = p.counters.life.values
		life.SUMMONS_PERFORMED, life.UNITS_LEVELED, life.CHASES_TRIGGERED, life.WAVES_CLEARED = 24, 40, 180, 30
		life.MAX_COMBO_REACHED, life.UNITS_OWNED = 17, 4
		return p
	end,
	-- Lots of everything, all launch features on.
	rich = function(ctx)
		local p = MetaFixtures.profile(
			ctx,
			{ GOLD = 1284500, FREE_GEMS = 23450, UNIT_XP = 88200, AWAKEN_MAT = 1240, GEAR_ORE = 3120 }
		)
		p.ftue.step = "DONE"
		for _, unitId in Units.roster do
			Ledger.addUnit(p, ctx, unitId, "preview")
			p.roster[unitId].level = 30
			p.roster[unitId].awakening = 2
		end
		clearStory(p, #STORY, 3)
		p.waves.best, p.waves.checkpoint = 87, 80
		giveGear(p, ctx, 148)
		p.checkIn.days, p.checkIn.lastDay = 41, ctx.now // 86400
		p.checkIn.claimed = { day2 = true, day7 = true }
		local life = p.counters.life.values
		life.SUMMONS_PERFORMED, life.UNITS_LEVELED, life.UNITS_AWAKENED = 210, 170, 12
		life.CHASES_TRIGGERED, life.WAVES_CLEARED, life.MAX_COMBO_REACHED = 2400, 410, 24
		life.DAYS_PLAYED, life.BATTLES_WON = 41, 730
		table.insert(
			p.commerce.inbox,
			{
				id = "mail1",
				kind = "SYSTEM",
				title = "Your gear bag was full",
				body = "Make some room, then collect this.",
				reward = { gear = { { defId = GearData.order[1] } } },
				at = ctx.now - 7200,
			} :: Types.InboxItem
		)
		return p
	end,
}

-- Launch features only, and all three launch products bought and in use.
function BUILD.buyer(ctx)
	local p = BUILD.midgame(ctx)
	p.commerce.xpHelper = { { purchaseId = "preview-1", winsLeft = 3 } }
	p.roster.yellow_flash.skin = "skin_yellow_flash_midnight"
	p.equipped = { FRAME = "frame_midnight", TRAIL = "trail_midnight", FINISHER_SOUND = "sound_fanfare" }
	return p
end

-- The rich player with every feature on, every cosmetic, a pass or two, and a
-- date inside the first event and season.
function BUILD.everything(ctx)
	local Cosmetics = require("../../../src/shared/Data/Cosmetics")
	local p = BUILD.rich(ctx)
	Ledger.grant(p, ctx, { cosmetics = table.clone(Cosmetics.order) }, "preview")
	for _, id in Cosmetics.order do
		local def = Cosmetics.byId[id]
		if def.kind == "SKIN" and def.unitId and p.roster[def.unitId] then
			p.roster[def.unitId].skin = id
		elseif def.kind ~= "SKIN" then
			p.equipped[def.kind] = id
		end
	end
	return p
end

-- Halfway through whatever event and season are on.
local function playLiveOps(p: Types.Profile, ctx: Types.Ctx)
	Meta.refresh(p, ctx)
	if p.event.id ~= "" then
		p.event.tokens = 640
		for n = 1, 3 do
			Events.markCleared(p, n)
		end
		local values = p.counters.event.values
		values.BATTLES_WON, values.UNITS_LEVELED, values.GOLD_SPENT = 26, 9, 2600
		values.DAYS_PLAYED, values.CHASES_TRIGGERED, values.NON_CHAIN_WINS = 3, 64, 3
	end
	if p.season.id ~= "" then
		p.season.xp = 1290
		p.season.free["1"], p.season.free["2"] = true, true
	end
end

local function clockFor(name: string): number
	if name ~= "everything" then
		return MetaFixtures.NOW
	end
	local EventData = require("../../../src/shared/Data/Events")
	local Seasons = require("../../../src/shared/Data/Seasons")
	-- A moment when both an event and a season are on, if there is one.
	for _, event in EventData.list do
		for _, season in Seasons.list do
			local from = math.max(event.startsAt, season.startsAt)
			if from + 4 * 86400 < math.min(event.endsAt, season.endsAt) then
				return from + 3 * 86400 + 5000
			end
		end
	end
	return if EventData.list[1] then EventData.list[1].startsAt + 90000 else MetaFixtures.NOW
end

-- `at` (UTC seconds) puts the player on another date, to see another event.
function States.get(name: string, at: number?): State
	local build = BUILD[name]
	assert(build, `no state "{name}". Try: {table.concat(States.order, ", ")}`)
	local now = at or clockFor(name)
	local ctx = MetaFixtures.ctx({ now = now })
	local profile = build(ctx)
	if name == "everything" then
		playLiveOps(profile, ctx)
	end
	return {
		profile = profile,
		-- "new", "midgame" and "buyer" are what players have at launch.
		flags = Flags.resolve(name == "everything" or name == "rich"),
		passes = if name == "everything"
			then { PASS_VIP = true, PASS_PRESETS = true, PASS_GEAR_BAG = true }
			elseif name == "buyer" then { PASS_STARTER_STYLE = true, PASS_COMBO_SOUND = true }
			else {},
		now = now,
		celebration = if name == "everything" then { fromName = "MoonRunner", endsAt = now + 862 } else nil,
	}
end

return States
