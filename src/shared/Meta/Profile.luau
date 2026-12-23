--!strict
-- The saved player profile: defaults, filling in missing fields, migrations.

local Arena = require("./State/Arena")
local Auction = require("./State/Auction")
local Counters = require("./Counters")
local HeroStories = require("./State/HeroStories")
local Hub = require("./State/Hub")
local Pets = require("./State/Pets")
local Raid = require("./State/Raid")
local Table = require("./Table")
local Trials = require("./State/Trials")
local Types = require("./Types")

type Profile = Types.Profile

local ProfileModule = {}

ProfileModule.SCHEMA_VERSION = 1

-- The free starter team (PRD D-03), handed over by the prologue and never by a
-- "lucky" scripted pull. In the order that opens with the longest chain.
ProfileModule.STARTERS = table.freeze({ "iron_monk", "gale_ronin", "venom_shade", "lotus_sage" }) :: { string }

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
		story = { stars = {}, chests = {}, scene = 0 },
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
		auction = Auction.new(),
		hub = Hub.new(),
		trials = Trials.new(),
		heroStories = HeroStories.new(),
		settings = {
			music = 0.6,
			sfx = 0.8,
			impact = 0.8,
			vfxQuality = "HIGH",
			reducedMotion = false,
			autoBattle = true,
			skipSummonReveal = false,
			refuseGifts = false,
			storyScenes = true,
		},
		ftue = { step = "PROLOGUE", skipped = false, seen = {} },
	}
end

-- MIGRATIONS[n] turns a version n profile into version n + 1. Never edit one
-- that has shipped.
local MIGRATIONS: { [number]: (data: any) -> () } = {}

local function fill(data: any, defaults: any)
	for key, value in defaults do
		if data[key] == nil then
			data[key] = Table.clone(value)
		elseif type(value) == "table" and type(data[key]) == "table" and #value == 0 then
			fill(data[key], value)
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
	return data
end

return table.freeze(ProfileModule)
