--!strict
-- Token buckets for remote requests. Pure: the caller passes the time.

export type Rule = { rate: number, burst: number } -- tokens per second, and the most that can pile up
type Bucket = { tokens: number, at: number }
export type Limiter = { [string]: Bucket } -- one per player, keyed by rule name

local RateLimiter = {}

function RateLimiter.new(): Limiter
	return {}
end

local function fill(limiter: Limiter, key: string, rule: Rule, now: number): Bucket
	local bucket = limiter[key]
	if not bucket then
		bucket = { tokens = rule.burst, at = now }
		limiter[key] = bucket
	end
	bucket.tokens = math.min(rule.burst, bucket.tokens + math.max(0, now - bucket.at) * rule.rate)
	bucket.at = now
	return bucket
end

-- Uses one token if there is one.
function RateLimiter.take(limiter: Limiter, key: string, rule: Rule, now: number): boolean
	local bucket = fill(limiter, key, rule, now)
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- One of each, or neither.
function RateLimiter.takeBoth(
	limiter: Limiter,
	key: string,
	rule: Rule,
	otherKey: string,
	otherRule: Rule,
	now: number
): boolean
	local one, other = fill(limiter, key, rule, now), fill(limiter, otherKey, otherRule, now)
	if one.tokens < 1 or other.tokens < 1 then
		return false
	end
	one.tokens -= 1
	other.tokens -= 1
	return true
end

return table.freeze(RateLimiter)
