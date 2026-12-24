--!strict
-- The Codex: who the player has met and beaten, and what reading on pays. The pages
-- are in Data/Codex. `record` is called by whatever settles a battle, with the
-- server's own result, so nobody can claim to have met someone.

local Data = require("../../Data/Codex")
local Ftue = require("./Ftue")
local Ledger = require("../Ledger")
local Tasks = require("../Tasks")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

local FRESH = 12 -- pages marked as new at most

local Codex = {}

function Codex.isOpen(p: Profile, ctx: Ctx): boolean
	return ctx.flags.CODEX == true and Ftue.unlocked(p, "CODEX")
end

-- Battles won against somebody: every story stage once, and what was counted since.
-- Exact only up to what the page's secret needs.
function Codex.wins(p: Profile, id: string): number
	local entry = Data.byId[id]
	local n = p.codex.beaten[id] or 0
	for _, stageId in entry.stages do
		n += if (p.story.stars[stageId] or 0) > 0 then 1 else 0
	end
	return n
end

-- Whether the page isn't blank any more.
function Codex.met(p: Profile, id: string): boolean
	return p.codex.beaten[id] ~= nil or Codex.wins(p, id) > 0
end

export type Seen = { met: boolean, wins: number, facts: boolean, secret: boolean }

function Codex.seen(p: Profile, id: string): Seen
	local entry, wins = Data.byId[id], Codex.wins(p, id)
	return {
		met = Codex.met(p, id),
		wins = wins,
		facts = wins >= entry.facts,
		secret = wins >= entry.secret,
	}
end

-- Pages found and secrets opened in each world, by its number.
export type Tally = { pages: { number }, secrets: { number } }

function Codex.tally(p: Profile): Tally
	local out: Tally = { pages = {}, secrets = {} }
	for world, ids in Data.worlds do
		local pages, secrets = 0, 0
		for _, id in ids do
			local seen = Codex.seen(p, id)
			pages += if seen.met then 1 else 0
			secrets += if seen.secret then 1 else 0
		end
		out.pages[world], out.secrets[world] = pages, secrets
	end
	return out
end

-- Pages found in the ten worlds; the raids count for themselves.
function Codex.found(p: Profile): number
	local n = 0
	for world, pages in Codex.tally(p).pages do
		n += if world == Data.RAIDS then 0 else pages
	end
	return n
end

export type GoalView = Tasks.TaskView & { goal: Data.Goal }

-- Every goal this server has, in the order of Data/Codex.
function Codex.goals(p: Profile, ctx: Ctx): { GoalView }
	local tally = Codex.tally(p)
	local out: { GoalView } = {}
	local bucket: Types.Bucket = { key = "", values = {}, claimed = p.codex.claimed }
	for _, goal in Data.goals do
		if goal.flag and not ctx.flags[goal.flag] then
			continue
		end
		local counts = if goal.kind == "PAGES" then tally.pages else tally.secrets
		local progress = 0
		if goal.world then
			progress = counts[goal.world]
		else
			for world = 1, Data.RAIDS - 1 do
				progress += counts[world]
			end
		end
		local text = if goal.kind == "PAGES"
			then (if goal.world then "Meet everybody here" else `Find {goal.count} pages`)
			else (if goal.world then "Learn every secret here" else `Learn {goal.count} secrets`)
		local view: any = Tasks.view(bucket, goal.id, text, progress, goal.count, goal.reward)
		view.goal = goal
		table.insert(out, view)
	end
	return out
end

-- True if a goal is waiting to be collected.
function Codex.ready(p: Profile, ctx: Ctx): boolean
	if not Codex.isOpen(p, ctx) then
		return false
	end
	for _, view in Codex.goals(p, ctx) do
		if view.ready then
			return true
		end
	end
	return false
end

-- A battle against `enemies` (unit ids; any that have no page are skipped) is over.
-- Losing is a way to meet somebody, too. `inStory`: it is the first win of a story
-- stage. The stars remember that one, so it isn't counted here; call this before they
-- are given.
function Codex.record(p: Profile, enemies: { string }, won: boolean, inStory: boolean?)
	local codex = p.codex
	local open = Ftue.unlocked(p, "CODEX")
	local done: { [string]: boolean } = {}
	for _, id in enemies do
		local entry = Data.byId[id]
		if not entry or done[id] then
			continue
		end
		done[id] = true
		-- Before the book is open every page would be new.
		if open and not Codex.met(p, id) then
			table.insert(codex.fresh, id)
			if #codex.fresh > FRESH then
				table.remove(codex.fresh, 1)
			end
		end
		if inStory then
			if codex.beaten[id] == 0 then
				codex.beaten[id] = nil -- the stars say it from now on
			end
		else
			codex.beaten[id] = math.min((codex.beaten[id] or 0) + (if won then 1 else 0), entry.secret)
		end
	end
end

Codex.actions = {
	-- One goal, or everything that is ready.
	claim = {
		args = { goal = "string?" },
		run = function(p: Profile, ctx: Ctx, args: any): Result
			if not Codex.isOpen(p, ctx) then
				return { ok = false, err = if ctx.flags.CODEX then "CODEX_LOCKED" else "FEATURE_OFF" }
			end
			local rewards = {}
			local claimed = {}
			for _, view in Codex.goals(p, ctx) do
				if args.goal and view.id ~= args.goal then
					continue
				elseif view.ready then
					p.codex.claimed[view.id] = true
					table.insert(claimed, view.id)
					table.insert(rewards, view.reward)
					table.insert(ctx.log, { name = "codex_goal", fields = { goal = view.id } })
				elseif args.goal then
					return { ok = false, err = if view.claimed then "ALREADY_CLAIMED" else "NOT_FINISHED" }
				end
			end
			if #rewards == 0 then
				return { ok = false, err = if args.goal then "BAD_ARGS" else "NOT_FINISHED" }
			end
			return {
				ok = true,
				data = { claimed = claimed, granted = Ledger.grant(p, ctx, Tasks.merge(rewards), "codex") },
			}
		end,
	},
	-- The player had the book open: nothing in it is new any more. Pays nothing.
	looked = {
		args = {},
		run = function(p: Profile): Result
			table.clear(p.codex.fresh)
			return { ok = true, data = {} }
		end,
	},
} :: { [string]: Types.Action }

return Codex
