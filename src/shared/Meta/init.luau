--!strict
-- Entry point to the meta game. Every change to a profile is a named action:
--
--   local result, changed = Meta.run(profile, ctx, "Summon.pull", { count = 10 })
--
-- An action runs on a copy of the profile. The copy replaces the original only
-- if the action succeeds, so a refusal or a bug halfway never leaves a
-- half-applied change. `changed` names the top-level sections to send to the
-- client.

local ArenaDomain = require("@self/Domains/Arena")
local AuctionDomain = require("@self/Domains/Auction")
local Counters = require("@self/Counters")
local GuildDomain = require("@self/Domains/Guild")
local LiveOps = require("@self/LiveOps")
local MarginsDomain = require("@self/Domains/Margins")
local PetsDomain = require("@self/Domains/Pets")
local QuestsDomain = require("@self/Domains/Quests")
local RaidDomain = require("@self/Domains/Raid")
local SeasonDomain = require("@self/Domains/Season")
local StoreDomain = require("@self/Domains/Store")
local Table = require("@self/Table")
local Types = require("@self/Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

local DOMAINS: { [string]: Types.Domain } = {
	Roster = require("@self/Domains/Roster"),
	Gear = require("@self/Domains/Gear"),
	Teams = require("@self/Domains/Teams"),
	Summon = require("@self/Domains/Summon"),
	Stages = require("@self/Domains/Stages"),
	Quests = QuestsDomain,
	CheckIn = require("@self/Domains/CheckIn"),
	Codes = require("@self/Domains/Codes"),
	Pets = PetsDomain,
	Points = require("@self/Domains/Points"),
	Arena = ArenaDomain,
	Raid = RaidDomain,
	Guild = GuildDomain,
	Trials = require("@self/Domains/Trials"),
	HeroStories = require("@self/Domains/HeroStories"),
	Codex = require("@self/Domains/Codex"),
	Crests = require("@self/Domains/Crests"),
	Margins = MarginsDomain,
	Auction = AuctionDomain,
	Events = require("@self/Domains/Events"),
	Season = SeasonDomain,
	Store = StoreDomain,
	Story = require("@self/Domains/Story"),
	Town = require("@self/Domains/Town"),
	Revive = require("@self/Domains/Revive"),
	Loadout = require("@self/Domains/Loadout"),
	Ftue = require("@self/Domains/Ftue"),
}

local MAX_STRING, MAX_LIST = 64, 400 -- a full gear bag

local Meta = {}

local registry: { [string]: Types.Action } = {}
for domain, module in DOMAINS do
	for name, action in module.actions do
		registry[`{domain}.{name}`] = action
	end
end
Meta.actions = table.freeze(registry)

-- Run before every action, on joining and at midnight: new days and seasons.
-- Each changes nothing when there is nothing to roll over.
local ROLLERS: { (p: Profile, ctx: Ctx) -> () } = {
	StoreDomain.refresh,
	PetsDomain.refresh,
	ArenaDomain.refresh,
	RaidDomain.refresh,
	GuildDomain.refresh,
	MarginsDomain.refresh,
	AuctionDomain.refresh,
}

local function validString(value: any): boolean
	return type(value) == "string" and #value <= MAX_STRING and utf8.len(value) ~= nil
end

local function validArg(value: any, kind: string): boolean
	if string.sub(kind, -1) == "?" then
		if value == nil then
			return true
		end
		kind = string.sub(kind, 1, -2)
	end
	if kind == "string" then
		return validString(value)
	elseif kind == "number" then
		return type(value) == "number" and value == value and math.abs(value) < 1e9
	elseif kind == "boolean" then
		return type(value) == "boolean"
	elseif kind == "data" then
		return value ~= nil
	end
	-- "strings": a gap-free list
	if type(value) ~= "table" or #value > MAX_LIST then
		return false
	end
	local n = 0
	for _, item in value do
		n += 1
		if not validString(item) then
			return false
		end
	end
	return n == #value
end

local function validArgs(schema: { [string]: Types.ArgType }, args: any): boolean
	if type(args) ~= "table" then
		return false
	end
	for key in args do
		if type(key) ~= "string" or not schema[key] then
			return false
		end
	end
	for key, kind in schema do
		if not validArg(args[key], kind) then
			return false
		end
	end
	return true
end

-- Which event / season a profile belongs in. With the feature switched off, one
-- that was already started is kept until its own end date: a flag that flips or
-- fails to load must not wipe progress or a bought premium track.
local function currentId(running: any, held: string, scheduled: any): string
	if running then
		return running.id
	end
	return if held ~= "" and scheduled and scheduled.id == held then held else ""
end

local ALL_ON: { [string]: boolean } = { EVENTS = true, SEASON_PASS = true }

-- Moves the profile into the current day / week / event / season.
local function refresh(p: Profile, ctx: Ctx)
	local event, season = LiveOps.event(ctx.now, ctx.flags), LiveOps.season(ctx.now, ctx.flags)
	QuestsDomain.settle(p, ctx)
	local eventId = currentId(event, p.event.id, (LiveOps.event(ctx.now, ALL_ON)))
	local seasonId = currentId(season, p.season.id, LiveOps.season(ctx.now, ALL_ON))
	if p.event.id ~= eventId then
		p.event = { id = eventId, tokens = 0, bought = {} }
	end
	if p.season.id ~= seasonId then
		SeasonDomain.settle(p, ctx)
		p.season = { id = seasonId, xp = 0, premium = false, free = {}, paid = {} }
	end
	Counters.roll(p, ctx.now, eventId, seasonId)
	for _, roll in ROLLERS do
		roll(p, ctx)
	end
end

local function commit(p: any, draft: any): { string }
	local changed = {}
	for _, key in Table.sortedKeys(draft) do
		if not Table.equal(p[key], draft[key]) then
			p[key] = draft[key]
			table.insert(changed, key)
		end
	end
	return changed
end

-- `fromClient` must be true for anything a player's device asked for.
function Meta.run(p: Profile, ctx: Ctx, name: string, args: any, fromClient: boolean?): (Result, { string })
	local action = registry[name]
	if not action or (fromClient and action.internal) then
		return { ok = false, err = "UNKNOWN_ACTION" }, {}
	end
	if not validArgs(action.args, args) then
		return { ok = false, err = "BAD_ARGS" }, {}
	end
	local draft = Table.clone(p)
	refresh(draft, ctx)
	local logged = #ctx.log
	local ok, result = pcall(action.run, draft, ctx, args)
	if ok and result.ok then
		return result, commit(p, draft)
	end
	for i = #ctx.log, logged + 1, -1 do -- nothing happened, so nothing to log
		ctx.log[i] = nil
	end
	if ok then
		return result, {}
	end
	table.insert(ctx.log, { name = "action_error", fields = { action = name, message = tostring(result) } })
	return { ok = false, err = "INTERNAL" }, {}
end

-- Period rollover on its own, for joins and midnight.
function Meta.refresh(p: Profile, ctx: Ctx): { string }
	local draft = Table.clone(p)
	refresh(draft, ctx)
	return commit(p, draft)
end

return table.freeze(Meta)
