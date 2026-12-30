--!strict
-- The UI kit on a simulated client: what taps do, options, windows, long lists,
-- reduced motion, and recoloured unit art.

local fs = require("@lune/fs")

local roblox = require("@lune/roblox")

local Casing = require("../../src/client/UI/Casing")
local Page = require("../../tools/ui/preview/Page")

local UDim2, Vector2 = roblox.UDim2, roblox.Vector2

-- A blank screen to build kit pieces on.
local function blank(state: string?): (any, any, any)
	local page = Page.new({ state = state, stubs = true })
	page:open("Settings")
	return page, page:module("UI"), page:find("Body")
end

local function build(page: any, fn: () -> ())
	page:run(fn)
	page:step(0.4)
	assert(#page.world.errors == 0, page.world.errors[1])
end

return function(t)
	t.describe("Kit", function()
		t.it("shows every piece without a problem", function()
			local page = Page.new({ state = "everything", gallery = true })
			for _, name in { "buttons", "cards", "roster", "displays", "overlay" } do
				page:open("Gallery", { page = name })
				t.expect(table.concat(page:problems(), "\n")).toBe("")
			end
		end)

		t.it("refuses a misspelled option", function()
			local _, Kit, body = blank()
			local ok, err = pcall(Kit.button, body, { txet = "GO" })
			t.expect(ok).toBe(false)
			t.expect(string.find(tostring(err), "txet") ~= nil).toBe(true)
		end)

		t.it("ignores taps on a button that is off or busy", function()
			local page, Kit, body = blank()
			local pressed, denied = 0, 0
			local button: any
			build(page, function()
				button = Kit.button(body, {
					Name = "Go",
					text = "GO",
					onPress = function()
						pressed += 1
					end,
					onDenied = function()
						denied += 1
					end,
				})
			end)
			page:click("Go")
			button:setBusy(true)
			page:click("Go")
			button:setBusy(false)
			button:setEnabled(false)
			page:click("Go")
			t.expect(pressed).toBe(1)
			t.expect(denied).toBe(1)
		end)

		t.it("keeps a price button off until the live price is known", function()
			local page, Kit, body = blank()
			local pressed = 0
			local button: any
			build(page, function()
				button = Kit.priceButton(body, {
					Name = "Buy",
					onPress = function()
						pressed += 1
					end,
				})
			end)
			page:click("Buy")
			t.expect(pressed).toBe(0)
			button:setPrice(149)
			t.expect(page:has("149 ROBUX")).toBe(true)
			page:click("Buy")
			t.expect(pressed).toBe(1)
			button:setPrice(149, true)
			page:click("Buy")
			t.expect(pressed).toBe(1)
		end)

		t.it("asks before doing, and closing the question means no", function()
			local page, Kit = blank()
			local answers = {}
			for _, how in { "YES PLEASE", "back" } do
				page:run(function()
					table.insert(answers, Kit.confirm({ title = "SURE?", text = "Really?", yes = "YES PLEASE" }))
				end)
				page:step(0.5)
				if how == "back" then
					page:run(page:module("App/Router").back)
				else
					page:click(how)
				end
			end
			t.expect(answers).toEqual({ true, false })
		end)

		t.it("keeps a sticky window open until the screen says so", function()
			local page, Kit = blank()
			local window: any
			page:run(function()
				window = Kit.window({ title = "WAIT", size = Vector2.new(400, 200), sticky = true })
			end)
			page:run(page:module("App/Router").back)
			t.expect(window.closed).toBe(false)
			t.expect((page:module("App/Router").current())).toBe("Settings")
			page:open("Inbox")
			t.expect(window.closed).toBe(true)
		end)

		t.it("switches, slides and types", function()
			local page, Kit, body = blank()
			local on, level, typed = nil :: boolean?, nil :: number?, nil :: string?
			build(page, function()
				Kit.toggle(body, {
					onChange = function(value)
						on = value
					end,
				})
				Kit.slider(body, {
					Position = UDim2.fromOffset(200, 0),
					onDone = function(value)
						level = value
					end,
				})
				Kit.textInput(body, {
					Position = UDim2.fromOffset(500, 0),
					limit = 6,
					upper = true,
					onSubmit = function(text)
						typed = text
					end,
				})
			end)
			page:click("Toggle")
			page:click("Slider")
			page:type("Entry", "launch day")
			t.expect(on).toBe(true)
			t.expect(level).toBe(0.5)
			t.expect(typed).toBe("LAUNCH")
		end)

		t.it("builds only the visible part of a long list", function()
			local page, Kit, body = blank()
			local made = 0
			local grid: any
			build(page, function()
				local items = {}
				for i = 1, 400 do
					items[i] = i
				end
				grid = Kit.grid(body, {
					cell = Vector2.new(92, 92),
					items = items,
					render = function(parent, item)
						made += 1
						return Kit.heading(parent, tostring(item), {
							Name = "Item" .. item,
							Size = UDim2.fromOffset(92, 92),
						})
					end,
				})
			end)
			t.expect(grid.count()).toBe(400)
			t.expect(made < 90).toBe(true)
			t.expect(page:has("Item1")).toBe(true)
			t.expect(page:has("Item400")).toBe(false)
			page:run(function()
				grid.scrollTo(400)
			end)
			page:step(0.6)
			t.expect(page:has("Item400")).toBe(true)
			t.expect(page:has("Item1")).toBe(false)
		end)

		t.it("finishes movement at once under reduced motion", function()
			local page = Page.new({
				stubs = true,
				edit = function(state)
					state.profile.settings.reducedMotion = true
				end,
			})
			local Motion = page:module("UI/Motion")
			t.expect(Motion.reduced).toBe(true)
			local seen = {}
			page:run(function()
				Motion.run(page:find("App.Canvas"), "test", 5, "linear", function(a)
					table.insert(seen, a)
				end)
			end)
			t.expect(seen).toEqual({ 1 })
		end)

		t.it("goes back with the gamepad's B button", function()
			local page = blank()
			local Enum = page.world.environment.Enum
			page.world.services.UserInputService.InputBegan:Fire({
				KeyCode = Enum.KeyCode.ButtonB,
				UserInputType = Enum.UserInputType.Gamepad1,
			}, false)
			page:step(0.6)
			t.expect((page:module("App/Router").current())).toBe("Home")
		end)
	end)

	t.describe("Words in capitals", function()
		t.it("are shown as normal words", function()
			for given, shown in
				{
					["PICK A TEAM"] = "Pick a Team",
					["TAKE IT OFF"] = "Take It Off",
					["CREASE'S SECRET NOTE"] = "Crease's Secret Note",
					["NEXT: TIER 4"] = "Next: Tier 4",
					["2X XP, HELPS ATK"] = "2X XP, Helps ATK",
					["1.2M"] = "1.2M",
					["+4% HP and ATK"] = "+4% HP and ATK",
					['<font color="#FFAABB">BIG HIT</font> NOW'] = '<font color="#FFAABB">Big Hit</font> Now',
				}
			do
				t.expect(Casing.title(given)).toBe(shown)
				t.expect(Casing.title(shown)).toBe(shown)
			end
		end)

		t.it("also when they are set later, but not in a player's name", function()
			local page, Kit, body = blank()
			local label, name
			build(page, function()
				label = Kit.heading(body, "GO", {})
				label.Text = "TRY AGAIN"
				name = Kit.heading(body, "SKY KOI", { raw = true })
			end)
			t.expect(label.Text).toBe("Try Again")
			t.expect(name.Text).toBe("SKY KOI")
		end)
	end)

	t.describe("Sprites with a skin", function()
		local SKIN = { key = "test", recolor = { hue = 120, saturation = 1, value = 1, keepSkin = true } }

		t.it("draws each skin once and leaves the plain unit alone", function()
			local page = Page.new()
			local Sprites = page:module("Battle/Sprites")
			page:run(function()
				local plain = Sprites.get("crimson_crow")
				local skinned = Sprites.get("crimson_crow", SKIN)
				t.expect(skinned ~= plain).toBe(true)
				t.expect(skinned.content == plain.content).toBe(false)
				t.expect(Sprites.get("crimson_crow", SKIN) == skinned).toBe(true)
				t.expect(Sprites.get("crimson_crow") == plain).toBe(true)
			end)
			t.expect(page.world.errors[1]).toBe(nil)
		end)

		t.it("shows the unit's own colours when the device is out of image memory", function()
			local page = Page.new()
			local Sprites = page:module("Battle/Sprites")
			page:run(function()
				local plain = Sprites.get("crimson_crow")
				page.world.services.AssetService.CreateEditableImage = function()
					return nil
				end
				t.expect(Sprites.get("crimson_crow", SKIN) == plain).toBe(true)
			end)
			t.expect(page.world.errors[1]).toBe(nil)
		end)

		-- Every image counts for good, which is stricter than Roblox.
		local function limited(megabytes: number): any
			local left = megabytes * 1e6
			return function(world: any)
				local assets = world.services.AssetService
				local create = assets.CreateEditableImage
				assets.CreateEditableImage = function(self: any, options: any): any
					left -= options.Size.X * options.Size.Y * 4
					return if left < 0 then nil else create(self, options)
				end
			end
		end

		t.it("every screen and a battle work on a device with hardly any image memory", function()
			for _, megabytes in { 0, 1, 10, 40 } do
				local page = Page.new({ state = "everything", world = limited(megabytes) })
				for _, id in { "Home", "Stages", "Units", "Team", "Summon", "Shop", "Pets", "Arena", "Raid" } do
					page:open(id, {})
					page:step(0.5)
				end
				page.server.ctx.roll = function(): number
					return 0.9999 -- a Mythic, with its cutscene
				end
				page:open("Summon")
				page:click("Pull1")
				page:step(30)
				page:click("Done")
				page:step(1)
				t.expect(page:has("Pull1")).toBe(true)
				page:open("Battle", { stageId = "s1-02" })
				page:step(6)
				t.expect(page.world.errors[1]).toBe(nil)
				t.expect(page:has("PAUSE") or page:has("Pause")).toBe(true)
			end
		end)

		t.it("draws every portrait with little image memory, cut from the right place", function()
			local page = Page.new()
			limited(4)(page.world) -- less than one unit's sheets take
			local Sprites = page:module("Battle/Sprites")
			local portraits = page:module("Battle/IconData").portraits
			page:run(function()
				for id, at in portraits do
					t.expect(at.faceX >= at.x and at.faceX + at.faceSize <= at.x + at.size).toBe(true)
					t.expect(at.faceY >= at.y and at.faceY + at.faceSize <= at.y + at.size).toBe(true)
					local head = Sprites.head(id, at)
					t.expect(head ~= nil).toBe(true)
					t.expect(Sprites.head(id, at) == head).toBe(true)
				end
			end)
			t.expect(page.world.errors[1]).toBe(nil)
		end)

		t.it("a portrait has the same pixels as that part of the sheet", function()
			local written: { any } = {}
			local page = Page.new({
				world = function(world: any)
					world.services.AssetService.CreateEditableImage = function(_, options: any): any
						return {
							WritePixelsBuffer = function(_, _, _, pixels)
								table.insert(written, { width = options.Size.X, pixels = pixels })
							end,
						}
					end
					world.environment.Content.fromObject = function(object: any): any
						return { Object = object }
					end
				end,
			})
			local Sprites = page:module("Battle/Sprites")
			local portraits = page:module("Battle/IconData").portraits
			page:run(function()
				-- One painted sheet, one run-length encoded.
				for _, id in { "limitless_frost", "black_wolf" } do
					local at = portraits[id]
					table.clear(written)
					Sprites.get(id)
					local sheet = written[1]
					table.clear(written)
					Sprites.head(id, at)
					local head = written[1]
					local same, solid = true, 0
					for y = 0, at.size - 1 do
						for x = 0, at.size - 1 do
							local pixel = buffer.readu32(head.pixels, (y * at.size + x) * 4)
							local from = ((at.y + y) * sheet.width + at.x + x) * 4
							same = same and pixel == buffer.readu32(sheet.pixels, from)
							solid += if pixel ~= 0 then 1 else 0
						end
					end
					t.expect(same).toBe(true)
					t.expect(solid > 100).toBe(true)
				end
			end)
			t.expect(page.world.errors[1]).toBe(nil)
		end)

		t.it("keeps only so much, and drops silhouettes and effects after a battle", function()
			local page = Page.new()
			local Sprites = page:module("Battle/Sprites")
			local first
			page:run(function()
				first = Sprites.get("yellow_flash")
				local white = Sprites.white(first)
				t.expect(Sprites.white(first) == white).toBe(true)
				Sprites.releaseExtras()
				t.expect(Sprites.white(first) == white).toBe(false)
				for i = 1, 40 do
					Sprites.get("crimson_crow", { key = `s{i}`, recolor = SKIN.recolor })
				end
				t.expect(Sprites.get("yellow_flash") == first).toBe(true) -- still held here, so not made twice
			end)
			t.expect(page.world.errors[1]).toBe(nil)
		end)

		t.it("a fight makes no body after it began, even if an image failed before", function()
			local made, failing = 0, false
			-- By size. The sheets of effects come and go with the moves.
			local sizes: { [string]: boolean } = {}
			for _, id in fs.readDir("src/client/Battle/SpriteData") do
				local body = (require :: any)(`../../src/client/Battle/SpriteData/{id}/Body`)
				for _, sheet in body.pages or { body } do
					sizes[`{sheet.width}x{sheet.height}`] = true
					sizes[`{(sheet.width + 1) // 2}x{(sheet.height + 1) // 2}`] = true -- silhouettes
				end
			end
			local page = Page.new({
				world = function(world: any)
					local assets = world.services.AssetService
					local create = assets.CreateEditableImage
					assets.CreateEditableImage = function(self: any, options: any): any
						made += if sizes[`{options.Size.X}x{options.Size.Y}`] then 1 else 0
						return if failing then nil else create(self, options)
					end
				end,
			})
			failing = true
			page:run(function()
				page:module("Battle/Sprites").image({ width = 8, height = 8, palette = {}, pixels = "64Z" })
			end)
			failing = false
			page:open("Battle", { stageId = "s1-10" })
			page:step(1.5)
			t.expect(made > 0).toBe(true)
			made = 0
			page:step(25)
			t.expect(made).toBe(0)
			t.expect(page.world.errors[1]).toBe(nil)
		end)

		t.it("has nothing for a unit without art", function()
			local page = Page.new()
			t.expect(page:module("Battle/Sprites").get("nobody", SKIN)).toBe(nil)
		end)
	end)
end
