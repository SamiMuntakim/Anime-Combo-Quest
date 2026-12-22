--!strict
-- The Codes screen: what it says for a good code, a bad one and none.

local Page = require("../../tools/ui/preview/Page")

local function open(): any
	local page = Page.new({ stubs = true })
	page.server.ctx.findCode = function(code: string): any
		return if string.upper(code) == "FIRSTCHAIN"
			then { id = "FIRSTCHAIN", lastDay = { 2099, 1, 1 }, reward = { resources = { GOLD = 1000 } } }
			else nil
	end
	page:open("Codes")
	return page
end

local function says(page: any): string
	return page:find("Says").Text
end

return function(t)
	t.describe("Codes screen", function()
		t.it("gives the gift, lists the code and empties the box", function()
			local page = open()
			local p = page.server.state.profile
			local gold = p.wallet.GOLD
			page:type("TextInput.Entry", "firstchain")
			t.expect(p.wallet.GOLD).toBe(gold + 1000)
			page:step(0.6)
			page:click("Ok")
			t.expect(page:has("FIRSTCHAIN")).toBe(true)
			t.expect(string.find(says(page), "worked", 1, true) ~= nil).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:type("TextInput.Entry", "FIRSTCHAIN")
			t.expect(p.wallet.GOLD).toBe(gold + 1000)
			t.expect(says(page)).toBe(page:module("App/Text").error("CODE_USED"))
		end)

		t.it("explains a wrong code and keeps what was typed", function()
			local page = open()
			page:type("TextInput.Entry", "NOPE")
			t.expect(says(page)).toBe(page:module("App/Text").error("UNKNOWN_CODE"))
			t.expect(page:has("NOPE")).toBe(true)
		end)

		t.it("asks for a code when the box is empty", function()
			local page = open()
			local before = #page.server.requests
			page:click("Redeem")
			t.expect(string.find(says(page), "Type a code first", 1, true) ~= nil).toBe(true)
			t.expect(#page.server.requests).toBe(before)
		end)
	end)
end
