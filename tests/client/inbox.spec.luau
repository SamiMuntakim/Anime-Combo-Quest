--!strict
-- The inbox: opening gifts, collecting what waited, and nothing to do.

local GearData = require("../../src/shared/Data/Gear")
local Page = require("../../tools/ui/preview/Page")

local LANTERN = "skin_orange_fox_ninja_lantern"

local function inbox(state: string, mail: { any }, edit: ((any) -> ())?): Page.Page
	local page = Page.new({
		state = state,
		edit = function(player)
			for _, item in mail do
				item.at = player.now
			end
			player.profile.commerce.inbox = mail
			if edit then
				edit(player)
			end
		end,
	})
	page:open("Inbox")
	page:step(0.5)
	return page
end

local function gift(): any
	return {
		id = "gift",
		kind = "GIFT",
		title = "A gift from MoonRunner",
		body = "Lantern Fox. Open it to get it.",
		skuId = "SKIN_EDITION_ORANGE_FOX_NINJA_LANTERN",
		fromName = "MoonRunner",
	}
end

local function gear(): any
	return {
		id = "gear",
		kind = "SYSTEM",
		title = "Your gear bag was full",
		body = "Make some room, then collect this.",
		reward = { gear = { { defId = GearData.order[1] } } },
	}
end

local function notice(): any
	return {
		id = "notice",
		kind = "REFUND_NOTICE",
		title = "A purchase was refunded",
		body = "Firefly Aura was refunded by Roblox, so it was taken back.",
	}
end

return function(t)
	t.describe("Inbox", function()
		t.it("opens a gift, says who it is from, and puts it on", function()
			local page = inbox("rich", { gift(), notice() })
			t.expect(page:has("A GIFT FROM MOONRUNNER")).toBe(true)
			t.expect(page:has("ClaimAll")).toBe(false) -- only one thing to open
			page:click("Mail_gift.Claim")
			local profile = page.server.state.profile
			t.expect(profile.cosmetics[LANTERN] ~= nil).toBe(true)
			page:click("PutOn")
			t.expect(profile.roster.orange_fox_ninja.skin).toBe(LANTERN)
			t.expect(page:has("Mail_gift")).toBe(false)
			page:click("Mail_notice.Claim")
			t.expect(page:has("ALL CAUGHT UP!")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("explains the voucher when the gift was already owned", function()
			local page = inbox("everything", { gift() })
			page:click("Mail_gift.Claim")
			t.expect(page:has("You already had this, so you got 1 voucher for the shop!")).toBe(true)
			t.expect(page.server.state.profile.commerce.vouchers.EDITION).toBe(1)
		end)

		t.it("opens a gifted pass, and it works at once", function()
			local vip = gift()
			vip.skuId, vip.body, vip.purchaseId = "PASS_VIP", "VIP. Open it to get it.", "g"
			local page = inbox("rich", { vip })
			t.expect(page:module("App/Ready").check("Inbox")).toBe(true)
			page:click("Mail_gift.Claim")
			t.expect(page:has("A GIFT FROM MOONRUNNER")).toBe(true)
			t.expect(page:module("App/Store").session.passes.PASS_VIP).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:click("PutOn")
			t.expect(page.server.state.profile.equipped.FRAME).toBe("frame_vip")
		end)

		t.it("names passes among other things when everything is collected", function()
			local vip = gift()
			vip.id, vip.skuId, vip.purchaseId = "vip", "PASS_SPEED_3X", "g"
			local page = inbox("rich", { gift(), vip })
			page:click("ClaimAll")
			page:step(0.5)
			t.expect(page:has("Also yours: 3x Speed.")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("collects everything at once and leaves the notices", function()
			local page = inbox("rich", { gift(), gear(), notice() })
			page:click("ClaimAll")
			page:step(0.5)
			t.expect(#page.server.state.profile.commerce.inbox).toBe(1)
			t.expect(page:has("FROM YOUR INBOX")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("keeps gear waiting while the bag is full", function()
			local page = inbox("rich", { gift(), gear() }, function(player)
				local gearList = player.profile.gear
				local _, one = next(gearList)
				for i = 1, 200 do
					gearList["extra" .. i] = table.clone(one)
				end
			end)
			page:click("ClaimAll")
			page:step(0.5)
			local left = page.server.state.profile.commerce.inbox
			t.expect(#left).toBe(1)
			t.expect(left[1].id).toBe("gear")
			t.expect(page:has("Your gear bag is full, so some gear is still waiting.")).toBe(true)
		end)

		t.it("is friendly when empty", function()
			local page = inbox("midgame", {})
			t.expect(page:has("ALL CAUGHT UP!")).toBe(true)
			t.expect(page:has("ClaimAll")).toBe(false)
		end)
	end)
end
