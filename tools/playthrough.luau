--!strict
-- Plays the whole game as one save, with the real client against the real server:
-- a new player follows the guide, then the story to the credits, with a look at
-- every mode and every button on the way. The bot is tests/lib/Playthrough; the
-- short version of this is tests/client/playthrough.spec.
--
--   lune run tools/playthrough [option=value ...]
--
-- flags   studio (default): everything on. live: what a public server has
-- to      the last stage of the story: to=s3-10. Default: all ten chapters
-- from    a file written by `saves`: goes on from there
-- saves   a folder to write the save to after every chapter
-- do      what to do, default all: do=story,modes,crawl,leaks
--           story  the prologue, the guide and the story
--           modes  one of everything, after chapters 2, 4, 6, 8 and 10
--           crawl  every button there is, on a copy of the save, at the same places
--           leaks  every screen opened and closed twelve times, there too
-- taps    the most taps of one crawl, default 700
-- device  desktop (default), phone or tablet
-- say     1 prints every tap of a crawl
--
-- Where grinding would be pointless the save gets resources while the player is
-- away (Playthrough.gift): at the start of each chapter from the 2nd on and after a
-- defeat. They are spent with the real buttons, and nothing else is given.
-- Ends with an error if it found a problem.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Calendar = require("../src/shared/Meta/Calendar")
local FakeServer = require("../tests/lib/FakeServer")
local Playthrough = require("../tests/lib/Playthrough")
local StageData = require("../src/shared/Data/Stages")

local opts: { [string]: string } = {}
for _, arg in process.args do
	local key, value = string.match(arg, "^(%w+)=(.*)$")
	if key then
		opts[key] = value :: string
	else
		opts.flags = arg
	end
end
local studio = opts.flags ~= "live"
local wants = {}
for part in string.gmatch(opts["do"] or "story,modes,crawl,leaks", "%a+") do
	wants[part] = true
end

local RICH = { GOLD = 3_000_000, UNIT_XP = 3_000_000, AWAKEN_MAT = 20_000, GEAR_ORE = 5_000, FREE_GEMS = 3_000 }
-- An event and a season are on, so that a first Studio session at another date sees less.
local START = Calendar.utc(2027, 4, 1)
local STOPS = { [2] = true, [4] = true, [6] = true, [8] = true, [10] = true }
local KINDS = { "battle", "scene", "double", "back" }

local began = os.clock()
local function log(text: string)
	if opts.say or string.sub(text, 1, 7) ~= "    tap" then
		print(string.format("%5.0fs %s", os.clock() - began, text))
	end
end

local cloud: any = nil
local now = START
if opts.from then
	local file = serde.decode("json", fs.readFile(opts.from))
	cloud, now = FakeServer.cloud(), file.now
	cloud.stores = file.stores
end
local found = 0
local function start(from: any, at: number): Playthrough.Bot
	local bot = Playthrough.new({ studio = studio, now = at, cloud = from, device = opts.device, log = log })
	bot.link.frame = 0.1
	return bot
end
local bot = start(cloud, now)

local function chapterOf(stageId: string): number
	return (StageData.get(stageId) :: any).chapter
end

-- Everything that leaves the save in a state of its own.
local function crawl()
	bot:leave()
	local copy = start(bot.link:copyCloud(), bot.link:now())
	copy.where = "crawl"
	copy:join()
	local ok, err = pcall(function()
		copy:crawl(function()
			copy:home()
		end, { depth = 4, same = 1, most = tonumber(opts.taps) or 700 })
	end)
	if not ok then
		copy:problem(`the crawl broke off: {err}`)
	end
	log(`crawled: {copy:show(copy.stats)}`)
	found += #copy:problems()
	bot:join()
end

local function leaks()
	for _, button in
		{
			"Main.Team",
			"Main.Units",
			"Main.Summon",
			"Main.Shop",
			"Main.Play",
			"Small.Quests",
			"Small.CheckIn",
			"Small.Inbox",
			"Small.Leaders",
			"Small.Settings",
			"Modes.Event",
			"Modes.Season",
			"Modes.Modes",
			"Modes.Pets",
			"Modes.Auction",
			"Player.OpenProfile",
		}
	do
		bot:home()
		if bot:has(button) then
			bot:revisit(button, 12)
		end
	end
	log("visited every screen again and again")
end

local function stop()
	if wants.modes then
		local ok, err = pcall(function()
			log(`modes: {table.concat(bot:modes(2), ", ")}`)
			if studio then -- products have no Roblox ids yet, so only Studio can sell
				bot:buy("GEMS")
				bot:buy("HELPERS", true)
				bot:buy("BUNDLES", true)
			end
		end)
		if not ok then
			bot:problem(tostring(err))
			bot:rejoin("after getting stuck")
		end
	end
	if wants.crawl then
		crawl()
	end
	if wants.leaks then
		leaks()
	end
end

local function save(chapter: number)
	if not opts.saves then
		return
	elseif not fs.isDir(opts.saves) then
		fs.writeDir(opts.saves)
	end
	bot:leave()
	local file = { now = bot.link:now(), stores = bot.link.cloud.stores }
	fs.writeFile(`{opts.saves}/chapter{chapter}.json`, serde.encode("json", file))
	bot:join()
end

local function grow()
	bot:gift(RICH)
	bot:grow()
end

local function story()
	if bot:nextStage() == "s1-01" and bot:screen() == "Battle" then
		bot.where = "prologue"
		bot:fight({ read = true })
		bot:doubleTap("Results.Buttons.Go")
		bot:check()
		bot:tour(function(step)
			log(`the guide says {step}`)
		end)
		log("the guide is done")
		bot:rejoin("the first evening", 86400)
		bot:collect()
	end
	bot:story({
		to = opts.to,
		read = function(id)
			local index = (StageData.get(id) :: any).index
			return index == 1 or index == 10
		end,
		awkward = function(id)
			local index = (StageData.get(id) :: any).index
			return if index % 2 == 0 then KINDS[(index // 2 + chapterOf(id)) % 4 + 1] else nil
		end,
		won = function(id)
			if (StageData.get(id) :: any).index ~= 10 then
				return
			end
			local chapter = chapterOf(id)
			log(`chapter {chapter} is won`)
			bot:home()
			bot:rejoin("sleeps", 86400)
			bot:collect()
			grow()
			bot:summon(chapter % 2 == 1)
			if chapter % 2 == 1 then
				bot:rejoin("right after paying for a summon")
			end
			if STOPS[chapter] then
				stop()
			end
			save(chapter)
		end,
		lost = grow,
	})
end

bot:join()
local ok, err = pcall(function()
	if wants.story then
		story()
	else
		stop()
	end
	bot:check()
	bot:leave()
end)
if not ok then
	bot:problem(tostring(err))
end
found += #bot:problems()
log(bot:show(bot.stats))
log(`{found} problems`)
process.exit(if found == 0 then 0 else 1)
