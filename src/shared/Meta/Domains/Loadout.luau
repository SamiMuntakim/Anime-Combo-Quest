--!strict
-- Equipping cosmetics and changing settings.

local Cosmetics = require("../../Data/Cosmetics")
local Events = require("../../Data/Events")
local LiveOps = require("../LiveOps")
local Ownership = require("../Ownership")
local Products = require("../../Data/Products")
local Seasons = require("../../Data/Seasons")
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

-- What a cosmetic needs before a player can get it: a product's flag, or its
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

export type ShelfItem = { id: string, owned: boolean, equipped: boolean }

-- Every cosmetic of one kind to show this player: theirs first, then the ones
-- they can get right now. Nothing from a feature that is off or a season that
-- isn't running. Pure.
function Loadout.shelf(p: Profile, ctx: Ctx, kind: Types.CosmeticKind): { ShelfItem }
	local event, season = LiveOps.event(ctx.now, ctx.flags), LiveOps.season(ctx.now, ctx.flags)
	local mine: { ShelfItem }, others: { ShelfItem } = {}, {}
	for _, id in Cosmetics.order do
		if Cosmetics.byId[id].kind ~= kind then
			continue
		end
		if Ownership.has(p, ctx.passes, id) then
			table.insert(mine, { id = id, owned = true, equipped = p.equipped[kind] == id })
			continue
		end
		local origin = origins[id]
		local open = origin == nil
		for _, flag in if origin then origin.flags else {} do
			open = open or ctx.flags[flag] == true
		end
		for _, running in if origin then origin.liveOps else {} do
			open = open or (event ~= nil and event.id == running) or (season ~= nil and season.id == running)
		end
		if open then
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

local QUALITY = { LOW = true, MED = true, HIGH = true }
local SETTINGS: { [string]: "level" | "on" | "choice" } = {
	music = "level",
	sfx = "level",
	impact = "level",
	vfxQuality = "choice",
	reducedMotion = "on",
	autoBattle = "on",
	skipSummonReveal = "on",
	refuseGifts = "on",
}

-- Send the one value that fits the setting: `level` 0..1, `on` or `choice`.
local function setSetting(p: Profile, ctx: Ctx, args: any): Result
	local kind = SETTINGS[args.key]
	if not kind then
		return fail("UNKNOWN_SETTING")
	end
	local value = args[kind]
	if value == nil or (kind == "level" and (value < 0 or value > 1)) or (kind == "choice" and not QUALITY[value]) then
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
