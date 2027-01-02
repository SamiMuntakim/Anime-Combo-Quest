--!strict
-- The Guild screen and its battle: the real client against the server's real guild
-- rules (tools/ui/preview/Guildhall) and a real replay (tests/lib/BattleHost).

local BattleHost = require("../lib/BattleHost")
local Data = require("../../src/shared/Data/Guilds")
local Page = require("../../tools/ui/preview/Page")

return function(t)
	-- "rich" leads a guild; "at-2-10" has just come far enough for one.
	local function open(state: string, device: string?, params: any?): (Page.Page, any)
		local page = BattleHost.page({ state = state, device = device } :: any)
		page:step(1)
		assert(page:open("Guild", params), "the Guild screen didn't open")
		page:step(1)
		return page, page.server.state.profile
	end
	local function clean(page: Page.Page)
		t.expect(table.concat(page.world.errors, "\n")).toBe("")
		t.expect(table.concat(page:problems(), "\n")).toBe("")
		t.expect(table.concat(page:collisions(), "\n")).toBe("")
	end
	local function tap(page: Page.Page, query: string)
		page:click(query)
		page:step(0.8)
	end

	t.describe("Guild screen", function()
		t.it("every tab and window is clean on every device", function()
			for _, device in { "desktop", "phone", "tablet" } do
				for _, tab in { "week", "members", "top" } do
					clean((open("rich", device, { tab = tab })))
				end
				local page = open("rich", device, { tab = "members" })
				tap(page, "Edit")
				clean(page)
				page = open("at-2-10", device)
				clean(page)
				tap(page, "Create")
				clean(page)
			end
		end)

		t.it("joins, and leaves again", function()
			local page = open("at-2-10")
			tap(page, "Join")
			t.expect(page.server.state.profile.guild.id).toBe("guild4") -- the last in the list
			t.expect(page:has("Attack")).toBe(true)
			tap(page, "MEMBERS")
			tap(page, "Leave")
			tap(page, "Yes")
			t.expect(page.server.state.profile.guild.id).toBe("")
			t.expect(page:has("Wait") and page:has("Create")).toBe(true)
			clean(page)
		end)

		t.it("asks a guild that wants to be asked, and takes it back", function()
			local page = open("at-2-10")
			page:type("Entry", "moon rabbits")
			page:step(0.8)
			tap(page, "Join")
			t.expect(page.server.state.profile.guild.asked).toBe("guild3")
			tap(page, "Cancel")
			t.expect(page.server.state.profile.guild.asked).toBe("")
			clean(page)
		end)

		t.it("makes one", function()
			local page = open("at-2-10")
			local gold = page.server.state.profile.wallet.GOLD
			tap(page, "Create")
			page:type("GuildName.Entry", "Ink Foxes")
			tap(page, "Emblem_paw")
			tap(page, "Send")
			t.expect(page.server.state.profile.guild.id).toBe("guild5")
			t.expect(page.server.state.profile.wallet.GOLD).toBe(gold - Data.COST)
			t.expect(page.server.guilds.records.guild5.emblem).toBe("paw")
			clean(page)
		end)

		t.it("collects, and lets a player in", function()
			local page = open("rich")
			local gold = page.server.state.profile.wallet.GOLD
			tap(page, "Collect")
			t.expect(page.server.state.profile.wallet.GOLD > gold).toBe(true)
			page:module("UI/Overlay").closeAll()
			page:step(0.6)
			t.expect(page:has("Collect")).toBe(false)
			tap(page, "MEMBERS")
			tap(page, "SayYES")
			t.expect(page.server.guilds.records.guild1.members["900"] ~= nil).toBe(true)
			tap(page, "Member242.Manage") -- the officer
			clean(page)
			tap(page, "Officer")
			clean(page)
		end)

		t.it("fights the boss and adds the damage", function()
			local page = open("rich")
			tap(page, "Attack")
			page:step(2)
			page:click("Speed")
			for _ = 1, 600 do
				page:step(0.5)
				if page:has("Results") then
					break
				end
			end
			page:step(3)
			t.expect(page:has("Results") and page:has("Damage")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			tap(page, "TO THE GUILD")
			page:step(1)
			t.expect(page.server.state.profile.guild.battle).toBe(nil)
			tap(page, "Attack") -- only tells when the next one is
			t.expect(page:has("Results")).toBe(false)
			clean(page)
		end)
	end)
end
