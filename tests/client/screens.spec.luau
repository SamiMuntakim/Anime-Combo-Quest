--!strict
-- Opens every screen as every kind of player and fails on errors, text that
-- doesn't fit, and buttons that are off the canvas or too small. A new screen is
-- covered as soon as its module exists.

local roblox = require("@lune/roblox")

local Page = require("../../tools/ui/preview/Page")
local States = require("../../tools/ui/preview/States")

-- Screens that need to be told what to show.
local PARAMS: { [string]: { [string]: any } } = {
	Battle = { stageId = "s1-01" },
}

local UDim2 = roblox.UDim2

return function(t)
	t.describe("Screens", function()
		t.it("notices what is wrong with a bad screen", function()
			local page = Page.new({ stubs = true })
			page:open("Settings")
			local Kit, body = page:module("UI"), page:find("Body")
			page:run(function()
				Kit.button(body, { Name = "Away", text = "AWAY", Position = UDim2.fromOffset(900, 0) })
				Kit.button(body, { Name = "Tiny", Size = UDim2.fromOffset(30, 30) })
				Kit.heading(body, "FAR TOO LONG FOR THIS", { Name = "Long", Size = UDim2.fromOffset(60, 20) })
				error("broken on purpose")
			end)
			local all = table.concat(page:problems(), "\n")
			for _, expected in
				{ "off the canvas: %S*Away", "too small: %S*Tiny", "spills: %S*Long", "broken on purpose" }
			do
				t.expect(string.match(all, expected) ~= nil).toBe(true)
			end
		end)

		for _, state in States.order do
			for _, device in { "desktop", "phone" } do
				t.it(`all open cleanly: {state}, {device}`, function()
					local page = Page.new({ state = state, device = device })
					local found = {}
					for _, id in page:module("Screens").list() do
						if id == "Home" or page:open(id, PARAMS[id]) then
							for _, problem in page:problems() do
								table.insert(found, `{id}: {problem}`)
							end
							table.clear(page.world.errors)
							table.clear(page.world.warnings)
							page:run(page:module("App/Router").home)
							page:step(0.6)
						end
					end
					t.expect(table.concat(found, "\n")).toBe("")
				end)
			end
		end

		t.it("the hub fits with every button on it", function()
			for _, state in States.order do
				for device in Page.DEVICES do
					local page = Page.new({ state = state, device = device, stubs = true })
					t.expect(table.concat(page:problems(), "\n")).toBe("")
				end
			end
		end)
	end)
end
