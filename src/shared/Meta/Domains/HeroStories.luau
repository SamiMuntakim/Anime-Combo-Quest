--!strict
-- Hero Stories: which episode can be played, starting one, and paying once for each
-- that is won. The stories are in Data/HeroStories, the battle in Content/StoryFight.
-- `begin` and `settle` are called by HeroStoryService with the server's own replay,
-- never with what the client says.
--
-- The team is lent, as in Combo Trials, so these battles count for nothing else: no
-- wins, chases or combo records.

local Counters = require("../Counters")
local Data = require("../../Data/HeroStories")
local Ftue = require("./Ftue")
local Ledger = require("../Ledger")
local StoryFight = require("../../Content/StoryFight")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

-- What the Battle screen may want to show next to the fight.
export type Mode = {
	kind: "HERO_STORY",
	hero: string,
	episode: number,
	skins: { [string]: string }, -- battle unit id -> the skin the player's own unit wears
}

local HeroStories = {}

local function fail(code: string): Result
	return { ok = false, err = code }
end

function HeroStories.isOpen(p: Profile, ctx: Ctx): boolean
	return ctx.flags.HERO_STORIES == true and Ftue.unlocked(p, "HERO_STORIES")
end

-- Episodes won of one story.
function HeroStories.won(p: Profile, hero: string): number
	return p.heroStories.won[hero] or 0
end

-- Stories won to the end.
function HeroStories.finished(p: Profile): number
	local n = 0
	for _, hero in Data.order do
		n += if HeroStories.won(p, hero) >= Data.EPISODES then 1 else 0
	end
	return n
end

-- Why an episode can't be played yet: "EPISODE_LOCKED" after the one before it,
-- "EPISODE_NEEDS_HERO" for everything past the first. Nil if it can.
function HeroStories.blocked(p: Profile, episode: Data.Episode): string?
	if episode.index > 1 and not p.roster[episode.hero] then
		return "EPISODE_NEEDS_HERO"
	elseif episode.index > HeroStories.won(p, episode.hero) + 1 then
		return "EPISODE_LOCKED"
	end
	return nil
end

-- The episode to play next in a story: the first that isn't won, if it can be played.
function HeroStories.next(p: Profile, hero: string): Data.Episode?
	local episode = Data.byId[hero].episodes[HeroStories.won(p, hero) + 1]
	return if episode and not HeroStories.blocked(p, episode) then episode else nil
end

-- "hero-gale_ronin-2"
function HeroStories.stageId(episode: Data.Episode): string
	return `hero-{episode.hero}-{episode.index}`
end

function HeroStories.find(stageId: string): Data.Episode?
	local hero, index = string.match(stageId, "^hero%-([%l_]+)%-(%d)$")
	local story = if hero then Data.byId[hero] else nil
	return if story then story.episodes[tonumber(index) :: number] else nil
end

local function begin(p: Profile, ctx: Ctx, args: any): Result
	if not ctx.flags.HERO_STORIES then
		return fail("FEATURE_OFF")
	elseif not Ftue.unlocked(p, "HERO_STORIES") then
		return fail("STORIES_LOCKED")
	end
	local episode = HeroStories.find(args.stageId)
	if not episode then
		return fail("BAD_ARGS")
	end
	local why = HeroStories.blocked(p, episode)
	if why then
		return fail(why)
	end
	local ticket = StoryFight.ticket(episode, args.seed)
	local skins: { [string]: string } = {}
	for i, unitId in episode.team do
		local own = p.roster[unitId]
		if own and own.skin then
			skins["A" .. i] = own.skin
		end
	end
	ticket.battleId = args.battleId
	ticket.stageId = args.stageId
	ticket.mode = { kind = "HERO_STORY", hero = episode.hero, episode = episode.index, skins = skins } :: Mode
	table.insert(ctx.log, { name = "hero_story_start", fields = { hero = episode.hero, episode = episode.index } })
	return { ok = true, data = ticket }
end

-- A battle that was started is paid even if the mode was switched off since.
local function settle(p: Profile, ctx: Ctx, args: any): Result
	local episode = HeroStories.find(args.stageId)
	if not episode then
		return fail("BAD_ARGS")
	end
	local first = args.won and episode.index == HeroStories.won(p, episode.hero) + 1
	local granted = nil
	if first then
		p.heroStories.won[episode.hero] = episode.index
		if episode.index == Data.EPISODES then
			Counters.add(p, "HERO_STORIES")
		end
		granted = Ledger.grant(p, ctx, episode.reward, "hero_story")
	end
	table.insert(ctx.log, {
		name = "hero_story_result",
		fields = { hero = episode.hero, episode = episode.index, won = args.won },
	})
	return {
		ok = true,
		data = {
			stageId = args.stageId,
			hero = episode.hero,
			episode = episode.index,
			first = first,
			finished = first and episode.index == Data.EPISODES,
			granted = granted,
		},
	}
end

local actions: { [string]: Types.Action } = {
	begin = {
		args = { stageId = "string", battleId = "string", seed = "number" },
		internal = true,
		run = begin,
	},
	settle = {
		args = { stageId = "string", won = "boolean" },
		internal = true,
		run = settle,
	},
}

HeroStories.actions = actions

return HeroStories
