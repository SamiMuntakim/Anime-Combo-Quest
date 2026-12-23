--!strict
-- Seasonal events: stages, event quests and the fixed event shop. Tokens can
-- only be earned. After an event ends its stages close, but quests and the shop
-- stay open for the grace week, so nothing already earned is lost.

local Data = require("../../Data/Events")
local Economy = require("../../Data/Economy")
local Ledger = require("../Ledger")
local LiveOps = require("../LiveOps")
local Pets = require("./Pets")
local Tasks = require("../Tasks")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type EventDef = Data.EventDef

export type Stage = {
	id: string, -- "event-1" .. "event-5"
	index: number,
	name: string,
	tint: { number },
	enemies: { Data.Enemy },
	level: number, -- highest enemy level
	recommendedPower: number,
	boss: boolean,
	tokens: number, -- event tokens per win; already part of `reward`
	reward: Types.Reward, -- every win: a story win's pay plus the tokens
	firstClear: Types.Reward, -- on top, once per event
}

export type StageView = { stage: Stage, open: boolean, cleared: boolean }
export type ShopView = {
	item: Data.ShopItem,
	left: number, -- 0 when sold out for this player or already owned
	affordable: boolean,
}

export type View = {
	id: string,
	name: string,
	blurb: string,
	tint: { number },
	phase: LiveOps.Phase,
	endsAt: number,
	shopEndsAt: number,
	tokens: number,
	headliner: string,
	stages: { StageView }, -- empty once the event has ended
	quests: { Tasks.TaskView },
	shop: { ShopView },
}

local Events = {}

function Events.stage(def: EventDef, n: number): Stage?
	local stage = def.stages[n]
	if not stage then
		return nil
	end
	local level, boss = 0, false
	for _, enemy in stage.enemies do
		level = math.max(level, enemy.level)
		boss = boss or enemy.boss == true
	end
	return {
		id = `event-{n}`,
		index = n,
		name = stage.name,
		tint = def.tint,
		enemies = stage.enemies,
		level = level,
		recommendedPower = stage.power,
		boss = boss,
		tokens = stage.tokens,
		reward = { resources = table.clone(Economy.STORY_REPEAT) :: any, eventTokens = stage.tokens },
		firstClear = stage.firstClear,
	}
end

-- First clears are saved with the event's own bucket, so the next event starts
-- fresh. Stages.settle marks them with Events.markCleared.
function Events.cleared(p: Profile, def: EventDef, n: number): boolean
	return p.counters.event.key == def.id and p.counters.event.claimed[`event-{n}`] == true
end

function Events.markCleared(p: Profile, n: number)
	p.counters.event.claimed[`event-{n}`] = true
end

-- The stage behind an id like "event-3", if it can be played right now. With
-- `settling` also one whose event ended, or was switched off, while the battle was
-- going on: raids and trials pay out then too.
function Events.findStage(p: Profile, ctx: Ctx, stageId: string, settling: boolean?): (Stage?, string?)
	local def, phase = LiveOps.event(ctx.now, if settling then { EVENTS = true } else ctx.flags)
	if not def or (phase ~= "ACTIVE" and not settling) then
		return nil, "NO_EVENT"
	end
	local n = tonumber(string.match(stageId, "^event%-(%d)$"))
	local stage = if n then Events.stage(def, n) else nil
	if not n or not stage then
		return nil, "UNKNOWN_STAGE"
	elseif n > 1 and not Events.cleared(p, def, n - 1) then
		return nil, "STAGE_LOCKED"
	end
	return stage, nil
end

local function questClaims(p: Profile, ctx: Ctx, def: EventDef): { Tasks.Claim }
	local bucket = Tasks.buckets(p, ctx, def.id).event
	local out = {}
	for _, quest in def.quests do
		local progress = bucket.values[quest.counter] or 0
		table.insert(out, {
			bucket = bucket,
			view = Tasks.view(bucket, quest.id, quest.text, progress, quest.target, quest.reward, quest.counter),
		})
	end
	return out
end

local function itemOwned(p: Profile, item: Data.ShopItem): boolean
	for _, id in item.reward.cosmetics or {} do
		if p.cosmetics[id] then
			return true
		end
	end
	return false
end

-- Pets aren't sold to players who have no use for them yet.
local function onOffer(p: Profile, ctx: Ctx, item: Data.ShopItem): boolean
	return not item.reward.pets or Pets.isOpen(p, ctx)
end

-- nil when no event is on. Pure.
function Events.view(p: Profile, ctx: Ctx): View?
	local def, phase = LiveOps.event(ctx.now, ctx.flags)
	if not def or not phase then
		return nil
	end
	-- Until the server moves the profile into this event, it holds the last one's.
	local mine = p.event.id == def.id
	local tokens = if mine then p.event.tokens else 0
	local stages = {}
	if phase == "ACTIVE" then
		for n = 1, #def.stages do
			table.insert(stages, {
				stage = Events.stage(def, n) :: Stage,
				open = n == 1 or Events.cleared(p, def, n - 1),
				cleared = Events.cleared(p, def, n),
			})
		end
	end
	local quests = {}
	for _, claim in questClaims(p, ctx, def) do
		table.insert(quests, claim.view)
	end
	local shop = {}
	for _, item in def.shop do
		if not onOffer(p, ctx, item) then
			continue
		end
		local bought = if mine then p.event.bought[item.id] or 0 else 0
		table.insert(shop, {
			item = item,
			left = if itemOwned(p, item) then 0 else item.stock - bought,
			affordable = tokens >= item.cost,
		})
	end
	return {
		id = def.id,
		name = def.name,
		blurb = def.blurb,
		tint = def.tint,
		phase = phase,
		endsAt = def.endsAt,
		shopEndsAt = def.endsAt + Data.GRACE,
		tokens = tokens,
		headliner = def.headliner,
		stages = stages,
		quests = quests,
		shop = shop,
	}
end

Events.actions = {
	claimQuest = {
		args = { questId = "string" },
		run = function(p: Profile, ctx: Ctx, args: any): Types.Result
			local def = LiveOps.event(ctx.now, ctx.flags)
			if not def then
				return { ok = false, err = "NO_EVENT" }
			end
			return Tasks.claimOne(p, ctx, questClaims(p, ctx, def), args.questId, "event_quest")
		end,
	},
	buy = {
		args = { itemId = "string", count = "number" },
		run = function(p: Profile, ctx: Ctx, args: any): Types.Result
			local def = LiveOps.event(ctx.now, ctx.flags)
			if not def then
				return { ok = false, err = "NO_EVENT" }
			end
			local item: Data.ShopItem?
			for _, candidate in def.shop do
				if candidate.id == args.itemId and onOffer(p, ctx, candidate) then
					item = candidate
				end
			end
			if not item then
				return { ok = false, err = "UNKNOWN_ITEM" }
			end
			local count = args.count
			if count < 1 or count ~= math.floor(count) then
				return { ok = false, err = "BAD_COUNT" }
			elseif itemOwned(p, item) then
				return { ok = false, err = "ALREADY_OWNED" }
			end
			local bought = p.event.bought[item.id] or 0
			local cost = item.cost * count
			if bought + count > item.stock then
				return { ok = false, err = "OUT_OF_STOCK" }
			elseif p.event.tokens < cost then
				return { ok = false, err = "NOT_ENOUGH_TOKENS" }
			end
			p.event.tokens -= cost
			p.event.bought[item.id] = bought + count
			table.insert(ctx.log, {
				name = "economy_spend",
				fields = {
					resource = "EVENT_TOKEN",
					amount = cost,
					balance = p.event.tokens,
					source = "event_shop",
					boost = 0,
				},
			})
			local reward = Tasks.merge(table.create(count, item.reward))
			return {
				ok = true,
				data = { itemId = item.id, count = count, granted = Ledger.grant(p, ctx, reward, "event_shop") },
			}
		end,
	},
} :: { [string]: Types.Action }

return Events
