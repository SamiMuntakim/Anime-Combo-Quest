--!strict
-- What quests and event quests share: reading progress from a counter bucket,
-- and turning many claims into one grant.

local Counters = require("./Counters")
local Ledger = require("./Ledger")
local Types = require("./Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Reward = Types.Reward

export type TaskView = {
	id: string,
	text: string,
	progress: number, -- never above target
	target: number,
	claimed: boolean,
	ready: boolean, -- finished and waiting to be claimed
	reward: Reward,
	counter: Counters.CounterId?, -- what it counts, so the UI can point at where to do it
}

export type Buckets = { life: Types.Bucket, day: Types.Bucket, week: Types.Bucket, event: Types.Bucket }

local Tasks = {}

-- The buckets as they are at ctx.now. The client may draw a profile from before
-- midnight, so a bucket from an older period counts as empty. Doesn't change p.
function Tasks.buckets(p: Profile, ctx: Ctx, eventId: string?): Buckets
	local copy: any = { counters = table.clone(p.counters :: any) }
	Counters.roll(copy, ctx.now, eventId or p.counters.event.key, p.counters.season.key)
	return copy.counters
end

function Tasks.view(
	bucket: Types.Bucket,
	id: string,
	text: string,
	progress: number,
	target: number,
	reward: Reward,
	counter: Counters.CounterId?
): TaskView
	local claimed = bucket.claimed[id] == true
	return {
		id = id,
		text = text,
		progress = if claimed then target else math.min(progress, target),
		target = target,
		claimed = claimed,
		ready = not claimed and progress >= target,
		reward = reward,
		counter = counter,
	}
end

function Tasks.merge(rewards: { Reward }): Reward
	local out = { resources = {}, gear = {}, units = {}, pets = {}, cosmetics = {}, eventTokens = 0, seasonXp = 0 }
	for _, reward in rewards do
		for resource, amount in reward.resources or {} do
			out.resources[resource] = (out.resources[resource] or 0) + amount
		end
		for _, key in { "gear", "units", "pets", "cosmetics" } do
			for _, item in (reward :: any)[key] or {} do
				table.insert((out :: any)[key], item)
			end
		end
		out.eventTokens += reward.eventTokens or 0
		out.seasonXp += reward.seasonXp or 0
	end
	return out :: any
end

-- Sends rewards to the inbox as one item. With `stack` they join the item with
-- that name if it is still there, so a pile never grows.
function Tasks.mail(p: Profile, ctx: Ctx, title: string, body: string, rewards: { Reward }, stack: string?)
	local all = table.clone(rewards)
	if stack then
		for i, item in p.commerce.inbox do
			if item.stack == stack then
				table.insert(all, 1, item.reward :: Reward)
				table.remove(p.commerce.inbox, i)
				break
			end
		end
	end
	local item: Types.InboxItem = {
		id = ctx.newId(),
		kind = "SYSTEM",
		title = title,
		body = body,
		reward = Tasks.merge(all),
		stack = stack,
		at = ctx.now,
	}
	table.insert(p.commerce.inbox, item)
end

export type Claim = { bucket: Types.Bucket, view: TaskView }

-- Marks finished tasks as claimed and pays them together.
function Tasks.claim(p: Profile, ctx: Ctx, claims: { Claim }, source: string): Types.Result
	local ids, rewards = {}, {}
	for _, claim in claims do
		claim.bucket.claimed[claim.view.id] = true
		table.insert(ids, claim.view.id)
		table.insert(rewards, claim.view.reward)
		table.insert(ctx.log, { name = "quest_claimed", fields = { quest = claim.view.id, source = source } })
	end
	return { ok = true, data = { claimed = ids, granted = Ledger.grant(p, ctx, Tasks.merge(rewards), source) } }
end

-- Claims the one task with this id.
function Tasks.claimOne(p: Profile, ctx: Ctx, all: { Claim }, id: string, source: string): Types.Result
	for _, claim in all do
		if claim.view.id == id then
			if claim.view.claimed then
				return { ok = false, err = "ALREADY_CLAIMED" }
			elseif not claim.view.ready then
				return { ok = false, err = "NOT_FINISHED" }
			end
			return Tasks.claim(p, ctx, { claim }, source)
		end
	end
	return { ok = false, err = "UNKNOWN_QUEST" }
end

return table.freeze(Tasks)
