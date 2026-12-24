--!strict
-- Raids, one player's side: the calendar, teams, tickets, and paying once.

local Autoplay = require("../lib/Autoplay")
local Calendar = require("../../src/shared/Meta/Calendar")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Gear = require("../../src/shared/Data/Gear")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Quests = require("../../src/shared/Meta/Domains/Quests")
local Raid = require("../../src/shared/Meta/Domains/Raid")
local Raids = require("../../src/shared/Data/Raids")
local Replay = require("../../src/shared/Meta/Replay")

local OPENS = Ftue.opensAt("RAIDS") :: string -- the stage that opens them

local EXTRA = { "gale_ronin", "flame_fist", "iron_monk", "venom_shade", "lotus_sage" }

-- Someone who can raid: four units in Team 1 and five more at home.
local function player(ctx: any): any
	local p = Fixtures.profile(ctx)
	p.ftue.step = "DONE"
	p.story.stars[OPENS] = 1
	for _, id in EXTRA do
		Ledger.addUnit(p, ctx, id, "summon")
	end
	table.clear(ctx.log)
	return p
end

local function settle(p: any, ctx: any, id: string, edit: { [string]: any }?): any
	local args: any = { raidId = id, boss = "raid_basalt", difficulty = "NORMAL", tier = "HERO", won = true, party = 4 }
	for key, value in edit or {} do
		args[key] = value
	end
	return (Meta.run(p, ctx, "Raid.settle", args))
end

local function begin(p: any, ctx: any, stageId: string, spent: { string }?): any
	return (
		Meta.run(p, ctx, "Raid.begin", {
			stageId = stageId,
			battleId = "b1",
			seed = 5,
			raidId = "r1",
			boss = "raid_wildroot",
			difficulty = "HARD",
			hp = 40000,
			max = 60000,
			spent = spent or {},
		})
	)
end

return function(t)
	t.describe("Raid bosses of the week", function()
		t.it("take turns, one a week from Monday to Sunday", function()
			local monday = Calendar.nextWeek(Fixtures.NOW)
			local seen = {}
			for week = 0, #Raids.ROTATION - 1 do
				local boss = Raids.boss(monday + week * Calendar.WEEK)
				seen[boss.id] = true
				t.expect(Raids.boss(monday + (week + 1) * Calendar.WEEK - 1)).toBe(boss)
				t.expect(Raids.boss(monday, week)).toBe(boss)
			end
			for id in Raids.bosses do
				assert(seen[id], `{id} never comes`)
			end
		end)

		t.it("have more HP for more players, but less for each of them", function()
			for _, boss in Raids.ROTATION do
				for _, difficulty in Raids.DIFFICULTIES do
					for party = 2, Raids.SIZE do
						local now, before = Raids.pool(boss, difficulty, party), Raids.pool(boss, difficulty, party - 1)
						assert(now > before and now / party < before / (party - 1), `{boss.id} {difficulty.id} {party}`)
					end
				end
			end
		end)
	end)

	t.describe("Raid teams", function()
		t.it("leave out units that have fought", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			t.expect(Raid.lineup(p, 1, {})).toEqual(Fixtures.TEAM)
			t.expect(Raid.lineup(p, 1, { "crimson_crow", "yellow_flash" }))
				.toEqual({ "lightning_avenger", "orange_fox_ninja" })
			t.expect(Raid.unitsLeft(p, Fixtures.TEAM)).toBe(#EXTRA)
			local rest = Raid.lineup(p, 0, Fixtures.TEAM)
			t.expect(#rest).toBe(4)
			for _, id in rest do
				assert(table.find(EXTRA, id), id)
			end
		end)

		t.it("offer each different team once", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			p.teams.presets[2] = { name = "Copy", slots = table.clone(Fixtures.TEAM) }
			p.teams.presets[3] = { name = "Empty", slots = { "", "", "", "" } }
			p.teams.presets[4] = { name = "Waves", slots = { "iron_monk", "", "flame_fist", "" } }
			p.teams.active = 4
			local names = {}
			for i, lineup in Raid.lineups(p, {}) do
				names[i] = lineup.name
			end
			t.expect(names[1]).toBe("Waves")
			t.expect(table.find(names, "Copy")).toBe(nil)
			t.expect(table.find(names, "Empty")).toBe(nil)
			t.expect(#Raid.lineups(p, Raid.lineup(p, 0, {}))).toBe(#names)
			local all = {}
			for id in p.roster do
				table.insert(all, id)
			end
			t.expect(#Raid.lineups(p, all)).toBe(0)
		end)
	end)

	t.describe("Raid battles", function()
		t.it("begin against the boss as it is now", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			local result = begin(p, ctx, "raid-1")
			t.expect(result.err).toBe(nil)
			local ticket = result.data
			t.expect(#ticket.teamA).toBe(4)
			t.expect(ticket.teamB[1].startHp).toBe(40000)
			t.expect(ticket.teamB[1].stats.hp).toBe(60000)
			t.expect(ticket.mode.name).toBe("Lady Wildroot")
			local outcome: any = Replay.run(ticket, Autoplay(ticket))
			t.expect(outcome.ok).toBe(true)
			t.expect(outcome.rounds <= Raids.ROUNDS).toBe(true)
		end)

		t.it("are refused when closed, locked or without units", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			t.expect(begin(p, ctx, "raid-9").err).toBe("EMPTY_TEAM")
			t.expect(begin(p, ctx, "raid-x").err).toBe("BAD_ARGS")
			t.expect(begin(p, ctx, "raid-1", Fixtures.TEAM).err).toBe("EMPTY_TEAM")
			local all = {}
			for id in p.roster do
				table.insert(all, id)
			end
			t.expect(begin(p, ctx, "raid-0", all).err).toBe("NO_UNITS_LEFT")
			p.story.stars[OPENS] = nil
			t.expect(begin(p, ctx, "raid-1").err).toBe("RAID_LOCKED")
			ctx.flags.RAIDS = false
			t.expect(begin(p, ctx, "raid-1").err).toBe("FEATURE_OFF")
		end)

		t.it("can't be asked for by a client", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			for name, action in Raid.actions do
				t.expect(action.internal).toBe(true)
				t.expect((Meta.run(p, ctx, `Raid.{name}`, {}, true)).err).toBe("UNKNOWN_ACTION")
			end
		end)
	end)

	t.describe("Raid rewards", function()
		t.it("have a generous floor", function()
			t.expect(Raid.tier(0, 10000).id).toBe("HELPER")
			t.expect(Raid.tier(4000, 10000).id).toBe("FIGHTER")
			t.expect(Raid.tier(8000, 10000).id).toBe("HERO")
			t.expect(Raid.tier(0, 0).id).toBe("HERO") -- nobody dealt anything
			for _, tier in Raids.TIERS do
				assert(tier.share >= 0.7, tier.id)
			end
		end)

		t.it("pay a raid once", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			local normal = Raids.difficulties.NORMAL
			local first = settle(p, ctx, "r1")
			t.expect(first.err).toBe(nil)
			local own, kill = normal.reward.resources :: any, normal.kill.resources :: any
			t.expect(p.wallet.GOLD).toBe(own.GOLD + kill.GOLD)
			t.expect(p.wallet.GEAR_ORE).toBe(own.GEAR_ORE + kill.GEAR_ORE)
			t.expect(p.wallet.FREE_GEMS).toBe(20)
			t.expect(settle(p, ctx, "r1").err).toBe("ALREADY_CLAIMED")
			t.expect(p.wallet.GOLD).toBe(own.GOLD + kill.GOLD)
			t.expect(p.counters.life.values.RAIDS_WON).toBe(1)
			t.expect(p.counters.life.values.RAIDS_TOGETHER).toBe(1)
		end)

		t.it("pay three raids a day, and gems once a week for each difficulty", function()
			local ctx = Fixtures.ctx({ now = Calendar.nextWeek(Fixtures.NOW) })
			local p = player(ctx)
			for i = 1, 4 do
				local result = settle(p, ctx, `r{i}`, { party = 1 })
				t.expect(result.data.rewarded).toBe(i <= 3)
				t.expect(result.data.left).toBe(math.max(0, 3 - i))
				t.expect(result.data.weekly == true).toBe(i == 1)
			end
			t.expect(p.wallet.FREE_GEMS).toBe(20)
			t.expect(p.counters.life.values.RAIDS_WON).toBe(4) -- helping still counts
			t.expect(p.counters.life.values.RAIDS_TOGETHER).toBe(nil)

			ctx.now += Calendar.DAY
			t.expect(Raid.rewardsLeft(p, ctx)).toBe(3)
			t.expect(settle(p, ctx, "r5", { difficulty = "HARD" }).data.weekly).toBe(true)
			t.expect(p.cosmetics.title_giant_toppler ~= nil).toBe(true)
			t.expect(settle(p, ctx, "r6").data.weekly).toBe(false)
			ctx.now += Calendar.WEEK
			t.expect(settle(p, ctx, "r7").data.weekly).toBe(true)
			t.expect(Raid.rewardsLeft(p, ctx)).toBe(2) -- days off don't add up
		end)

		t.it("give the boss's Masterwork item once a day, for Extreme", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			t.expect(settle(p, ctx, "r1", { difficulty = "EXTREME", won = false }).data.gear).toBe(false)
			t.expect(settle(p, ctx, "r2", { difficulty = "EXTREME" }).data.gear).toBe(true)
			t.expect(settle(p, ctx, "r3", { difficulty = "EXTREME" }).data.gear).toBe(false)
			local count = 0
			for _, item in p.gear do
				count += 1
				local slot = if Calendar.day(ctx.now) % 2 == 0 then "weapon" else "charm"
				t.expect(item.defId).toBe(`{slot}_snail_masterwork`)
			end
			t.expect(count).toBe(1)
			-- The other half of the set comes the next day.
			ctx.now += Calendar.DAY
			settle(p, ctx, "r4", { difficulty = "EXTREME" })
			local worn = {}
			for _, item in p.gear do
				table.insert(worn, item.defId)
			end
			t.expect(Gear.setOf(worn[1], worn[2]).id).toBe("snail")
		end)

		t.it("give the boss's pet with the first Extreme win of a week, and its title for Ultra", function()
			local ctx = Fixtures.ctx({ now = Calendar.nextWeek(Fixtures.NOW) })
			local p = player(ctx)
			local function pets(): number
				local count = 0
				for _, pet in p.pets.owned do
					count += if pet.petId == Raids.bosses.raid_basalt.pet then 1 else 0
				end
				return count
			end
			local before = pets()
			settle(p, ctx, "r1", { difficulty = "HARD" })
			t.expect(pets()).toBe(before)
			settle(p, ctx, "r2", { difficulty = "EXTREME" })
			t.expect(pets()).toBe(before + 1)
			settle(p, ctx, "r3", { difficulty = "EXTREME" })
			t.expect(pets()).toBe(before + 1)
			t.expect(p.cosmetics.title_raid_basalt).toBe(nil)
			ctx.now += Calendar.WEEK
			settle(p, ctx, "r4", { difficulty = "EXTREME" })
			t.expect(pets()).toBe(before + 2) -- another one, to grow the first
			settle(p, ctx, "r5", { difficulty = "ULTRA" })
			t.expect(p.cosmetics.title_raid_basalt ~= nil).toBe(true)
		end)

		t.it("give the same item as Astral for Ultra, and no gems", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			t.expect(settle(p, ctx, "r1", { difficulty = "ULTRA" }).data.gear).toBe(true)
			for _, item in p.gear do
				t.expect(string.match(item.defId, "_snail_astral$") ~= nil).toBe(true)
			end
			t.expect(p.wallet.FREE_GEMS).toBe(0)
			t.expect(Raids.drop(Raids.bosses.raid_basalt, Raids.difficulties.HARD, 0)).toBe(nil)
		end)

		t.it("pay taking part when the boss got away", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			local result = settle(p, ctx, "r1", { won = false, tier = "HELPER" })
			local whole = (Raids.difficulties.NORMAL.reward.resources :: any).GOLD
			t.expect(p.wallet.GOLD).toBe(math.ceil(whole * 0.7))
			t.expect(p.wallet.FREE_GEMS).toBe(0)
			t.expect(result.data.weekly).toBe(false)
			t.expect(p.counters.life.values.RAIDS_WON).toBe(nil)
		end)

		t.it("still arrive after raids were switched off", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			ctx.flags.RAIDS = false
			t.expect(settle(p, ctx, "r1").ok).toBe(true)
		end)

		t.it("remember only the last few raids", function()
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			for i = 1, 30 do
				settle(p, ctx, `r{i}`)
			end
			t.expect(#p.raid.paid).toBe(12)
			t.expect(settle(p, ctx, "r30").err).toBe("ALREADY_CLAIMED")
		end)
	end)

	t.describe("Raid achievements", function()
		t.it("are hidden until raids are open", function()
			local function shown(p: any, ctx: any): boolean
				for _, view in Quests.view(p, ctx).achievements do
					if view.counter == "RAIDS_WON" then
						return true
					end
				end
				return false
			end
			local ctx = Fixtures.ctx()
			local p = player(ctx)
			t.expect(shown(p, ctx)).toBe(true)
			ctx.flags.RAIDS = false
			t.expect(shown(p, ctx)).toBe(false)
		end)
	end)
end
