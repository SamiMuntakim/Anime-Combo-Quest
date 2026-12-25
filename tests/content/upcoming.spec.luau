--!strict
-- Upcoming units (Data/Units) are finished in the game and only wait for their art.
-- Two promises: players never meet one, and releasing one is a matter of its art and
-- one line.

local fs = require("@lune/fs")

local Banners = require("../../src/shared/Data/Banners")
local BattleHost = require("../lib/BattleHost")
local BattleSim = require("../../src/shared/BattleSim")
local CheckIn = require("../../src/shared/Meta/Domains/CheckIn")
local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Fixtures = require("../lib/MetaFixtures")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Mobs = require("../../src/shared/Data/Mobs")
local Moves = require("../../src/shared/Data/Moves")
local Page = require("../../tools/ui/preview/Page")
local Passives = require("../../src/shared/Data/Passives")
local Products = require("../../src/shared/Data/Products")
local Skins = require("../../src/shared/Data/Cosmetics/Upcoming")
local Snapshot = require("../../src/shared/Content/Snapshot")
local StandInArt = require("../../src/shared/Data/StandInArt")
local Units = require("../../src/shared/Data/Units")

local SPRITES = "src/client/Battle/SpriteData"
local CARDS = "docs/02-visuals-and-audio/upcoming-units.md"
local SLOTS = { "ATTACK", "SKILL", "ULT", "CHASE" }
local FRAMES: { [string]: number } = { ATTACK = 6, SKILL = 10, ULT = 14, CHASE = 8 }

local hidden: { [string]: boolean } = {}
for _, id in Units.upcoming do
	hidden[id] = true
end

-- The first upcoming unit anywhere in a table, as a value, a key or a part of a text.
local function mentions(value: any, seen: { [any]: boolean }?): string?
	local known = seen or {}
	if type(value) == "string" then
		for _, id in Units.upcoming do
			if string.find(string.lower(value), id, 1, true) or string.find(value, Units.byId[id].name, 1, true) then
				return id
			end
		end
	elseif type(value) == "table" and not known[value] then
		known[value] = true
		for key, item in value do
			local found = mentions(key, known) or mentions(item, known)
			if found then
				return found
			end
		end
	end
	return nil
end

return function(t)
	t.describe("Upcoming units", function()
		t.it("are in no pool, and no banner ever features or gives one", function()
			for _, id in Units.roster do
				t.expect(hidden[id]).toBe(nil)
			end
			local flags = { FEATURED_BANNER = true, PAID_SUMMON = true }
			for turn = 0, 60 do
				local now = Banners.FEATURED_EPOCH + turn * Banners.FEATURED_SECONDS
				t.expect(mentions(Banners.open(now, flags, false, false))).toBe(nil)
			end
		end)

		t.it("are named in nothing the game hands out, sells or sets up", function()
			for _, name in
				{
					"Arena",
					"Auction",
					"CheckIn",
					"Cosmetics",
					"Crew",
					"Economy",
					"Events",
					"Mobs",
					"Plaza",
					"Products",
					"Quests",
					"Raids",
					"Seasons",
					"Stages",
				}
			do
				local found = mentions((require :: any)(`../../src/shared/Data/{name}`))
				if found then
					error(`Data/{name} mentions {found}`, 0)
				end
			end
			t.expect(mentions(fs.readFile("src/server/DataPrivate/Codes.luau"))).toBe(nil)
		end)

		t.it("can't be exchanged, chosen at check-in or given in any other way", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx, { SUMMON_POINTS = 1e6 })
			for _, id in Units.upcoming do
				local result = Meta.run(p, ctx, "Roster.exchange", { unitId = id }, true)
				t.expect(result.err).toBe("UNKNOWN_UNIT")
				t.expect((pcall(Ledger.addUnit, p, ctx, id, "anything"))).toBe(false)
				t.expect(p.roster[id]).toBe(nil)
			end
			for _ = 1, 7 do
				t.expect(Meta.run(p, ctx, "CheckIn.claim", {}, true).ok).toBe(true)
				t.expect(mentions(CheckIn.view(p, ctx))).toBe(nil)
				ctx.now += 86400
			end
		end)

		t.it("show up on no screen", function()
			for _, screen in { "Units", "Summon", "Shop", "Auction", "Profile", "Team" } do
				local page = Page.new({ state = "everything", stubs = true })
				assert(page:open(screen), `{screen} didn't open`)
				page:step(1)
				local text = table.concat(page:texts(), "\n")
				for _, id in Units.upcoming do
					local name = Units.byId[id].name
					if string.find(string.lower(text), string.lower(name), 1, true) then
						error(`{screen} shows {name}`, 0)
					end
				end
			end
		end)

		t.it("the profile counts units out of those there are to get", function()
			local page = Page.new({ state = "midgame", stubs = true })
			page:open("Profile", { tab = "stats" })
			t.expect(string.find(table.concat(page:texts(), "\n"), `/{#Units.roster}`, 1, true) ~= nil).toBe(true)
		end)

		t.it("count as Rare for as long as they look like an enemy", function()
			for _, id in Units.upcoming do
				t.expect(Units.byId[id].rarity).toBe("RARE")
			end
			for _, id in StandInArt do
				t.expect(Units.byId[id].rarity).toBe("RARE")
			end
		end)

		t.it("can be tried in Studio, in borrowed art", function()
			local ctx = Fixtures.ctx({ previewUnits = true })
			local p = Fixtures.profile(ctx, { SUMMON_POINTS = 1e6 })
			local Manifests = Page.new({}):module("Battle/Manifests")
			for _, id in Units.upcoming do
				t.expect(Banners.obtainable(id, true)).toBe(true)
				t.expect(Meta.run(p, ctx, "Roster.exchange", { unitId = id }, true).ok).toBe(true)
				local art = Manifests.borrowed(id)
				if not art or not fs.isDir(`{SPRITES}/{art.sheet}`) then
					error(`{id} has nothing to wear`, 0)
				end
				t.expect(table.find(StandInArt, id) ~= nil).toBe(true)
			end
		end)

		t.it("play a whole fight on the battle screen in it", function()
			for first = 1, #Units.upcoming, 4 do
				local page = BattleHost.page({ state = "everything" })
				assert(page:open("Battle", { stageId = "s1-05" }), "no battle")
				page:step(1)
				local rig = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
				rig.controls:cancel()
				rig.clock:reset()
				local team = Snapshot.team(table.move(Units.upcoming, first, first + 3, 1, {}))
				local _, log = BattleSim.run(team, Snapshot.team({ "iron_monk", "venom_shade", "gale_ronin" }), first)
				local done = false
				page:run(function()
					rig.player:play(log)
					done = true
				end)
				for _ = 1, 3000 do
					if done then
						break
					end
					page:step(0.1)
				end
				t.expect(done).toBe(true)
				t.expect(page.world.errors).toEqual({})
			end
		end)
	end)

	t.describe("Releasing a unit", function()
		t.it("needs its art first: whoever is out has a stand-in or its own sprites", function()
			for _, id in Units.roster do
				if not table.find(StandInArt, id) and not fs.isDir(`{SPRITES}/{Units.byId[id].visualManifestId}`) then
					error(`{id} is out without sprites in {SPRITES}`, 0)
				end
			end
		end)

		t.it("needs nothing else: moves are staged, skins are ready, the artist has a card", function()
			local MoveStaging = Page.new({}):module("Battle/MoveStaging")
			local cards = fs.readFile(CARDS)
			for _, id in Units.upcoming do
				local unit = Units.byId[id]
				t.expect(Mobs.byId[id]).toBe(nil)
				if not string.find(cards, `\`{id}\``, 1, true) then
					error(`{id} has no card in {CARDS}`, 0)
				end
				for _, slot in SLOTS do
					local move = Moves[(unit.kit :: any)[slot]]
					if not MoveStaging[move.id] then
						error(`{move.id} isn't staged`, 0)
					end
					local hits = if move.hits == 0 then "no hits" else `{move.hits} hit`
					local heading = `: {move.name} — {FRAMES[slot]} frames, {hits}`
					if not string.find(cards, heading, 1, true) then
						error(`{move.id}: no card says "{heading}"`, 0)
					end
				end
				local ready = false
				for _, looks in Skins do
					ready = ready or looks.unit == id
				end
				if not ready then
					error(`{id} has no skins in Data/Cosmetics/Upcoming`, 0)
				end
			end
		end)

		t.it("the skins that wait are complete, and not for sale yet", function()
			for _, looks in Skins do
				t.expect(Units.byId[looks.unit] ~= nil).toBe(true)
				t.expect(looks.recolor.glow == nil and looks.recolor.finisher == nil).toBe(true)
				t.expect(looks.edition.glow ~= nil and looks.edition.finisher ~= nil).toBe(true)
				local turn = math.abs((looks.recolor.shift[1] - looks.edition.shift[1] + 180) % 360 - 180)
				t.expect(turn >= 25).toBe(true)
				for _, look in { looks.recolor, looks.edition } do
					local id = `skin_{looks.unit}_{look.id}`
					local out = not Units.byId[looks.unit].upcoming
					t.expect(Cosmetics.byId[id] ~= nil).toBe(out)
					t.expect(Products.byCosmetic[id] ~= nil).toBe(out)
				end
			end
		end)
	end)

	t.describe("Kit rules (roster-and-kits.md)", function()
		local everyone = table.clone(Units.roster)
		table.move(Units.upcoming, 1, #Units.upcoming, #everyone + 1, everyone)

		t.it("Super Armor is rare, for Legendary and up, and never comes with Taunt", function()
			local armored = 0
			for _, id in everyone do
				local unit = Units.byId[id]
				local passive = Passives[unit.passive]
				if #(passive.immuneComboStates or {}) < 4 then
					continue
				end
				armored += 1
				local rarity = unit.plannedRarity or unit.rarity
				t.expect(rarity == "LEGENDARY" or rarity == "MYTHIC").toBe(true)
				local lists: { any } = { passive.lastStand or {}, passive.onBattleStart or {} }
				for _, slot in SLOTS do
					table.insert(lists, Moves[(unit.kit :: any)[slot]].effects)
				end
				for _, effects in lists do
					for _, effect in effects do
						if effect.op == "TAUNT" then
							error(`{id} has both`, 0)
						end
					end
				end
			end
			t.expect(armored <= math.floor(#everyone * 0.1 + 0.5)).toBe(true)
		end)

		t.it("every launch has somebody to start it and somebody to follow it", function()
			local starts: { [string]: number }, follows: { [string]: number } = {}, {}
			for _, id in everyone do
				for _, slot in SLOTS do
					local move = Moves[(Units.byId[id].kit :: any)[slot]]
					for _, effect in move.effects do
						if effect.op == "COMBO" and slot ~= "CHASE" then
							starts[effect.state :: string] = (starts[effect.state :: string] or 0) + 1
						end
					end
					for _, state in move.triggers or {} do
						follows[state] = (follows[state] or 0) + 1
					end
				end
			end
			for _, state in { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKDOWN", "KNOCKBACK" } do
				t.expect((starts[state] or 0) >= 3 and (follows[state] or 0) >= 5).toBe(true)
			end
		end)
	end)
end
