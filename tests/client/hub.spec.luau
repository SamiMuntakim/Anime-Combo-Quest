--!strict
-- The hub on a simulated client: walking, stations, the people around us, and
-- the buttons that make walking optional.

local Instances = require("../../tools/ui/preview/Instances")
local Page = require("../../tools/ui/preview/Page")
local PlazaData = require("../../src/shared/Data/Plaza")

local KeyCode = (Instances.Enum :: any).KeyCode

local function key(page: any, name: string, down: boolean)
	local service = page.world.services.UserInputService
	local input = { KeyCode = KeyCode[name], UserInputType = Instances.Enum.UserInputType.Keyboard }
	page:run(function()
		if down then
			service.InputBegan:Fire(input, false)
		else
			service.InputEnded:Fire(input, false)
		end
	end)
end

local function heard(page: any, what: any): { any }
	local out = {}
	for _, message in page.crowd.heardAll do
		if message.what == what then
			table.insert(out, message)
		end
	end
	return out
end

local function screen(page: any): string
	return (page:module("App/Router").current())
end

local function clean(page: any)
	return table.concat(page:problems(), "\n")
end

return function(t)
	t.describe("Hub", function()
		t.it("keeps its buttons in the corners of a phone and an ultrawide screen", function()
			for _, device in { "phone", "ultrawide" } do
				local page = Page.new({ device = device })
				local canvas, safe = page:find("App.Canvas"), page.world.gui:FindFirstChild("AppSafeArea")
				local gap = 12 * canvas.AbsoluteSize.X / 960
				local small, play = page:find("Small.Quests"), page:find("RightEdge.Main.Play")
				local left = small.AbsolutePosition.X - safe.AbsolutePosition.X
				local right = safe.AbsolutePosition.X
					+ safe.AbsoluteSize.X
					- play.AbsolutePosition.X
					- play.AbsoluteSize.X
				t.expect(math.abs(left - gap) < 2).toBe(true)
				t.expect(right >= 0 and right < gap).toBe(true)
				t.expect(clean(page)).toBe("")
			end
		end)

		t.it("walks with the keys, tells the server where to, and stops", function()
			local page = Page.new()
			local me = page:module("App/Plaza").me
			local from = me.x
			key(page, "D", true)
			page:step(1)
			t.expect(me.x > from + 200).toBe(true)
			t.expect(#heard(page, PlazaData.WIDTH) > 0).toBe(true)
			key(page, "D", false)
			page:step(1)
			local at = me.x
			page:step(0.5)
			t.expect(me.x).toBe(at)
			t.expect(clean(page)).toBe("")
		end)

		t.it("walks to where the ground is tapped and never off the plaza", function()
			local page = Page.new()
			local Plaza = page:module("App/Plaza")
			page:run(function()
				Plaza.go(99999, -50)
			end)
			t.expect(Plaza.me.toX).toBe(PlazaData.WIDTH)
			t.expect(Plaza.me.toLane).toBe(0)
			page:step(12)
			t.expect(Plaza.me.x).toBe(PlazaData.WIDTH)
			t.expect(clean(page)).toBe("")
		end)

		t.it("walks to a station that is tapped and opens it on arrival", function()
			local page = Page.new()
			page:click("StationAltar.TapStation")
			t.expect(screen(page)).toBe("Home")
			page:step(3)
			t.expect(screen(page)).toBe("Summon")
			t.expect(heard(page, "AWAY")[1].value).toBe("MENU")
		end)

		t.it("forgets the station when the player walks somewhere else", function()
			local page = Page.new()
			page:click("StationAltar.TapStation")
			page:run(function()
				page:module("App/Plaza").go(1700, 30)
			end)
			key(page, "D", true)
			page:step(0.5)
			key(page, "D", false)
			page:step(3)
			t.expect(screen(page)).toBe("Home")
		end)

		t.it("shows the others, and lets go of those who leave", function()
			local page = Page.new({ people = 12 })
			page:step(2)
			local Plaza = page:module("App/Plaza")
			local slot, person = next(Plaza.people)
			t.expect(page.world.gui:FindFirstChild("Walker" .. slot, true) ~= nil).toBe(true)
			page.world:plaza("Plaza", { kind = "AWAY", slot = slot, away = "BATTLE" })
			page.world:plaza("Plaza", { kind = "LOOK", slot = slot, look = person.look })
			page:step(1)
			t.expect(person.away).toBe("BATTLE")
			page.world:plaza("Plaza", { kind = "LEAVE", slot = slot })
			page:step(0.2)
			t.expect(page.world.gui:FindFirstChild("Walker" .. slot, true)).toBe(nil)
			t.expect(clean(page)).toBe("")
		end)

		t.it("says something with two taps", function()
			local page = Page.new()
			page:click("Say.Emotes")
			page:click("Emotes.LOVE")
			page:step(0.5)
			t.expect(heard(page, "EMOTE")[1].value).toBe("LOVE")
			t.expect(page:has("Bubble1")).toBe(true)
			t.expect(page:has("Emotes.LOVE")).toBe(false)
			page:step(3)
			t.expect(page:has("Bubble1")).toBe(false)
		end)

		t.it("hits the dummy only from close by", function()
			local page = Page.new()
			local Plaza = page:module("App/Plaza")
			for i, x in { PlazaData.DUMMY.x - PlazaData.DUMMY.reach - 20, PlazaData.DUMMY.x - 84 } do
				page:run(function()
					Plaza.go(x, PlazaData.DUMMY.lane)
				end)
				page:step(5)
				key(page, "E", true)
				t.expect(#heard(page, "HIT")).toBe(i - 1)
			end
			t.expect(clean(page)).toBe("")
		end)

		t.it("opens a card about someone, with a gift only if they take gifts", function()
			local page = Page.new({
				people = 6,
				edit = function(state)
					state.flags.GIFTS = true
				end,
			})
			local Plaza, Card = page:module("App/Plaza"), page:module("Screens/Home/Card")
			for _, person in Plaza.people do
				page:run(function()
					Card.open(person.look)
				end)
				page:step(0.6)
				t.expect(page:has(person.look.name)).toBe(true)
				t.expect(page:has("Actions.Gift")).toBe(person.look.gifts)
				t.expect(clean(page)).toBe("")
				page:run(page:module("App/Router").back)
				page:step(0.6)
			end
		end)

		t.it("has a button for every screen that can open, and the rest are hidden", function()
			local function hub(state: string): any
				return Page.new({
					state = state,
					stubs = true,
					edit = function(it)
						it.flags.PETS = true
					end,
				})
			end
			local new, all = hub("new"), hub("everything")
			new:click("Corner.Menu")
			t.expect(all:has("Main.Play")).toBe(true)
			all:click("Corner.Menu")
			t.expect(all:has("Menu.Pets")).toBe(false)
			t.expect(all:has("Small.Pets")).toBe(true)
			t.expect(all:has("Small.Bag")).toBe(true)
			t.expect(new:has("Corner.Settings")).toBe(true)
			local canOpen = all:module("Screens").canOpen
			t.expect(all:has("Small.Auction")).toBe(canOpen("Auction"))
			t.expect(all:has("Menu.Auction")).toBe(false)
			for _, id in { "Inbox", "CheckIn", "Season", "Leaders", "Codes" } do
				t.expect(all:has("Menu." .. id)).toBe(canOpen(id))
			end
			for _, id in { "Event", "Raid", "Trials", "HeroStories", "Arena" } do -- behind PLAY
				t.expect(all:has("Menu." .. id)).toBe(false)
			end
		end)

		t.it("is just a street when the plaza is switched off", function()
			local page = Page.new({
				edit = function(state)
					state.flags.HUB = false
				end,
			})
			t.expect(page:has("StationLeaders")).toBe(false)
			t.expect(page:has("Podium_waves")).toBe(false)
			t.expect(page:has("Main.Play")).toBe(true)
			t.expect(page:has("Corner.Settings")).toBe(true)
			page:click("Corner.Menu")
			t.expect(page:has("Menu.Codes")).toBe(true)
			t.expect(page:has("Menu.Leaders")).toBe(false)
			t.expect(page:has("Say.Emotes")).toBe(false)
			t.expect(clean(page)).toBe("")
		end)

		t.it("opens Settings with one tap and the codes from the Menu", function()
			local page = Page.new()
			page:click("Corner.Settings")
			page:step(0.6)
			t.expect(screen(page)).toBe("Settings")
			page:click("Left.Back")
			page:step(0.6)
			page:click("Corner.Menu")
			page:click("Menu.Codes")
			page:step(0.6)
			t.expect(screen(page)).toBe("Codes")
			t.expect(clean(page)).toBe("")
		end)

		t.it("has a red dot on the Menu while a check-in gift waits inside", function()
			local page = Page.new({ state = "at-2-5" })
			t.expect(page:module("App/Ready").check("CheckIn")).toBe(true)
			t.expect(page:module("Screens/Home/Menu").ready()).toBe(true)
			page:click("Corner.Menu")
			page:click("Menu.CheckIn")
			page:step(0.6)
			t.expect(screen(page)).toBe("CheckIn")
			page:click("ClaimGift")
			page:step(1)
			page:run(page:module("App/Router").home)
			page:step(0.6)
			t.expect(page:module("App/Ready").check("CheckIn")).toBe(false)
			t.expect(clean(page)).toBe("")
		end)

		t.it("opens the bag over the town, with a tab for everything one owns", function()
			local page = Page.new()
			page:click("Small.Bag")
			page:step(0.6)
			t.expect(screen(page)).toBe("Home")
			t.expect(page:module("UI/Overlay").top() ~= nil).toBe(true)
			t.expect(clean(page)).toBe("")
			for _, state in { "new", "midgame", "everything" } do
				for _, device in { "desktop", "phone" } do
					local bag = Page.new({ state = state, device = device })
					bag:click("Small.Bag")
					for _, tab in { "items", "looks", "pets", "gear" } do
						bag:click("BagTabs." .. tab)
						bag:step(0.5)
						t.expect(bag:has("Tab_" .. tab)).toBe(true)
						t.expect(clean(bag)).toBe("")
					end
				end
			end
		end)

		t.it("uses what is in the bag: more Gold, a pet, a look", function()
			local page = Page.new({ state = "everything" })
			page:click("Small.Bag")
			page:click("BagTabs.items")
			page:click("Thing_GOLD")
			page:click("GetMore")
			page:step(0.3)
			t.expect(page:has("Way1")).toBe(true)
			page:run(page:module("App/Router").back)
			page:click("BagTabs.looks")
			page:step(0.3)
			page:click("TakeOff")
			page:step(0.5)
			t.expect(page:has("PutOn") or page:has("TakeOff")).toBe(true)
			page:click("BagTabs.pets")
			page:step(0.3)
			page:click("SeePet")
			page:step(0.6)
			t.expect(screen(page)).toBe("Pets")
			t.expect(clean(page)).toBe("")
		end)

		t.it("says why the big buttons are locked before the first win", function()
			local page = Page.new({ state = "first" })
			page:run(page:module("App/Router").home)
			page:step(0.6)
			for _, id in { "Heroes", "Summon", "Shop" } do
				page:click("Main." .. id)
				page:step(0.3)
				t.expect(screen(page)).toBe("Home")
				t.expect(page:has("Win your first battle to open it.")).toBe(true)
			end
		end)

		t.it("never draws two townsfolk's names on top of each other", function()
			for _, device in { "desktop", "phone" } do
				local page = Page.new({ state = "at-10-10", device = device })
				local Plaza = page:module("App/Plaza")
				for _, x in { 1500, 1700, 2333, 2600, 3500, 3900 } do
					page:run(function()
						Plaza.go(x, 20)
					end)
					page:step(8)
					local seen = {}
					for _, home in PlazaData.HOMES do
						local over = page.world.gui:FindFirstChild("Over_" .. home.person, true)
						if over and over.Visible then
							-- Nor half behind the buttons on the left.
							local quests = page:find("Small.Quests")
							local clear = over.AbsolutePosition.X - quests.AbsolutePosition.X
							t.expect(clear >= quests.AbsoluteSize.X * 1.4).toBe(true)
							for _, other in seen do
								local dx = math.abs(over.Position.X.Offset - other.Position.X.Offset)
								local dy = math.abs(over.Position.Y.Offset - other.Position.Y.Offset)
								t.expect(dx >= 70 or dy >= 20).toBe(true)
							end
							table.insert(seen, over)
						end
					end
				end
			end
		end)

		t.it("throws fireworks when someone in the server pulls a Mythic", function()
			local page = Page.new()
			page:run(function()
				page:module("App/Net").notice:fire({ kind = "MYTHIC_PULL", name = "SkyKoi", unitId = "crimson_crow" })
			end)
			page:step(0.5)
			t.expect(page.world.gui:FindFirstChild("MythicPull", true) ~= nil).toBe(true)
			page:step(10)
			t.expect(page.world.gui:FindFirstChild("MythicPull", true)).toBe(nil)
		end)
	end)

	t.describe("Leaders screen", function()
		t.it("ranks this server and puts us where we belong", function()
			local page = Page.new({ people = 9 })
			page:open("Leaders", { board = "stars" })
			local rows = page:module("App/Ranks").here("stars")
			t.expect(#rows > 3).toBe(true)
			for i = 2, #rows do
				t.expect(rows[i - 1].score >= rows[i].score).toBe(true)
			end
			t.expect(page:has("PixelHero (you)")).toBe(true)
			t.expect(clean(page)).toBe("")
		end)

		t.it("asks the server for everyone, and says so when that fails", function()
			local page = Page.new()
			page:open("Leaders")
			page:click("EVERYONE")
			t.expect(page:has("Place1")).toBe(true)
			t.expect(clean(page)).toBe("")
			page.server.handle = function()
				return { ok = false, err = "RATE_LIMITED" }
			end :: any
			page:click("Board_stars")
			t.expect(page:has("THAT DIDN'T WORK")).toBe(true)
			t.expect(clean(page)).toBe("")
		end)
	end)
end
