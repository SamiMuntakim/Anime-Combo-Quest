--!strict
-- The saved player profile: defaults, filling in missing fields, migrations.

local Arena = require("./State/Arena")
local Auction = require("./State/Auction")
local Codex = require("./State/Codex")
local Counters = require("./Counters")
local Guild = require("./State/Guild")
local HeroStories = require("./State/HeroStories")
local Hub = require("./State/Hub")
local Margins = require("./State/Margins")
local Pets = require("./State/Pets")
local Raid = require("./State/Raid")
local Table = require("./Table")
local Trials = require("./State/Trials")
local Types = require("./Types")

type Profile = Types.Profile

local ProfileModule = {}

ProfileModule.SCHEMA_VERSION = 3

-- The free starter team (PRD D-03), handed over by the prologue and never by a
-- "lucky" scripted pull. Every move of Tidebreaker starts a chain with all four. The first
-- one also stands for the player in town; slots 1 and 3 are the front row.
ProfileModule.STARTERS = table.freeze({
	"orange_fox_ninja",
	"crimson_crow",
	"tidebreaker",
	"lightning_avenger",
}) :: { string }

function ProfileModule.new(now: number): Profile
	return {
		schemaVersion = ProfileModule.SCHEMA_VERSION,
		createdAt = now,
		wallet = {
			GOLD = 0,
			FREE_GEMS = 0,
			PAID_GEMS = 0,
			SUMMON_POINTS = 0,
			UNIT_XP = 0,
			AWAKEN_MAT = 0,
			GEAR_ORE = 0,
		},
		roster = {},
		copies = {},
		gear = {},
		gearSeen = { WEAPON = now, CHARM = now },
		cosmetics = {},
		equipped = {},
		teams = {
			active = 1,
			presets = {
				{ name = "Team 1", slots = { "", "", "", "" } },
				{ name = "Team 2", slots = { "", "", "", "" } },
				{ name = "Team 3", slots = { "", "", "", "" } },
			},
			showcase = "",
		},
		story = { stars = {}, chests = {}, scene = 0, dry = {}, goal = {} },
		waves = { best = 0, checkpoint = 0, run = 0, revives = 0, lost = 0, tries = 0, claimed = {} },
		pity = {},
		counters = {
			life = Counters.bucket("life"),
			day = Counters.bucket(""),
			week = Counters.bucket(""),
			event = Counters.bucket(""),
			season = Counters.bucket(""),
		},
		checkIn = { days = 0, lastDay = -1, claimed = {} },
		codes = {},
		event = { id = "", tokens = 0, bought = {} },
		season = { id = "", xp = 0, premium = false, free = {}, paid = {} },
		commerce = {
			receipts = {},
			xpHelper = {},
			inbox = {},
			vouchers = {},
			wishlist = {},
			perks = {},
			bought = {},
			robuxGems = false,
			gemDebt = {},
			vipDay = -1,
			revives = 0,
		},
		pets = Pets.new(),
		arena = Arena.new(),
		raid = Raid.new(),
		guild = Guild.new(),
		auction = Auction.new(),
		hub = Hub.new(),
		trials = Trials.new(),
		heroStories = HeroStories.new(),
		codex = Codex.new(),
		margins = Margins.new(),
		settings = {
			music = 0.6,
			sfx = 0.8,
			impact = 0.8,
			vfxQuality = "HIGH",
			battleSpeed = "1",
			reducedMotion = false,
			autoBattle = true,
			skipSummonReveal = false,
			refuseGifts = false,
			storyScenes = true,
			teamCutscene = true,
		},
		ftue = { step = "PROLOGUE", skipped = false, seen = {} },
	}
end

-- MIGRATIONS[n] turns a version n profile into version n + 1. Never edit one
-- that has shipped.
local MIGRATIONS: { [number]: (data: any) -> () } = {}

-- Gear sets are gone: a piece becomes plain gear with the same numbers, wherever it is
-- (bag, inbox, auction). So are four raid bosses and the titles for beating them.
MIGRATIONS[1] = function(data: any)
	local CHARMS = { kite = "hp", snail = "def", tea = "hp", bird = "hp", snow = "hp", pepper = "def", drum = "def" }
	local function plain(id: string): string
		local slot, set, quality = string.match(id, "^(%a+)_(%a+)_(%a+)$")
		if not set or not CHARMS[set] or (quality ~= "masterwork" and quality ~= "astral") then
			return id
		end
		return if slot == "weapon" then `weapon_{quality}` else `charm_{CHARMS[set]}_{quality}`
	end
	local function walk(node: any)
		for key, value in node do
			if type(value) == "table" then
				walk(value)
			elseif type(value) == "string" then
				node[key] = plain(value)
			end
		end
	end
	walk(data)
	for _, boss in { "brrr", "fairshare", "lullaby", "boomerang" } do
		local title = `title_raid_{boss}`
		if data.cosmetics then
			data.cosmetics[title] = nil
		end
		for slot, worn in data.equipped or {} do
			if worn == title then
				data.equipped[slot] = nil
			end
		end
	end
end

-- Heroes took the place of the last three raid bosses; their titles went with them.
MIGRATIONS[2] = function(data: any)
	for _, boss in { "basalt", "wildroot", "redmoon" } do
		local title = `title_raid_{boss}`
		if data.cosmetics then
			data.cosmetics[title] = nil
		end
		for slot, worn in data.equipped or {} do
			if worn == title then
				data.equipped[slot] = nil
			end
		end
	end
end

local function fill(data: any, defaults: any)
	for key, value in defaults do
		if data[key] == nil then
			data[key] = Table.clone(value)
		elseif type(value) == "table" and type(data[key]) == "table" and #value == 0 then
			fill(data[key], value)
		end
	end
end

-- Features open at a stage (Domains/Ftue), and a release may move that stage. Whoever has
-- used one keeps it: it counts as visited, and what was visited stays open.
local function keepOpen(p: Profile)
	local auction = p.auction
	local used: { [string]: boolean } = {
		ARENA = p.arena.season > 0,
		PETS = p.pets.den.since >= 0,
		RAIDS = #p.raid.paid > 0 or (p.counters.life.values.RAIDS_WON or 0) > 0,
		GUILDS = p.guild.id ~= "",
		SEASON = p.season.premium or next(p.season.free) ~= nil or next(p.season.paid) ~= nil,
		AUCTION = next(auction.escrow) ~= nil
			or auction.order ~= nil
			or auction.today.listed + auction.today.bought > 0,
		HERO_STORIES = next(p.heroStories.won) ~= nil,
		MARGINS = p.margins.runs > 0,
		CODEX = next(p.codex.claimed) ~= nil,
	}
	for trialId in p.trials.solved do
		local set = string.match(trialId, "^t(%d+)%-")
		if set then
			used.TRIALS = true
			used[`TRIALS_{set}`] = true
		end
	end
	for stageId in p.story.stars do
		used.HARD_MODE = used.HARD_MODE or string.sub(stageId, 1, 1) == "h"
	end
	for feature, was in used do
		if was then
			p.ftue.seen[feature] = true
		end
	end
end

-- Brings loaded data up to date in place. Fails on data from a newer version,
-- so an old server can't damage it.
function ProfileModule.upgrade(data: any, now: number): Profile
	if data.schemaVersion == nil then
		data.schemaVersion = ProfileModule.SCHEMA_VERSION
	end
	assert(data.schemaVersion <= ProfileModule.SCHEMA_VERSION, "profile is from a newer version")
	while data.schemaVersion < ProfileModule.SCHEMA_VERSION do
		MIGRATIONS[data.schemaVersion](data)
		data.schemaVersion += 1
	end
	fill(data, ProfileModule.new(now))
	for _, unit in data.roster do
		unit.grade = unit.grade or 0
	end
	keepOpen(data)
	return data
end

return table.freeze(ProfileModule)
