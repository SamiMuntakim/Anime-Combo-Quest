--!strict
-- Pets: picking the one that helps, fusing spares into it, letting spares go,
-- and the Den, where tracks left by battles won hatch one of the week's three.
-- Nothing here is random.

local Calendar = require("../Calendar")
local Counters = require("../Counters")
local Data = require("../../Data/Pets")
local Economy = require("../../Data/Economy")
local Ftue = require("./Ftue")
local Ledger = require("../Ledger")
local State = require("../State/Pets")
local Table = require("../Table")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result
type Pet = State.Pet

export type Offer = { petId: string, cost: number, taken: boolean, ready: boolean }
export type DenView = {
	tracks: number,
	offers: { Offer }, -- this week's three, the cheapest first
	next: { string }, -- next week's
	endsAt: number,
}
export type Fusion = {
	level: number, -- after it
	hearts: number,
	gold: number,
	full: boolean, -- it reaches the top level: no more spares fit
}

local Pets = {}

local function fail(code: string): Result
	return { ok = false, err = code }
end

function Pets.isOpen(p: Profile, ctx: Ctx): boolean
	return ctx.flags.PETS == true and Ftue.unlocked(p, "PETS")
end

---------------------------------------------------------------------------
-- The pet that helps
---------------------------------------------------------------------------

-- Pet id of the one that helps, for showing it next to the player.
function Pets.active(p: Profile): string?
	local pet = p.pets.owned[p.pets.active]
	return if pet then pet.petId else nil
end

-- The pet to put in a battle's `options.pets`, or nil.
function Pets.forBattle(p: Profile, ctx: Ctx): any
	local pet = p.pets.owned[p.pets.active]
	return if pet and ctx.flags.PETS then Data.snapshot(pet.petId, pet.level) else nil
end

local function equip(p: Profile, _ctx: Ctx, args: any): Result
	if not p.pets.owned[args.uid] then
		return fail("PET_NOT_FOUND")
	end
	p.pets.active = args.uid
	return { ok = true, data = {} }
end

local function unequip(p: Profile): Result
	p.pets.active = ""
	return { ok = true, data = {} }
end

local function favorite(p: Profile, _ctx: Ctx, args: any): Result
	local pet = p.pets.owned[args.uid]
	if not pet then
		return fail("PET_NOT_FOUND")
	end
	pet.favorite = args.on
	return { ok = true, data = {} }
end

---------------------------------------------------------------------------
-- Fusing and letting go
---------------------------------------------------------------------------

-- Hearts `spare` gives to a pet of kind `intoId`. What was fused into it before
-- comes along, so nothing is lost by growing the wrong one first.
function Pets.worth(spare: Pet, intoId: string): number
	local hearts = (Economy.PET_WORTH :: any)[Data.byId[spare.petId].rarity]
	if spare.petId == intoId then
		hearts *= Economy.PET_SAME_KIND
	end
	for level = 1, spare.level - 1 do
		hearts += Economy.PET_HEARTS[level]
	end
	return hearts + spare.hearts
end

-- Why this pet can't be given away, or nil.
function Pets.keeps(p: Profile, uid: string): string?
	local pet = p.pets.owned[uid]
	if not pet then
		return "PET_NOT_FOUND"
	elseif p.pets.active == uid then
		return "PET_HELPING"
	elseif pet.favorite then
		return "PET_FAVORITE"
	end
	return nil
end

-- What fusing `uids` into `uid` gives and costs. Pure: the screen shows this and
-- the action does it. Hearts past the top level are not charged for.
function Pets.fusion(p: Profile, uid: string, uids: { string }): (Fusion?, string?)
	local pet = p.pets.owned[uid]
	if not pet then
		return nil, "PET_NOT_FOUND"
	end
	local level, hearts, used = pet.level, pet.hearts, 0
	local seen = { [uid] = true }
	for _, spareUid in uids do
		local no = Pets.keeps(p, spareUid)
		if no then
			return nil, no
		elseif seen[spareUid] then
			return nil, "BAD_ARGS"
		elseif level >= Data.MAX_LEVEL then
			return nil, "MAX_LEVEL" -- this spare would be wasted
		end
		seen[spareUid] = true
		local worth = Pets.worth(p.pets.owned[spareUid], pet.petId)
		hearts += worth
		used += worth
		while level < Data.MAX_LEVEL and hearts >= Economy.PET_HEARTS[level] do
			hearts -= Economy.PET_HEARTS[level]
			level += 1
		end
	end
	local full = level >= Data.MAX_LEVEL
	if full then
		used -= hearts
		hearts = 0
	end
	return { level = level, hearts = hearts, gold = used * Economy.PET_HEART_GOLD, full = full }, nil
end

local function fuse(p: Profile, ctx: Ctx, args: any): Result
	local uids: { string } = args.uids
	if #uids == 0 then
		return fail("BAD_ARGS")
	end
	local fusion, err = Pets.fusion(p, args.uid, uids)
	if not fusion then
		return fail(err :: string)
	elseif not Ledger.spend(p, ctx, { GOLD = fusion.gold }, "pet_fuse") then
		return fail("NOT_ENOUGH_GOLD")
	end
	local pet = p.pets.owned[args.uid]
	local before = pet.level
	for _, uid in uids do
		pet.paidDerived = pet.paidDerived or p.pets.owned[uid].paidDerived
		Ledger.removePet(p, ctx, uid, "fuse")
	end
	pet.level, pet.hearts = fusion.level, fusion.hearts
	if pet.level > before then
		Counters.add(p, "UPGRADES_DONE")
	end
	table.insert(ctx.log, {
		name = "pet_fused",
		fields = { pet = pet.petId, level = pet.level, spares = #uids, gold = fusion.gold },
	})
	return { ok = true, data = { uid = args.uid, level = pet.level, hearts = pet.hearts } }
end

function Pets.releaseGold(petId: string): number
	return (Economy.PET_RELEASE_GOLD :: any)[Data.byId[petId].rarity]
end

-- All of the pets or none: one that has to stay stops the whole call.
local function release(p: Profile, ctx: Ctx, args: any): Result
	local uids: { string } = args.uids
	if #uids == 0 then
		return fail("BAD_ARGS")
	end
	local gold = 0
	for _, uid in uids do
		local no = Pets.keeps(p, uid) -- gone already if the list names it twice
		if no then
			return fail(no)
		end
		local pet = p.pets.owned[uid]
		if pet.level > 1 or pet.hearts > 0 then
			return fail("PET_GROWN")
		end
		gold += Pets.releaseGold(pet.petId)
		Ledger.removePet(p, ctx, uid, "release")
	end
	Ledger.grant(p, ctx, { resources = { GOLD = gold } }, "pet_release")
	return { ok = true, data = { gold = gold, count = #uids } }
end

---------------------------------------------------------------------------
-- The Den
---------------------------------------------------------------------------

-- One Rare, one Epic and one rarer pet each week, taking turns. The rarer one
-- stays for two weeks, so there is time to save up for it.
local BY_RARITY: { [string]: { string } } = { RARE = {}, EPIC = {}, TOP = {} }
for _, petId in Data.order do
	local rarity = Data.byId[petId].rarity
	table.insert(BY_RARITY[rarity] or BY_RARITY.TOP, petId)
end

local function shown(week: number): { string }
	local top = BY_RARITY.TOP
	return {
		BY_RARITY.RARE[week % #BY_RARITY.RARE + 1],
		BY_RARITY.EPIC[week % #BY_RARITY.EPIC + 1],
		top[week // 2 % #top + 1],
	}
end

function Pets.trackCost(petId: string): number
	return (Economy.PET_TRACKS :: any)[Data.byId[petId].rarity]
end

function Pets.tracks(p: Profile): number
	local den = p.pets.den
	return if den.since < 0 then 0 else Counters.get(p, "life", "BATTLES_WON") - den.since - den.spent
end

-- Everything the Den shows. The client may draw a profile from before the week
-- changed, so `taken` counts only for its own week.
function Pets.den(p: Profile, ctx: Ctx): DenView
	local week = Calendar.week(ctx.now)
	local den, tracks = p.pets.den, Pets.tracks(p)
	local offers = {}
	for _, petId in shown(week) do
		local cost = Pets.trackCost(petId)
		local taken = den.week == week and den.taken[petId] == true
		table.insert(offers, { petId = petId, cost = cost, taken = taken, ready = not taken and tracks >= cost })
	end
	return { tracks = tracks, offers = offers, next = shown(week + 1), endsAt = Calendar.nextWeek(ctx.now) }
end

-- Is there a pet to hatch, and room for it?
function Pets.canHatch(p: Profile, ctx: Ctx): boolean
	if not Pets.isOpen(p, ctx) or Ledger.petCount(p) >= Ledger.petCapacity(ctx) then
		return false
	end
	for _, offer in Pets.den(p, ctx).offers do
		if offer.ready then
			return true
		end
	end
	return false
end

local function hatch(p: Profile, ctx: Ctx, args: any): Result
	for _, offer in Pets.den(p, ctx).offers do
		if offer.petId ~= args.petId then
			continue
		elseif offer.taken then
			return fail("ALREADY_HATCHED")
		elseif not offer.ready then
			return fail("NOT_ENOUGH_TRACKS")
		elseif Ledger.petCount(p) >= Ledger.petCapacity(ctx) then
			return fail("PET_ROOM_FULL")
		end
		p.pets.den.spent += offer.cost
		p.pets.den.taken[offer.petId] = true
		return { ok = true, data = { granted = Ledger.grant(p, ctx, { pets = { offer.petId } }, "den") } }
	end
	return fail("NOT_OFFERED")
end

-- See ROLLERS in Meta/init. Whoever played before pets came starts with enough
-- tracks for a first one; a new player collects them on the way here.
function Pets.refresh(p: Profile, ctx: Ctx)
	if not ctx.flags.PETS then
		return
	end
	local den, week = p.pets.den, Calendar.week(ctx.now)
	if den.since < 0 then
		den.since = math.max(0, Counters.get(p, "life", "BATTLES_WON") - Economy.PET_TRACKS.RARE)
	end
	if den.week ~= week then
		den.week, den.taken = week, {}
	end
end

---------------------------------------------------------------------------
-- Lists
---------------------------------------------------------------------------

-- Every pet the player has: the one that helps, then the rarest, then the
-- highest level.
function Pets.list(p: Profile): { string }
	local owned = p.pets.owned
	local rank: { [string]: number } = {}
	for i, petId in Data.order do
		rank[petId] = i
	end
	local out = Table.sortedKeys(owned)
	table.sort(out, function(a: string, b: string): boolean
		if (a == p.pets.active) ~= (b == p.pets.active) then
			return a == p.pets.active
		end
		local x, y = owned[a], owned[b]
		if x.petId ~= y.petId then
			return rank[x.petId] > rank[y.petId]
		elseif x.level ~= y.level then
			return x.level > y.level
		elseif x.createdAt ~= y.createdAt then
			return x.createdAt < y.createdAt
		end
		return a < b
	end)
	return out
end

-- An action that only runs while pets are switched on and unlocked.
local function gated(run: (p: Profile, ctx: Ctx, args: any) -> Result): (p: Profile, ctx: Ctx, args: any) -> Result
	return function(p, ctx, args)
		if not ctx.flags.PETS then
			return fail("FEATURE_OFF")
		elseif not Pets.isOpen(p, ctx) then
			return fail("NOT_REACHED")
		end
		return run(p, ctx, args)
	end
end

Pets.actions = {
	equip = { args = { uid = "string" }, run = gated(equip) },
	unequip = { args = {}, run = gated(unequip) },
	favorite = { args = { uid = "string", on = "boolean" }, run = gated(favorite) },
	fuse = { args = { uid = "string", uids = "strings" }, run = gated(fuse) },
	release = { args = { uids = "strings" }, run = gated(release) },
	hatch = { args = { petId = "string" }, run = gated(hatch) },
} :: { [string]: Types.Action }

return Pets
