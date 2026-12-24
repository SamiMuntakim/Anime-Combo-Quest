--!strict
-- The townsfolk of the plaza: who lives there by now, what they have to say, and the
-- errands they give. Texts are in Data/Townsfolk. Clients play the talks and tell us;
-- nothing is paid for listening. Errands read the counters like every other quest, and
-- battles that have to be of a certain kind are counted by Meta/Errands.

local Counters = require("../Counters")
local Data = require("../../Data/Townsfolk")
local StageData = require("../../Data/Stages")
local Tasks = require("../Tasks")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

export type ErrandView = {
	errand: Data.Errand,
	taken: boolean, -- it counts from then on
	task: Tasks.TaskView, -- `ready` only once it is taken
}

export type Neighbor = {
	person: Data.Person,
	here: boolean, -- false while they are away for a while
	talk: Data.Talk?, -- the next one they haven't told yet
	errand: ErrandView?, -- the one to take or finish now
	waitsFor: string?, -- the stage that opens the next errand, if there is none now
	finished: boolean, -- every errand is done
}

local Town = {}

local function fail(code: string): Result
	return { ok = false, err = code }
end

local function won(p: Profile, stageId: string): boolean
	return (p.story.stars[stageId] or 0) > 0
end

function Town.isOpen(ctx: Ctx): boolean
	return ctx.flags.TOWN == true
end

-- Whether they have moved in.
function Town.livesHere(p: Profile, person: Data.Person): boolean
	return won(p, person.after)
end

function Town.isHere(p: Profile, person: Data.Person): boolean
	local away = person.away
	local gone = away ~= nil and won(p, away.from) and not won(p, away.to)
	return Town.livesHere(p, person) and not gone
end

-- Whether a world is saved: its last boss is beaten.
function Town.saved(p: Profile, chapterId: number): boolean
	local stages = StageData.chapters[chapterId].stages
	return won(p, stages[#stages])
end

-- How many worlds are saved.
function Town.count(p: Profile): number
	local count = 0
	for id in StageData.chapters do
		count += if Town.saved(p, id) then 1 else 0
	end
	return count
end

-- How many Links the team holds. The sixth is lost and made again in chapter 7
-- (docs/01-gameplay/story-bible.md, Continuity).
function Town.links(p: Profile): number
	local count = Town.count(p)
	return if count == 6 then 5 else count
end

local function nextTalk(p: Profile, person: Data.Person): Data.Talk?
	local heard = p.hub.heard[person.id] or 0
	for _, talk in person.talks do
		if talk.mark > heard and won(p, talk.after) then
			return talk
		end
	end
	return nil
end

function Town.isDone(p: Profile, errandId: string): boolean
	return p.counters.life.claimed[errandId] == true
end

-- The first errand of theirs that isn't done. One whose feature is switched off is
-- passed over, so that it never blocks the ones after it.
local function current(p: Profile, ctx: Ctx, person: Data.Person): Data.Errand?
	for _, errand in person.errands do
		if not Town.isDone(p, errand.id) and (not errand.flag or ctx.flags[errand.flag]) then
			return errand
		end
	end
	return nil
end

local function progress(p: Profile, errand: Data.Errand): number
	local goal, taken = errand.goal, p.hub.errands[errand.id]
	if not taken then
		return 0
	elseif goal.win then
		return taken.done
	elseif goal.best then
		return Counters.get(p, "life", goal.best)
	end
	return math.max(0, Counters.get(p, "life", goal.count :: any) - taken.from)
end

local function view(p: Profile, errand: Data.Errand): ErrandView
	return {
		errand = errand,
		taken = p.hub.errands[errand.id] ~= nil,
		task = Tasks.view(
			p.counters.life,
			errand.id,
			errand.text,
			progress(p, errand),
			errand.goal.target,
			errand.reward,
			errand.goal.count or errand.goal.best
		),
	}
end

-- One person, as the plaza and the quest list draw them. Pure.
function Town.neighbor(p: Profile, ctx: Ctx, person: Data.Person): Neighbor
	local errand = current(p, ctx, person)
	local open = errand ~= nil and won(p, errand.after)
	return {
		person = person,
		here = Town.isHere(p, person),
		talk = nextTalk(p, person),
		errand = if errand and open then view(p, errand) else nil,
		waitsFor = if errand and not open then errand.after else nil,
		finished = errand == nil,
	}
end

-- Everybody who has moved in, in that order. Empty while the feature is off.
function Town.view(p: Profile, ctx: Ctx): { Neighbor }
	local out: { Neighbor } = {}
	if Town.isOpen(ctx) then
		for _, id in Data.order do
			local person = Data.byId[id]
			if Town.livesHere(p, person) then
				table.insert(out, Town.neighbor(p, ctx, person))
			end
		end
	end
	return out
end

-- Whether a reward is waiting with somebody who is in town.
function Town.ready(p: Profile, ctx: Ctx): boolean
	for _, neighbor in Town.view(p, ctx) do
		if neighbor.here and neighbor.errand and neighbor.errand.task.ready then
			return true
		end
	end
	return false
end

-- The person's errand of this id if it is the one they have now and they are in town.
local function find(p: Profile, ctx: Ctx, errandId: string): (ErrandView?, string)
	local errand = Data.errands[errandId]
	if not Town.isOpen(ctx) then
		return nil, "FEATURE_OFF"
	elseif not errand then
		return nil, "UNKNOWN_QUEST"
	elseif Town.isDone(p, errandId) then
		return nil, "ALREADY_CLAIMED"
	end
	local person = Data.byId[errand.person]
	local neighbor = Town.neighbor(p, ctx, person)
	if not neighbor.here or not neighbor.errand or neighbor.errand.errand ~= errand then
		return nil, "STAGE_LOCKED"
	end
	return neighbor.errand, ""
end

Town.actions = {
	-- `mark` names the talk, so a message that arrives twice doesn't skip the next one.
	hear = {
		args = { person = "string", mark = "number" },
		run = function(p: Profile, ctx: Ctx, args: any): Result
			local person = Data.byId[args.person]
			if not Town.isOpen(ctx) then
				return fail("FEATURE_OFF")
			elseif not person or not Town.isHere(p, person) then
				return fail("STAGE_LOCKED")
			end
			local talk = nextTalk(p, person)
			if not talk or talk.mark ~= args.mark then
				return fail("UNKNOWN_SCENE")
			end
			p.hub.heard[person.id] = talk.mark
			table.insert(ctx.log, { name = "town_talk", fields = { person = person.id, after = talk.after } })
			return { ok = true, data = {} }
		end,
	},
	take = {
		args = { errand = "string" },
		run = function(p: Profile, ctx: Ctx, args: any): Result
			local found, err = find(p, ctx, args.errand)
			if not found then
				return fail(err)
			end
			if not found.taken then -- twice is fine, and starts nothing over
				local count = found.errand.goal.count
				p.hub.errands[args.errand] = { from = if count then Counters.get(p, "life", count) else 0, done = 0 }
				table.insert(ctx.log, { name = "errand_taken", fields = { errand = args.errand } :: any })
			end
			return { ok = true, data = {} }
		end,
	},
	finish = {
		args = { errand = "string" },
		run = function(p: Profile, ctx: Ctx, args: any): Result
			local found, err = find(p, ctx, args.errand)
			if not found then
				return fail(err)
			end
			local claim: Tasks.Claim = { bucket = p.counters.life, view = found.task }
			local result = Tasks.claimOne(p, ctx, { claim }, args.errand, "errand")
			if result.ok then
				p.hub.errands[args.errand] = nil
			end
			return result
		end,
	},
} :: { [string]: Types.Action }

return Town
