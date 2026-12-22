--!strict
-- The Event screen in every phase: stages, quests, the token shop, and nothing.

local Events = require("../../src/shared/Data/Events")
local Page = require("../../tools/ui/preview/Page")

local DAY = 86400

local function open(now: number, params: any?, edit: ((any) -> ())?): any
	local page = Page.new({ state = "everything", stubs = true, now = now, edit = edit })
	page:open("Event", params)
	return page
end

return function(t)
	t.describe("Event screen", function()
		t.it("shows every event cleanly, from first stage to shop", function()
			for _, event in Events.list do
				for _, tab in { "stages", "quests", "shop" } do
					local page = open(event.startsAt + 2 * DAY, { tab = tab })
					t.expect(page:has(event.name) or page:has(string.upper(event.name))).toBe(true)
					t.expect(table.concat(page:problems(), "\n")).toBe("")
				end
			end
		end)

		t.it("opens a stage in the battle flow", function()
			local page = open(Events.list[1].startsAt + 2 * DAY)
			local asked: any = nil
			page:module("App/Router").changed:connect(function(id, params)
				asked = { id = id, stageId = params.stageId }
			end)
			page:click("Stage4")
			page:click("Fight")
			t.expect(asked).toEqual({ id = "Stages", stageId = "event-4" })
		end)

		t.it("buys as many as chosen", function()
			local page = open(Events.list[1].startsAt + 2 * DAY, { tab = "shop" })
			local p = page.server.state.profile
			local tokens, gold = p.event.tokens, p.wallet.GOLD
			page:click("Item_pack_gold")
			page:click("More")
			page:click("Buy")
			local pack
			for _, item in Events.list[1].shop do
				if item.id == "pack_gold" then
					pack = item
				end
			end
			t.expect(p.event.tokens).toBe(tokens - 2 * pack.cost)
			t.expect(p.wallet.GOLD).toBe(gold + 2 * pack.reward.resources.GOLD)
		end)

		t.it("keeps the shop open after the stages close", function()
			local page = open(Events.list[1].endsAt + DAY)
			t.expect(page:has("Fight")).toBe(false)
			t.expect(page:has("stages")).toBe(false)
			t.expect(page:has("Buy") or page:has("Owned")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("notices when the stages close while it is open", function()
			local page = open(Events.list[1].endsAt - 5)
			t.expect(page:has("Fight")).toBe(true)
			page:step(8)
			t.expect(page:has("Fight")).toBe(false)
		end)

		t.it("can't be opened when no event runs or the feature is off", function()
			local quiet = open(Events.list[1].startsAt - 5 * DAY)
			t.expect(quiet:module("Screens").canOpen("Event")).toBe(false)
			t.expect(quiet:has("Screens.Event")).toBe(false)
			local off = open(Events.list[1].startsAt + DAY, nil, function(state)
				state.flags.EVENTS = false
			end)
			t.expect(off:has("Screens.Event")).toBe(false)
		end)
	end)
end
