--!strict
-- Pets: getting, growing and letting go, the Den, and battles with a helper.

local ArenaTeam = require("../../src/shared/Content/ArenaTeam")
local Calendar = require("../../src/shared/Meta/Calendar")
local Data = require("../../src/shared/Data/Pets")
local Economy = require("../../src/shared/Data/Economy")
local Events = require("../../src/shared/Meta/Domains/Events")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Pets = require("../../src/shared/Meta/Domains/Pets")
local Quests = require("../../src/shared/Meta/Domains/Quests")
local StageData = require("../../src/shared/Data/Stages")
local Table = require("../../src/shared/Meta/Table")

local OPENS = Ftue.opensAt("PETS") :: string -- the stage that opens them

return function(t)
	-- Past stage 2-5, with these pets.
	local function player(petIds: { string }?, overrides: any?): (any, any)
		local ctx: any = Fixtures.ctx(overrides)
		local p: any = Fixtures.profile(ctx, { GOLD = 100000 })
		p.ftue.step = "DONE"
		p.story.stars[OPENS] = 1
		Meta.refresh(p, ctx)
		if petIds then
			Ledger.grant(p, ctx, { pets = petIds }, "test")
		end
		return p, ctx
	end
	local function run(p: any, ctx: any, name: string, args: any?): any
		return (Meta.run(p, ctx, `Pets.{name}`, args or {}))
	end
	-- Uids of a kind, oldest first.
	local function uidsOf(p: any, petId: string): { string }
		local out = {}
		for i = 1, 400 do
			local pet = p.pets.owned[`id{i}`]
			if pet and pet.petId == petId then
				table.insert(out, `id{i}`)
			end
		end
		return out
	end
	local function refused(p: any, ctx: any, name: string, args: any, err: string)
		local before = Table.clone(p)
		local result = run(p, ctx, name, args)
		t.expect(result.ok).toBe(false)
		t.expect(result.err).toBe(err)
		t.expect(Table.equal(p, before)).toBe(true)
	end

	t.describe("Getting pets", function()
		t.it("the first one helps right away; finds are counted by kind", function()
			local p, ctx = player()
			local got = Ledger.grant(p, ctx, { pets = { "dewdrop", "dewdrop", "star_whale" } }, "test")
			t.expect(got.pets[1].new).toBe(true)
			t.expect(got.pets[2].new).toBe(false)
			t.expect(Pets.active(p)).toBe("dewdrop")
			t.expect(Ledger.petCount(p)).toBe(3)
			t.expect(p.counters.life.values.PETS_FOUND).toBe(2)
		end)

		t.it("without room they wait in the inbox, and then become Gold", function()
			local p, ctx = player(table.create(Economy.PET_SLOTS_FREE, "dewdrop"))
			local got = Ledger.grant(p, ctx, { pets = { "star_whale" } }, "test")
			t.expect(#got.pets).toBe(0)
			t.expect(got.petsToInbox).toBe(1)
			local mail = p.commerce.inbox[1]
			local result = Meta.run(p, ctx, "Store.claimInbox", { id = mail.id })
			t.expect(result.err).toBe("PET_ROOM_FULL")
			t.expect(#p.commerce.inbox).toBe(1)

			t.expect(run(p, ctx, "release", { uids = { uidsOf(p, "dewdrop")[5] } }).ok).toBe(true)
			t.expect(Meta.run(p, ctx, "Store.claimInbox", { id = mail.id }).ok).toBe(true)
			t.expect(#uidsOf(p, "star_whale")).toBe(1)
			t.expect(#p.commerce.inbox).toBe(0)

			Ledger.grant(p, ctx, { pets = table.create(Economy.PET_MAIL_MAX, "dewdrop") }, "test")
			local gold = p.wallet.GOLD
			got = Ledger.grant(p, ctx, { pets = { "star_whale" } }, "test")
			t.expect(got.resources.GOLD).toBe(Economy.PET_RELEASE_GOLD.MYTHIC)
			t.expect(p.wallet.GOLD).toBe(gold + Economy.PET_RELEASE_GOLD.MYTHIC)
			t.expect(#p.commerce.inbox).toBe(Economy.PET_MAIL_MAX)
		end)

		t.it("the pass makes more room", function()
			local _, ctx = player(nil, { passes = { PASS_PET_BAG = true } })
			t.expect(Ledger.petCapacity(ctx)).toBe(Economy.PET_SLOTS_FREE + Economy.PET_SLOTS_PASS)
		end)

		t.it("while pets are off they are kept quietly and do nothing", function()
			local p, ctx = player()
			ctx.flags.PETS = false
			local got = Ledger.grant(p, ctx, { pets = { "dewdrop" } }, "test")
			t.expect(#got.pets).toBe(0)
			t.expect(Ledger.petCount(p)).toBe(1)
			t.expect(Pets.forBattle(p, ctx)).toBe(nil)
			t.expect(Pets.canHatch(p, ctx)).toBe(false)
			refused(p, ctx, "hatch", { petId = "dewdrop" }, "FEATURE_OFF")
			for _, view in Quests.view(p, ctx).achievements do
				t.expect(view.counter ~= "PETS_FOUND").toBe(true)
			end
			ctx.flags.PETS = true
			t.expect(Pets.forBattle(p, ctx).id).toBe("dewdrop")
		end)

		t.it("they open after stage 2-5", function()
			local p, ctx = player({ "dewdrop" })
			p.story.stars[OPENS] = nil
			refused(p, ctx, "unequip", {}, "NOT_REACHED")
		end)
	end)

	t.describe("Helping", function()
		t.it("one at a time, and only your own", function()
			local p, ctx = player({ "dewdrop", "ember_chick" })
			refused(p, ctx, "equip", { uid = "nope" }, "PET_NOT_FOUND")
			t.expect(run(p, ctx, "equip", { uid = uidsOf(p, "ember_chick")[1] }).ok).toBe(true)
			t.expect(Pets.active(p)).toBe("ember_chick")
			t.expect(run(p, ctx, "unequip").ok).toBe(true)
			t.expect(Pets.active(p)).toBe(nil)
			t.expect(Pets.forBattle(p, ctx)).toBe(nil)
		end)

		t.it("goes along to every stage, but not to the prologue's fixed team", function()
			local p, ctx = player({ "dewdrop" })
			for i = 1, 10 do
				p.story.stars[string.format("s1-%02d", i)] = 1
			end
			p.story.stars[StageData.HARD_AFTER] = 1
			local function ticket(stageId: string): any
				return (Meta.run(p, ctx, "Stages.begin", { stageId = stageId, seed = 1 }))
			end
			for _, stageId in { "s1-01", "h1-01", "wave-1" } do
				t.expect(ticket(stageId).data.options.pets.A.id).toBe("dewdrop")
			end
			t.expect(ticket("prologue").data.options.pets).toBe(nil)
		end)

		t.it("is part of a packed Arena team, and an old or broken one is ignored", function()
			local p = player({ "star_whale" })
			local packed = ArenaTeam.pack(p, Fixtures.TEAM, true)
			t.expect(#ArenaTeam.looks(packed)).toBe(4)
			t.expect(#ArenaTeam.snapshot(packed)).toBe(4)
			t.expect((ArenaTeam.pet(packed) :: any).id).toBe("star_whale")
			t.expect(ArenaTeam.pet(ArenaTeam.pack(p, Fixtures.TEAM))).toBe(nil)
			t.expect(ArenaTeam.pet({ "pet:gone:3" })).toBe(nil)
			t.expect(#ArenaTeam.pack(p, {}, true)).toBe(0)
		end)
	end)

	t.describe("Growing", function()
		t.it("does exactly what the preview says, and takes the spares and the Gold", function()
			local p, ctx = player({ "dewdrop", "dewdrop", "ember_chick", "lantern_moth" })
			local uid = p.pets.active
			local spares = { uidsOf(p, "dewdrop")[2], uidsOf(p, "ember_chick")[1], uidsOf(p, "lantern_moth")[1] }
			-- 2 for the same kind, 1 for a Rare, 2 for an Epic; levels cost 1, 1, 2.
			local fusion: any = Pets.fusion(p, uid, spares)
			t.expect(fusion.level).toBe(4)
			t.expect(fusion.hearts).toBe(1)
			t.expect(fusion.gold).toBe(5 * Economy.PET_HEART_GOLD)
			local gold = p.wallet.GOLD
			t.expect(run(p, ctx, "fuse", { uid = uid, uids = spares }).ok).toBe(true)
			t.expect(p.pets.owned[uid].level).toBe(4)
			t.expect(p.pets.owned[uid].hearts).toBe(1)
			t.expect(p.wallet.GOLD).toBe(gold - fusion.gold)
			t.expect(Ledger.petCount(p)).toBe(1)
			t.expect(p.pets.active).toBe(uid)
		end)

		t.it("a grown spare hands on everything it was given", function()
			local p = player({ "dewdrop", "ember_chick" })
			local spare = p.pets.owned[uidsOf(p, "ember_chick")[1]]
			local plain = Pets.worth(spare, "dewdrop")
			spare.level, spare.hearts = 5, 1
			t.expect(Pets.worth(spare, "dewdrop")).toBe(plain + 1 + 1 + 2 + 2 + 1)
		end)

		t.it("never charges for hearts past the top, and refuses a wasted spare", function()
			local p, ctx = player({ "star_whale", "star_whale", "dewdrop" })
			local uid = p.pets.active
			p.pets.owned[uid].level = Data.MAX_LEVEL - 1
			p.pets.owned[uid].hearts = Economy.PET_HEARTS[Data.MAX_LEVEL - 1] - 1
			local whale, drop = uidsOf(p, "star_whale")[2], uidsOf(p, "dewdrop")[1]
			local fusion: any = Pets.fusion(p, uid, { whale })
			t.expect(fusion.full).toBe(true)
			t.expect(fusion.hearts).toBe(0)
			t.expect(fusion.gold).toBe(Economy.PET_HEART_GOLD)
			refused(p, ctx, "fuse", { uid = uid, uids = { whale, drop } }, "MAX_LEVEL")
		end)

		t.it("keeps the helper, favorites, itself and doubles safe", function()
			local p, ctx = player({ "dewdrop", "dewdrop", "ember_chick" })
			local helper, spare, chick = p.pets.active, uidsOf(p, "dewdrop")[2], uidsOf(p, "ember_chick")[1]
			refused(p, ctx, "fuse", { uid = chick, uids = { helper } }, "PET_HELPING")
			refused(p, ctx, "fuse", { uid = chick, uids = { chick } }, "BAD_ARGS")
			refused(p, ctx, "fuse", { uid = chick, uids = { spare, spare } }, "BAD_ARGS")
			refused(p, ctx, "fuse", { uid = chick, uids = {} }, "BAD_ARGS")
			refused(p, ctx, "fuse", { uid = chick, uids = { "nope" } }, "PET_NOT_FOUND")
			t.expect(run(p, ctx, "favorite", { uid = spare, on = true }).ok).toBe(true)
			refused(p, ctx, "fuse", { uid = chick, uids = { spare } }, "PET_FAVORITE")
			run(p, ctx, "favorite", { uid = spare, on = false })
			p.wallet.GOLD = 0
			refused(p, ctx, "fuse", { uid = chick, uids = { spare } }, "NOT_ENOUGH_GOLD")
		end)
	end)

	t.describe("Letting go", function()
		t.it("pays Gold by rarity, all of them or none", function()
			local p, ctx = player({ "dewdrop", "ember_chick", "lantern_moth", "button_mouse" })
			local chick, moth, mouse =
				uidsOf(p, "ember_chick")[1], uidsOf(p, "lantern_moth")[1], uidsOf(p, "button_mouse")[1]
			p.pets.owned[mouse].level = 2
			refused(p, ctx, "release", { uids = { chick, mouse } }, "PET_GROWN")
			refused(p, ctx, "release", { uids = { chick, chick } }, "PET_NOT_FOUND")
			refused(p, ctx, "release", { uids = { p.pets.active } }, "PET_HELPING")
			local gold = p.wallet.GOLD
			local result = run(p, ctx, "release", { uids = { chick, moth } })
			t.expect(result.data.gold).toBe(Economy.PET_RELEASE_GOLD.RARE + Economy.PET_RELEASE_GOLD.EPIC)
			t.expect(p.wallet.GOLD).toBe(gold + result.data.gold)
		end)
	end)

	t.describe("The Den", function()
		t.it("starts players with enough tracks for one Rare; wins add more", function()
			local ctx: any = Fixtures.ctx()
			local p: any = Fixtures.profile(ctx)
			p.counters.life.values.BATTLES_WON = 300
			Meta.refresh(p, ctx)
			t.expect(Pets.tracks(p)).toBe(Economy.PET_TRACKS.RARE)
			p.counters.life.values.BATTLES_WON += 7
			t.expect(Pets.tracks(p)).toBe(Economy.PET_TRACKS.RARE + 7)
		end)

		t.it("hatches the one you pick, once a week, for its tracks", function()
			local p, ctx = player()
			p.counters.life.values.BATTLES_WON = Economy.PET_TRACKS.RARE + 5
			local rare = Pets.den(p, ctx).offers[1]
			t.expect(rare.ready).toBe(true)
			t.expect(Pets.canHatch(p, ctx)).toBe(true)
			refused(p, ctx, "hatch", { petId = Pets.den(p, ctx).offers[2].petId }, "NOT_ENOUGH_TRACKS")
			refused(p, ctx, "hatch", { petId = "nope" }, "NOT_OFFERED")
			local result = run(p, ctx, "hatch", { petId = rare.petId })
			t.expect(result.data.granted.pets[1].id).toBe(rare.petId)
			t.expect(Pets.tracks(p)).toBe(5)
			p.counters.life.values.BATTLES_WON += 100
			refused(p, ctx, "hatch", { petId = rare.petId }, "ALREADY_HATCHED")
			ctx.now = Calendar.nextWeek(ctx.now)
			Meta.refresh(p, ctx)
			t.expect(Pets.den(p, ctx).offers[1].taken).toBe(false)
			t.expect(Pets.tracks(p)).toBe(105)
		end)

		t.it("asks for room first, and keeps the tracks", function()
			local p, ctx = player(table.create(Economy.PET_SLOTS_FREE, "dewdrop"))
			p.counters.life.values.BATTLES_WON = 500
			t.expect(Pets.canHatch(p, ctx)).toBe(false)
			refused(p, ctx, "hatch", { petId = Pets.den(p, ctx).offers[1].petId }, "PET_ROOM_FULL")
		end)

		t.it("every pet turns up, and next week's are shown truthfully", function()
			local p, ctx = player()
			local seen = {}
			for _ = 1, 16 do -- eight of each kind, and the rarest stay for two weeks
				local view = Pets.den(p, ctx)
				t.expect(#view.offers).toBe(3)
				for _, offer in view.offers do
					seen[offer.petId] = true
				end
				ctx.now = view.endsAt
				for i, offer in Pets.den(p, ctx).offers do
					t.expect(offer.petId).toBe(view.next[i])
				end
			end
			for _, petId in Data.order do
				t.expect(seen[petId]).toBe(true)
			end
		end)
	end)

	t.describe("Pets elsewhere", function()
		t.it("an event shop sells its pet only to players who can use one", function()
			local EventData = require("../../src/shared/Data/Events")
			local def = EventData.list[1]
			local p, ctx = player(nil, { now = def.startsAt + 3600 })
			p.event.tokens = 5000
			local item
			for _, candidate in def.shop do
				item = if candidate.reward.pets then candidate else item
			end
			local function listed(): boolean
				for _, entry in (Events.view(p, ctx) :: any).shop do
					if entry.item.id == item.id then
						return true
					end
				end
				return false
			end
			t.expect(listed()).toBe(true)
			ctx.flags.PETS = false
			t.expect(listed()).toBe(false)
			t.expect(Meta.run(p, ctx, "Events.buy", { itemId = item.id, count = 1 }).err).toBe("UNKNOWN_ITEM")
			ctx.flags.PETS = true
			t.expect(Meta.run(p, ctx, "Events.buy", { itemId = item.id, count = 1 }).ok).toBe(true)
			t.expect(Pets.active(p)).toBe(item.reward.pets[1])
		end)
	end)
end
