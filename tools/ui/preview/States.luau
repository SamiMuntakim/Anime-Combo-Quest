--!strict
-- Named players to preview screens with. Built with the game's own rules where
-- that is short, so they stay possible.

local Arena = require("../../../src/shared/Meta/Domains/Arena")
local ArenaTeam = require("../../../src/shared/Content/ArenaTeam")
local Auction = require("../../../src/shared/Meta/Domains/Auction")
local AuctionData = require("../../../src/shared/Data/Auction")
local Calendar = require("../../../src/shared/Meta/Calendar")
local Economy = require("../../../src/shared/Data/Economy")
local Events = require("../../../src/shared/Meta/Domains/Events")
local Flags = require("../../../src/shared/Meta/Flags")
local Ftue = require("../../../src/shared/Meta/Domains/Ftue")
local GearData = require("../../../src/shared/Data/Gear")
local GuildPoints = require("../../../src/shared/Meta/GuildPoints")
local Ledger = require("../../../src/shared/Meta/Ledger")
local Meta = require("../../../src/shared/Meta")
local MetaFixtures = require("../../../tests/lib/MetaFixtures")
local Profile = require("../../../src/shared/Meta/Profile")
local StageData = require("../../../src/shared/Data/Stages")
local Stages = require("../../../src/shared/Meta/Domains/Stages")
local Types = require("../../../src/shared/Meta/Types")
local Units = require("../../../src/shared/Data/Units")

export type State = {
	profile: Types.Profile,
	flags: { [string]: boolean },
	passes: { [string]: boolean },
	trials: { [string]: boolean }?, -- passes on a free trial
	now: number,
	celebration: { fromName: string, endsAt: number }?,
	restricted: boolean?, -- may not buy anything random
	disabledProducts: { [string]: boolean }?, -- taken off sale
}

local States = {}

States.order = { "new", "midgame", "buyer", "rich", "everything", "first" }

-- Players a certain way into the story: "at-1-3" has just won stage 1-3 with the
-- guide still running, "at-10-10" has seen it all. They show Studio's features;
-- "live-1-3" is the same player on a public server (Flags' `live` values).
for _, at in { "1-1", "1-3", "1-5", "1-10", "2-2", "2-5", "2-10", "5-5", "10-10" } do
	table.insert(States.order, `at-{at}`)
	table.insert(States.order, `live-{at}`)
end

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
		item.bound = i % 3 == 0 -- the rest came from boss waves
	end
end

-- Most kinds, a few spares, one that has grown, and tracks for the Den.
local function givePets(p: Types.Profile, ctx: Types.Ctx)
	local ids = { "moon_rabbit", "ember_chick", "dewdrop", "dewdrop", "button_mouse", "ember_chick", "lantern_moth" }
	for i, petId in ids do
		Ledger.grant(p, ctx, { pets = { petId } }, "preview")
		ctx.now += i % 2
	end
	local active = p.pets.owned[p.pets.active]
	active.level, active.hearts = 4, 1
	p.pets.den.since = p.counters.life.values.BATTLES_WON - 64
end

local BUILD: { [string]: (ctx: Types.Ctx) -> Types.Profile } = {
	-- Joins for the first time: the prologue starts by itself.
	first = function(ctx)
		return Profile.new(ctx.now)
	end,
	-- Just won the prologue: four starters, first gems, nothing cleared.
	new = function(ctx)
		local p = MetaFixtures.profile(ctx, { FREE_GEMS = Economy.PROLOGUE_GEMS }, Profile.STARTERS)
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
		for _, unitId in MetaFixtures.TEAM do
			p.roster[unitId].level = level
			level -= 3
		end
		giveGear(p, ctx, 14)
		p.checkIn.days, p.checkIn.lastDay = 4, ctx.now // 86400 -- taken: a waiting one would open over the town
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
			{ GOLD = 1284500, FREE_GEMS = 23450, PAID_GEMS = 1250, UNIT_XP = 88200, AWAKEN_MAT = 1240, GEAR_ORE = 3120 }
		)
		p.ftue.step = "DONE"
		for i, unitId in Units.roster do
			for _ = 0, i * 3 % 8 do -- some more than once
				Ledger.addUnit(p, ctx, unitId, "preview")
			end
			for _ = 1, 5 do -- as many copies used as there are
				Meta.run(p, ctx, "Roster.useCopy", { unitId = unitId })
			end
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
		givePets(p, ctx)
		-- In a guild, with a share of this week's chest and boss (see Guildhall).
		p.guild.id = "guild1"
		GuildPoints.work(p, Calendar.week(ctx.now)).points = 160
		GuildPoints.work(p, Calendar.week(ctx.now)).attacks = 1
		GuildPoints.work(p, Calendar.week(ctx.now)).damage = 31400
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

-- Someone who won the story up to a stage, a little of everything else to match.
local function storyPlayer(ctx: Types.Ctx, chapter: number, index: number): Types.Profile
	local cleared = (chapter - 1) * 10 + index
	local far = cleared / #STORY
	local p = MetaFixtures.profile(ctx, {
		GOLD = 600 + cleared * 900,
		FREE_GEMS = 120 + cleared * 14 % 900,
		UNIT_XP = 150 + cleared * 160,
		AWAKEN_MAT = cleared * 3 % 80,
		GEAR_ORE = cleared * 9,
	}, Profile.STARTERS)
	for i = 1, math.floor(3 + far * (#Units.roster - 3)) do
		Ledger.addUnit(p, ctx, Units.roster[i], "preview")
	end
	for i, unitId in p.teams.presets[1].slots do
		p.roster[unitId].level = math.max(1, math.floor(cleared * 0.75) + 5 - i)
		p.roster[unitId].awakening = if cleared < 10 then 0 else math.min(5, 1 + chapter // 2)
	end
	clearStory(p, cleared, 3)
	-- The scenes on the way here were watched.
	p.story.scene = chapter * 100 + index * 2
	-- Chests are opened as they come, all but the newest chapter's.
	for id = 1, chapter - 1 do
		for _, chest in StageData.chapters[id].chests do
			if Stages.chapterStars(p, id) >= chest.stars then
				p.story.chests[Stages.chestKey(id, chest.stars)] = true
			end
		end
	end
	-- The guide moves on by itself past every stage that is won.
	p.ftue.step = if chapter == 1 or cleared == 10 then "SUMMON" else "DONE"
	if cleared >= 6 then
		giveGear(p, ctx, math.min(120, cleared))
	end
	if cleared > 10 then
		p.waves.best, p.waves.checkpoint = cleared - 6, (cleared - 6) // 10 * 10
	end
	-- They looked at everything but what this very stage opened.
	for _, id in Ftue.NEWS do
		if Ftue.unlocked(p, id) and Ftue.opensAt(id) ~= STORY[cleared] then
			p.ftue.seen[id] = true
		end
	end
	Meta.refresh(p, ctx)
	local life = p.counters.life.values
	life.SUMMONS_PERFORMED, life.UNITS_LEVELED = 10 + cleared, cleared * 2
	life.UNITS_AWAKENED = if cleared < 10 then 0 else 4 * p.roster[Profile.STARTERS[1]].awakening
	life.UNITS_OWNED, life.WAVES_CLEARED = 7, p.waves.best
	return p
end

local MIDNIGHT = { "skin_yellow_flash_midnight", "frame_midnight", "trail_midnight" }

-- Launch features only, and all three launch products bought and in use.
function BUILD.buyer(ctx)
	local p = BUILD.midgame(ctx)
	p.commerce.xpHelper = { { purchaseId = "preview-1", winsLeft = 3 } }
	p.commerce.bought.BUNDLE_STARTER = 1
	for _, id in MIDNIGHT do
		p.cosmetics[id] = { source = "PRODUCT", purchaseId = "preview-2", at = ctx.now }
	end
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

-- Other players near this one's rating, as the Arena's index would list them.
function States.arenaCards(p: Types.Profile): { any }
	local power = ArenaTeam.power(ArenaTeam.pack(p, p.teams.presets[p.teams.active].slots))
	local out = {}
	for i, team in
		{
			{ "crimson_crow", "yellow_flash", "lightning_avenger", "jade_empress" },
			{ "shrine_tyrant", "gale_ronin", "tidebreaker", "lotus_sage" },
		}
	do
		local packed = Arena.teamOf(team, power * (0.9 + i * 0.08))
		table.insert(out, {
			userId = 100 + i,
			name = ({ "MoonRunner", "TeaDragon" })[i],
			rating = p.arena.rating - 180 + i * 100,
			power = ArenaTeam.power(packed),
			team = packed,
			at = 0,
		})
	end
	return out
end

-- Some weeks into the Arena, with fights in both directions.
local function playArena(p: Types.Profile, ctx: Types.Ctx, rating: number)
	Meta.refresh(p, ctx)
	local arena = p.arena
	arena.rating, arena.best, arena.record = rating, rating + 24, rating + 24
	arena.wins, arena.losses, arena.tickets = 14, 9, 3
	arena.unseen = 2
	p.counters.week.values.ARENA_WON = 3
	local cards = States.arenaCards(p)
	local mine = ArenaTeam.pack(p, p.teams.presets[p.teams.active].slots)
	for i = 1, 7 do
		local attack, won = i % 3 ~= 1, i % 2 == 0
		table.insert(arena.history, {
			id = `preview-{i}`,
			at = ctx.now - i * i * 2900,
			attack = attack,
			won = won,
			change = if attack then (if won then 17 else -11) elseif won then 4 else -4,
			rival = if i == 3 then Arena.bot(rating, 2000, ctx.roll) else cards[i % 2 + 1],
			team = mine,
			seed = i,
			inputs = if i == 5 then "" else "A..",
			revenged = i == 7,
		})
	end
end

-- Four of the five stalls in use: one sold, one that ran out, two still up.
local function playAuction(p: Types.Profile, ctx: Types.Ctx)
	for i, state in { "SOLD", "EXPIRED", "LIVE", "LIVE" } do
		local items = Auction.sellable(p, ctx)
		local item = items[if i % 2 == 1 then 1 else #items // i]
		local listed: any = Meta.run(p, ctx, "Auction.list", { uid = item.uid, price = AuctionData.suggest(item) })
		local listing = p.auction.escrow[listed.data.listingId]
		listing.state = state :: any
		listing.expiresAt -= i * 4000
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
	local on, chapter, index = string.match(name, "^(%a+)%-(%d+)%-(%d+)$")
	if on == "at" or on == "live" then
		build = function(ctx)
			return storyPlayer(ctx, tonumber(chapter) :: number, tonumber(index) :: number)
		end
	end
	assert(build, `no state "{name}". Try: {table.concat(States.order, ", ")}`)
	local now = at or clockFor(name)
	local ctx = MetaFixtures.ctx({ now = now })
	local profile = build(ctx)
	if name == "everything" then
		playLiveOps(profile, ctx)
	end
	if name == "everything" or name == "rich" then
		ctx.flags = Flags.resolve(true)
		playArena(profile, ctx, if name == "rich" then 1312 else 2204)
		playAuction(profile, ctx)
	end
	if not on then
		for _, id in Ftue.NEWS do
			profile.ftue.seen[id] = Ftue.unlocked(profile, id) or nil
		end
	end
	return {
		profile = profile,
		-- "new", "midgame", "buyer" and "live-..." are what players have at launch.
		flags = Flags.resolve(name == "everything" or name == "rich" or on == "at"),
		passes = if name == "everything"
			then { PASS_VIP = true, PASS_GEAR_BAG = true }
			elseif name == "buyer" then { PASS_COMBO_SOUND = true }
			else {},
		now = now,
		celebration = if name == "everything" then { fromName = "MoonRunner", endsAt = now + 862 } else nil,
	}
end

return States
