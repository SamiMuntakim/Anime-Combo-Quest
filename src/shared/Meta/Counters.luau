--!strict
-- The one place player activity is counted. Quests, achievements, events and
-- the season pass keep no progress of their own: they read these buckets and
-- store only what was claimed.

local Calendar = require("./Calendar")
local Types = require("./Types")

type Profile = Types.Profile
type Bucket = Types.Bucket

export type CounterId =
	"BATTLES_WON"
	| "CHASES_TRIGGERED"
	| "MAX_COMBO_REACHED"
	| "UNITS_LEVELED"
	| "UNITS_AWAKENED"
	| "UPGRADES_DONE" -- any level, awakening, used copy or gear upgrade
	| "SUMMONS_PERFORMED"
	| "WAVES_CLEARED"
	| "BEST_WAVE"
	| "GEAR_UPGRADED"
	| "TEAM_TESTED"
	| "STORY_CLEARED"
	| "STARS_EARNED"
	| "UNITS_OWNED"
	| "NON_CHAIN_WINS"
	| "DAYS_PLAYED"
	| "GOLD_SPENT"
	| "PETS_FOUND" -- different kinds
	| "ARENA_WON"
	| "REPEAT_WINS" -- of a stage or wave won before
	| "FIGHTS_LOST" -- story, waves and event stages
	| "RAIDS_WON"
	| "RAIDS_TOGETHER" -- won with at least one other player
	| "TRIALS_SOLVED" -- different Combo Trials
	| "TRIAL_WINS" -- also of one solved before
	| "MARGINS_WON" -- runs of The Margins, won to the end
	| "HERO_STORIES" -- different Hero Stories won to the end
	-- Story, waves and event stages only:
	| "FLAWLESS_WINS" -- nobody knocked out
	| "QUICK_WINS" -- within QUICK_ROUNDS
	| "BIG_COMBO_WINS" -- with a combo of BIG_COMBO hits
	| "BOSS_WINS" -- of a stage with a boss
	| "EVENT_WINS" -- on the event road

export type Scope = "life" | "day" | "week" | "event" | "season"

-- Counters that keep the best value instead of adding up.
local MAX: { [string]: boolean } = { MAX_COMBO_REACHED = true, BEST_WAVE = true, UNITS_OWNED = true, PETS_FOUND = true }

local Counters = {
	QUICK_ROUNDS = 5,
	BIG_COMBO = 10,
}

Counters.MAX = table.freeze(MAX)

function Counters.bucket(key: string): Bucket
	return { key = key, values = {}, claimed = {} }
end

local function fresh(buckets: any, scope: string, key: string)
	if buckets[scope].key ~= key then
		buckets[scope] = Counters.bucket(key)
	end
end

-- Starts new day / week / event / season buckets when their period changed.
-- Actions calls this before every action, so handlers never see a stale bucket.
function Counters.roll(p: Profile, now: number, eventId: string, seasonId: string)
	fresh(p.counters, "day", `d{Calendar.day(now)}`)
	fresh(p.counters, "week", `w{Calendar.week(now)}`)
	fresh(p.counters, "event", eventId)
	fresh(p.counters, "season", seasonId)
end

-- For MAX counters `amount` is the value reached.
function Counters.add(p: Profile, id: CounterId, amount: number?)
	local n = amount or 1
	for _, bucket in p.counters :: any do
		local before = bucket.values[id] or 0
		bucket.values[id] = if MAX[id] then math.max(before, n) else before + n
	end
end

function Counters.get(p: Profile, scope: Scope, id: CounterId): number
	return (p.counters :: any)[scope].values[id] or 0
end

return table.freeze(Counters)
