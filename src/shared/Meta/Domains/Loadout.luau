--!strict
-- Equipping cosmetics and changing settings.

local ArenaData = require("../../Data/Arena")
local ChapterCosmetics = require("../../Data/Cosmetics/Chapters")
local CodexData = require("../../Data/Codex")
local Cosmetics = require("../../Data/Cosmetics")
local Events = require("../../Data/Events")
local Flags = require("../Flags")
local Guilds = require("../../Data/Guilds")
local HeroStories = require("../../Data/HeroStories")
local LiveOps = require("../LiveOps")
local Margins = require("../../Data/Margins")
local Ownership = require("../Ownership")
local Products = require("../../Data/Products")
local Quests = require("../../Data/Quests")
local Raids = require("../../Data/Raids")
local Seasons = require("../../Data/Seasons")
local StageData = require("../../Data/Stages")
local Townsfolk = require("../../Data/Townsfolk")
local Trials = require("../../Data/Trials")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

local Loadout = {}

local function fail(err: string): Result
	return { ok = false, err = err }
end

-- Takes off everything the player no longer owns and returns what came off.
-- `only` limits it to those cosmetics. Without it, `passes` must come from a
-- real check, or pass items are taken off by mistake.
function Loadout.dropUnowned(p: Profile, passes: { [string]: boolean }, only: { string }?): { string }
	local dropped = {}
	local function lost(cosmeticId: string): boolean
		if (only and not table.find(only, cosmeticId)) or Ownership.has(p, passes, cosmeticId) then
			return false
		end
		table.insert(dropped, cosmeticId)
		return true
	end
	for kind, cosmeticId in table.clone(p.equipped) :: { [string]: string } do
		if lost(cosmeticId) then
			p.equipped[kind] = nil
		end
	end
	for _, unit in p.roster do
		if unit.skin and lost(unit.skin) then
			unit.skin = nil
		end
	end
	table.sort(dropped)
	return dropped
end

-- What a cosmetic needs before a player can get it: its feature's flag, or its
-- event or season running. One that isn't listed is always there to earn.
type Origin = { flags: { string }, liveOps: { string } }
local origins: { [string]: Origin } = {}

local function came(cosmetics: { string }?, key: "flags" | "liveOps", value: string)
	for _, id in cosmetics or {} do
		local origin: Origin = origins[id] or { flags = {}, liveOps = {} }
		origins[id] = origin
		table.insert((origin :: any)[key], value)
	end
end

for _, product in Products.byId do
	if not product.giftOf then
		came(product.grants.cosmetics, "flags", product.flag)
	end
end
for _, tier in ArenaData.TIERS do
	came(tier.reward.cosmetics, "flags", "ARENA")
end
for _, difficulty in Raids.DIFFICULTIES do
	came(difficulty.kill.cosmetics, "flags", "RAIDS")
end
for _, tier in Guilds.BOSS do
	came(tier.reward.cosmetics, "flags", "GUILD_BOSS")
end
came({ Guilds.TOP_FRAME }, "flags", "GUILDS")
for _, set in Trials.sets do
	came(set.all.cosmetics, "flags", "COMBO_TRIALS")
end
for _, goal in CodexData.goals do
	came(goal.reward.cosmetics, "flags", goal.flag or "CODEX")
end
for _, milestone in Margins.MILESTONES do
	came(milestone.reward.cosmetics, "flags", "MARGINS")
end
for _, story in HeroStories.byId do
	came({ story.title.id }, "flags", "HERO_STORIES")
end
for _, person in Townsfolk.byId do
	came({ person.title.id }, "flags", "TOWN")
end
local switches = Flags.resolve(true)
for _, achievement in Quests.achievements do
	for _, tier in achievement.tiers do
		if achievement.feature and switches[achievement.feature] ~= nil then
			came(tier.reward.cosmetics, "flags", achievement.feature)
		end
	end
end
for _, event in Events.list do
	for _, item in event.shop do
		came(item.reward.cosmetics, "liveOps", event.id)
	end
end
for _, season in Seasons.list do
	for _, tier in season.tiers do
		came(tier.free.cosmetics, "liveOps", season.id)
		came(tier.paid.cosmetics, "liveOps", season.id)
	end
end

-- A chapter's looks can be earned once one of its chests holds them.
local inChests: { [string]: boolean } = {}
for _, book in { StageData.chapters, StageData.hard } do
	for _, chapter in book do
		for _, chest in chapter.chests do
			for _, id in chest.reward.cosmetics or {} do
				inChests[id] = true
			end
		end
	end
end
for _, def in ChapterCosmetics do
	if not inChests[def.id] then
		origins[def.id] = { flags = {}, liveOps = {} }
	end
end

-- Whether there is a way to get it right now: nothing from a feature that is off
-- or a season that isn't running.
function Loadout.obtainable(ctx: Ctx, cosmeticId: string): boolean
	local origin = origins[cosmeticId]
	if not origin then
		return true
	end
	for _, flag in origin.flags do
		if ctx.flags[flag] then
			return true
		end
	end
	local event, season = LiveOps.event(ctx.now, ctx.flags), LiveOps.season(ctx.now, ctx.flags)
	for _, running in origin.liveOps do
		if (event and event.id == running) or (season and season.id == running) then
			return true
		end
	end
	return false
end

export type ShelfItem = { id: string, owned: boolean, equipped: boolean }

-- Every cosmetic of one kind to show this player: theirs first, then the ones
-- they can get right now. Pure.
function Loadout.shelf(p: Profile, ctx: Ctx, kind: Types.CosmeticKind): { ShelfItem }
	local mine: { ShelfItem }, others: { ShelfItem } = {}, {}
	for _, id in Cosmetics.order do
		if Cosmetics.byId[id].kind ~= kind then
			continue
		end
		if Ownership.has(p, ctx.passes, id) then
			table.insert(mine, { id = id, owned = true, equipped = p.equipped[kind] == id })
			continue
		end
		if Loadout.obtainable(ctx, id) then
			table.insert(others, { id = id, owned = false, equipped = false })
		end
	end
	return table.move(others, 1, #others, #mine + 1, mine)
end

local function equip(p: Profile, ctx: Ctx, args: any): Result
	local def = Cosmetics.byId[args.cosmeticId]
	if not def then
		return fail("UNKNOWN_COSMETIC")
	elseif def.kind == "SKIN" then
		return fail("IS_A_SKIN") -- worn by a unit: equipSkin
	elseif not Ownership.has(p, ctx.passes, def.id) then
		return fail("NOT_OWNED")
	end
	p.equipped[def.kind] = def.id
	return { ok = true, data = { kind = def.kind, cosmeticId = def.id } }
end

local function unequip(p: Profile, _: Ctx, args: any): Result
	if not p.equipped[args.kind] then
		return fail("NOT_EQUIPPED")
	end
	p.equipped[args.kind] = nil
	return { ok = true, data = { kind = args.kind } }
end

-- Without a cosmeticId the unit goes back to its normal look.
local function equipSkin(p: Profile, ctx: Ctx, args: any): Result
	local unit = p.roster[args.unitId]
	if not unit then
		return fail("UNIT_NOT_OWNED")
	end
	if args.cosmeticId then
		local def = Cosmetics.byId[args.cosmeticId]
		if not def then
			return fail("UNKNOWN_COSMETIC")
		elseif def.kind ~= "SKIN" or def.unitId ~= args.unitId then
			return fail("WRONG_UNIT")
		elseif not Ownership.has(p, ctx.passes, def.id) then
			return fail("NOT_OWNED")
		end
	end
	unit.skin = args.cosmeticId
	return { ok = true, data = { unitId = args.unitId, cosmeticId = args.cosmeticId } }
end

local CHOICES: { [string]: { [string]: boolean } } = {
	vfxQuality = { LOW = true, MED = true, HIGH = true },
	-- 3 needs its pass, but that may end: the battle checks it (Screens/Battle/Rig).
	battleSpeed = { ["1"] = true, ["2"] = true, ["3"] = true },
}
local SETTINGS: { [string]: "level" | "on" | "choice" } = {
	music = "level",
	sfx = "level",
	impact = "level",
	vfxQuality = "choice",
	battleSpeed = "choice",
	reducedMotion = "on",
	autoBattle = "on",
	skipSummonReveal = "on",
	refuseGifts = "on",
	storyScenes = "on",
	teamCutscene = "on",
}

-- Send the one value that fits the setting: `level` 0..1, `on` or `choice`.
local function setSetting(p: Profile, ctx: Ctx, args: any): Result
	local kind = SETTINGS[args.key]
	if not kind then
		return fail("UNKNOWN_SETTING")
	end
	local value = args[kind]
	if
		value == nil
		or (kind == "level" and (value < 0 or value > 1))
		or (kind == "choice" and not CHOICES[args.key][value])
	then
		return fail("BAD_VALUE")
	elseif args.key == "skipSummonReveal" and value and not ctx.passes.PASS_SKIP_SUMMON then
		return fail("NEEDS_PASS")
	end
	(p.settings :: any)[args.key] = value
	return { ok = true, data = { key = args.key, value = value } }
end

local actions: { [string]: Types.Action } = {
	equip = { args = { cosmeticId = "string" }, run = equip },
	unequip = { args = { kind = "string" }, run = unequip },
	equipSkin = { args = { unitId = "string", cosmeticId = "string?" }, run = equipSkin },
	setSetting = { args = { key = "string", level = "number?", on = "boolean?", choice = "string?" }, run = setSetting },
}

Loadout.actions = actions

return Loadout
