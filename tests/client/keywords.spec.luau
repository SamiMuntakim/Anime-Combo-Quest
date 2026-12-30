--!strict
-- Keywords in the texts about moves and items: found, coloured, and explained on a hover
-- or a tap, in the menus and in a battle.

local BattleHost = require("../lib/BattleHost")
local Page = require("../../tools/ui/preview/Page")

return function(t)
	local function ids(page: Page.Page, text: string): string
		local out = {}
		for _, mark in page:module("Battle/Keywords").find(text) do
			table.insert(out, `{mark.id}={string.sub(text, mark.from, mark.to)}`)
		end
		return table.concat(out, " ")
	end
	local function clean(page: Page.Page)
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end
	local function hover(page: Page.Page, node: any, on: boolean)
		require("../../tools/ui/preview/Instances").fire(node, if on then "MouseEnter" else "MouseLeave", 0, 0)
		page:step(0.05)
	end

	t.describe("Keywords", function()
		t.it("finds them however they are written, and leaves ordinary words alone", function()
			local page = Page.new({ state = "midgame" })
			t.expect(ids(page, "+20% damage to Burning enemies.")).toBe("BURN=Burning")
			t.expect(ids(page, "Gives Attack Up, then Lifeline")).toBe("ATTACK_UP=Attack Up LIFELINE=Lifeline")
			t.expect(ids(page, "KNOCKBACK, Shields your team")).toBe("KNOCKBACK=KNOCKBACK SHIELD=Shields")
			t.expect(ids(page, "The next hit marks a slow Marksman")).toBe("")
		end)

		t.it("explains every status there is", function()
			local page = Page.new({ state = "midgame" })
			local Keywords = page:module("Battle/Keywords")
			for id in page:module("Battle/Theme").STATUS do
				if id ~= "TRICK" then -- an enemy's own passive says what it does itself
					t.expect(type(Keywords.info(id).text)).toBe("string")
				end
			end
		end)

		t.it("a menu explains one on a hover, and on a tap until the next", function()
			local page = Page.new({ state = "everything" })
			page:open("Units", { unitId = "crimson_crow", tab = "kit" })
			local spot = page:find("Keyword_SILENCE")
			hover(page, spot, true)
			t.expect(page:has("No Skill and no Ult. Attacks and chases still work.")).toBe(true)
			hover(page, spot, false)
			t.expect(page:has("Tip")).toBe(false)
			page:click("Keyword_SILENCE")
			t.expect(page:has("Tip")).toBe(true)
			clean(page)
			page:click("Catcher")
			t.expect(page:has("Tip")).toBe(false)
		end)

		t.it("a battle explains those in the line about a move", function()
			local page = BattleHost.page({
				state = "everything",
				edit = function(state: any)
					state.profile.settings.autoBattle = false
					state.profile.settings.storyScenes = false
				end,
			})
			page:open("Battle", { stageId = "s1-05" })
			page:step(4)
			local controls = page:module("Screens/Battle/Rig").mount(page:find("Battle")).controls
			controls:say("Burn (30%) - HIGH FLOAT")
			page:step(0.1)
			local spots = controls.words:GetChildren()
			t.expect(#spots).toBe(2)
			local at = spots[1].AbsolutePosition + spots[1].AbsoluteSize / 2
			page.world.services.UserInputService.InputBegan:Fire({
				UserInputType = page:module("UI/Theme")
					and require("../../tools/ui/preview/Instances").Enum.UserInputType.Touch,
				Position = { X = at.X, Y = at.Y, Z = 0 },
			}, false)
			page:step(0.1)
			local tip = page:find("StatusTip")
			t.expect(tip.Visible).toBe(true)
			t.expect(page:has("Burn")).toBe(true)
		end)
	end)
end
