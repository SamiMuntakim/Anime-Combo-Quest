--!strict
-- The Raid screen and its battles: the real client against the server's real raid
-- rules (tools/ui/preview/Party) and real replays (tests/lib/BattleHost).

local BattleHost = require("../lib/BattleHost")
local Page = require("../../tools/ui/preview/Page")
local Party = require("../../tools/ui/preview/Party")
local RaidRoom = require("../../src/server/Lib/RaidRoom")
local Raids = require("../../src/shared/Data/Raids")

return function(t)
	-- `setup` runs before the client starts; nobody else does anything by itself.
	local function open(setup: ((party: any, profile: any) -> ())?, device: string?): (Page.Page, any)
		local page = BattleHost.page({ state = "rich", device = device } :: any)
		local party = page.server.party
		party.quiet = true
		party.state = RaidRoom.new(Raids :: any)
		if setup then
			setup(party, page.server.state.profile)
		end
		page:step(1)
		assert(page:open("Raid"), "the Raid screen didn't open")
		page:step(1)
		return page, party
	end

	-- A raid of ours that has begun, with `friends` in it.
	local function begun(party: any, friends: number, now: number)
		RaidRoom.create(party.state, "r", "raid_limitless_frost", "NORMAL", party:me())
		for i = 1, friends do
			RaidRoom.join(party.state, "r", Party.friend(i))
		end
		for _, member in party:room().members do
			member.ready = true
		end
		RaidRoom.start(party.state, Party.ME, function()
			return 12
		end, now)
	end

	local function fight(friends: number, device: string?): (Page.Page, any)
		local page, party = open(nil, device)
		begun(party, friends, page.world:now())
		page:step(1)
		return page, party
	end

	local function finish(page: Page.Page)
		page:click("Speed")
		for _ = 1, 600 do
			page:step(0.5)
			if page:has("Results") then
				page:step(3)
				return
			end
		end
		error("the battle never ended")
	end

	local function clean(page: Page.Page)
		t.expect(table.concat(page.world.errors, "\n")).toBe("")
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end

	t.describe("Raid screen", function()
		t.it("is closed while the flag is off", function()
			local page = BattleHost.page({ state = "midgame" })
			t.expect(page:open("Raid")).toBe(false)
		end)

		t.it("every state is clean on every device", function()
			for _, device in { "desktop", "phone", "tablet" } do
				local page, party = open(function(party)
					RaidRoom.create(party.state, "a", "raid_limitless_frost", "HARD", Party.friend(1))
				end, device)
				t.expect(page:has("Party")).toBe(true)
				clean(page)
				page:click("Rules")
				page:step(0.6)
				t.expect(page:has("Rule1")).toBe(true)
				clean(page)

				page = fight(3, device)
				t.expect(page:has("BossBar") and page:has("Person4") and page:has("Attack")).toBe(true)
				clean(page)

				page, party = open(function(party)
					RaidRoom.create(party.state, "r", "raid_limitless_frost", "NORMAL", party:me())
					RaidRoom.join(party.state, "r", Party.friend(1))
				end, device)
				t.expect(page:has("Start") and page:has("OpenSpot")).toBe(true)
				clean(page)
				party:room().members[2].ready = true
				page:step(1)
				page:click("Start")
				page:step(1)
				party:hit(party:room().members[2], 1000000, 14, page.world:now())
				page:step(3)
				t.expect(page:has("Person2") and page:has("Reward")).toBe(true)
				clean(page)
			end
		end)

		t.it("a friend's raid can be joined, and left", function()
			local page, party = open(function(party)
				RaidRoom.create(party.state, "a", "raid_limitless_frost", "HARD", Party.friend(1))
			end)
			page:click("Join")
			page:step(1)
			t.expect(#party:room().members).toBe(2)
			page:click("Ready")
			page:step(1)
			t.expect(page:has("READY!")).toBe(true)
			page:click("Leave")
			page:step(1)
			t.expect(party:room()).toBe(nil)
			t.expect(page:has("Parties")).toBe(true)
			clean(page)
		end)

		t.it("cheers show up at the one who sent them", function()
			local page, party = fight(1)
			RaidRoom.cheer(party.state, Party.friend(1).userId, "FIRE")
			page:step(0.8)
			t.expect(page:has("Person2.Bubble")).toBe(true)
			clean(page)
		end)

		t.it("without units left there is nothing to press, only kind words", function()
			local page, party = fight(1)
			local member = party:room().members[1]
			for id in page.server.state.profile.roster do
				table.insert(member.spent, id)
			end
			page:step(1)
			t.expect(page:has("Attack")).toBe(false)
			t.expect(page:has("All your units have fought. Great work! Send some cheers while the others finish."))
				.toBe(true)
			clean(page)
		end)
	end)

	t.describe("Raid battles", function()
		t.it("alone from the hall to the reward", function()
			local page, party = open()
			page:click("NORMAL.Open")
			page:step(1)
			page:click("Start") -- GO ALONE
			page:step(1)
			local room = party:room()
			t.expect(room.phase).toBe("FIGHT")
			page:click("Attack")
			page:step(1)
			finish(page)
			t.expect(room.max - room.hp > 0).toBe(true)
			t.expect(room.members[1].damage).toBe(room.max - room.hp)
			clean(page)

			page:click("Raid") -- TO THE RAID
			page:step(1)
			t.expect(page:has("BossBar") or page:has("Reward")).toBe(true)
			t.expect(#room.members[1].spent > 0).toBe(true)
			if room.phase == "FIGHT" then
				page:click("Done")
				page:step(2)
			end
			t.expect(room.phase).toBe("OVER")
			t.expect(page:has("Got1")).toBe(true)
			t.expect(page.server.state.profile.raid.done).toBe(1)
			clean(page)
			page:click("Next")
			page:step(1)
			t.expect(page:has("Parties")).toBe(true)
		end)

		t.it("a battle that was cut off goes on with the same boss", function()
			local page, party = fight(1)
			-- What a client asked for that then crashed.
			local begun: any = page.server:handle(page.world, "Battle.begin", { stageId = "raid-1" })
			party:hit(party:room().members[2], 3000, 5, page.world:now())
			page:step(1)
			t.expect(page:has("Your battle is waiting")).toBe(true)
			clean(page)
			page:click("Attack")
			page:step(1)
			t.expect(party:room().members[1].battle.ticket.battleId).toBe(begun.data.battleId)
			finish(page)
			t.expect(party:room().members[1].damage > 0).toBe(true)
			t.expect(party:room().members[1].battle).toBe(nil)
			clean(page)
		end)

		t.it("walking out asks first, and spends the team", function()
			local page, party = fight(1)
			page:click("Attack")
			page:step(3)
			page:click("Pause")
			page:step(0.4)
			page:click("Leave")
			page:step(0.4)
			t.expect(page:has("LEAVE BATTLE?")).toBe(true)
			page:click("LEAVE")
			page:step(1)
			local member = party:room().members[1]
			t.expect(member.battle).toBe(nil)
			t.expect(member.damage).toBe(0)
			t.expect(#member.spent > 0).toBe(true)
			t.expect(page:has("BossBar")).toBe(true)
			clean(page)
		end)
	end)

	t.describe("Raid news", function()
		t.it("is told on other screens, and marks the button", function()
			local page, party = fight(1)
			page:run(function()
				page:module("App/Router").home()
			end)
			page:step(1)
			t.expect(page:module("App/Ready").check("Raid")).toBe(true)
			party:hit(party:room().members[2], 1234, 5, page.world:now())
			page:step(0.8)
			t.expect(page:has(`{Party.friend(1).name} hit Limitless Frost for 1,234!`)).toBe(true)
			clean(page)
		end)
	end)
end
