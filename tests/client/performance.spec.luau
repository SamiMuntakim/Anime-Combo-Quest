--!strict
-- Keeps the game from quietly getting heavier: the short scenes of tools/perf_report against
-- their budgets, and the parts of Sprites that save memory. It fails only when a budget is
-- exceeded by a quarter; `lune run tools/perf_report` shows everything.

local Instances = require("../../tools/ui/preview/Instances")
local Meter = require("../../tools/perf/Meter")
local Page = require("../../tools/ui/preview/Page")
local Scenes = require("../../tools/perf/Scenes")

local SLACK = 1.25

return function(t: any)
	local function within(values: Scenes.Values)
		t.expect(Scenes.over(values, SLACK)).toEqual({})
	end

	t.describe("Performance budgets", function()
		t.it("download", function()
			within(Scenes.download())
		end)
		t.it("joining and the prologue", function()
			within(Scenes.start())
		end)
		t.it("a fight at 3x with a long chain", function()
			within(Scenes.battle(10))
		end)
		t.it("the plaza with 20 players", function()
			within(Scenes.plaza(2))
		end)
		t.it("battles in a row free what the last one had", function()
			-- Four: the first two against the last two, as the cache of bodies still fills up in the first.
			local values = Scenes.worlds(4, function() end)
			within(values)
			t.expect(values["worlds.lost"]).toBe(0)
		end)
	end)

	t.describe("Loading a battle", function()
		t.it("spreads the sheets over frames, behind the loading text", function()
			local late = 0
			local page = Scenes.fighter(function()
				return Scenes.fight("s1-10")
			end, function(world)
				-- Every look at the clock takes 5 ms, as if this were a slow phone.
				local clock = world.environment.os.clock
				world.environment.os.clock = function(): number
					late += 0.005
					return clock() + late
				end
			end).page
			page:run(function()
				page:module("App/Router").open("Battle", { stageId = "s1-10" })
			end)
			t.expect(page:has("Over.Waiting")).toBe(true)
			t.expect(page:has("Overlays.A1_Overlay")).toBe(false)
			page:step(2)
			t.expect(page:has("Over.Waiting")).toBe(false)
			t.expect(page:has("Overlays.A1_Overlay")).toBe(true)
			t.expect(page.world.errors).toEqual({})
		end)
	end)

	t.describe("The summon screen", function()
		t.it("shows every hero, however long it is open, with 60 MB of image memory", function()
			-- As in Roblox: no image over 1024 px or once it is full; destroying one makes room.
			local images: { [any]: number } = {}
			local page = Page.new({
				state = "everything",
				world = function(world: any)
					local assets = world.services.AssetService
					local create = assets.CreateEditableImage
					assets.CreateEditableImage = function(self: any, options: any): any
						local bytes = options.Size.X * options.Size.Y * 4
						local used = bytes
						for image, size in images do
							if Instances.state(image).destroyed then
								images[image] = nil
							else
								used += size
							end
						end
						if used > 60e6 or math.max(options.Size.X, options.Size.Y) > 1024 then
							return nil
						end
						local image = create(self, options)
						images[image] = bytes
						return image
					end
				end,
			})
			local function look()
				local figures = 0
				for _, node in page.world.gui:GetDescendants() do
					if node.Name == "Figure" then
						figures += 1
						local sprite = node:FindFirstChild("Sprite")
						local object = sprite and sprite.ImageContent.Object
						t.expect(object ~= nil and not Instances.state(object).destroyed).toBe(true)
					end
				end
				t.expect(figures > 0).toBe(true)
			end
			page:open("Summon")
			for _ = 1, 8 do
				page:step(6)
				look()
			end
			page:click("Pull10")
			for _ = 1, 80 do
				page:step(0.5)
				look()
			end
			page:click("Done")
			page:step(7)
			look()
			t.expect(page.world.errors).toEqual({})
		end)
	end)

	t.describe("Effects", function()
		-- The second team has the biggest art, two of them with another form: more than fits.
		local function plays(team: { string }, full: boolean): { [string]: boolean }
			-- As in Roblox: no image once it is full, and destroying one makes room.
			local images: { [any]: number } = {}
			local most, refused = 0, 0
			local meter = Scenes.fighter(function()
				return Scenes.fight(Scenes.BATTLE, team)
			end, function(world)
				local assets = world.services.AssetService
				local create = assets.CreateEditableImage
				assets.CreateEditableImage = function(self: any, options: any): any
					local bytes = options.Size.X * options.Size.Y * 4
					local used = bytes
					for image, size in images do
						if Instances.state(image).destroyed then
							images[image] = nil
						else
							used += size
						end
					end
					if used > 100e6 then
						refused += 1
						return nil
					end
					most = math.max(most, used)
					local image = create(self, options)
					images[image] = bytes
					return image
				end
			end)
			local page = meter.page
			page:open("Battle", { stageId = Scenes.BATTLE })
			local shown: { [string]: boolean } = {}
			local empty: { [string]: boolean } = {}
			Meter.unseen(meter, function()
				for _ = 1, 60 * 30 do
					page:step(1 / 60)
					for _, node in page.world.gui:GetDescendants() do
						if node:IsA("ImageLabel") and node.Visible and node:GetAttribute("FxPage") then
							shown[node.Name] = true
							local content = node.ImageContent
							if not content.Object or Instances.state(content.Object).destroyed then
								empty[node.Name] = true
							end
						end
					end
				end
			end)
			t.expect(page.world.errors).toEqual({})
			t.expect(empty).toEqual({})
			t.expect(refused > 0).toBe(full)
			t.expect(most > 50e6).toBe(true) -- or the limit proves nothing
			return shown
		end

		t.it("all show in a fight with 100 MB of image memory", function()
			local shown = plays(Scenes.TEAM, false)
			t.expect(shown.beam and shown.infinity and shown.nova).toBe(true) -- the Ult of limitless_frost
		end)

		t.it("all show when the art of the team doesn't fit", function()
			plays({ "oath_keeper", "black_wolf", "light_hawk", "midnight_regent" }, true)
		end)

		t.it("are there while somebody holds them, and freed after the last", function()
			local page = Page.new()
			local Sprites = page:module("Battle/Sprites")
			page:run(function()
				local sheet = Sprites.get("limitless_frost")
				local label = page:module("Battle/Icons").image(page.world.gui, {})
				local first = Sprites.holdEffects(sheet, { "infinity" })
				local second = Sprites.holdEffects(sheet, { "infinity", "collapse" })
				Sprites.showEffect(label, sheet.effects.infinity, 0, 1, sheet)
				local image = Instances.state(label.ImageContent.Object)
				first()
				first() -- twice is once
				t.expect(image.destroyed).toBe(false)
				second()
				t.expect(image.destroyed).toBe(true)
			end)
			t.expect(page.world.errors).toEqual({})
		end)

		t.it("are tried again when there was no memory", function()
			local page = Page.new()
			local Sprites = page:module("Battle/Sprites")
			page:run(function()
				local sheet = Sprites.get("limitless_frost")
				local assets = page.world.services.AssetService
				local create = assets.CreateEditableImage
				assets.CreateEditableImage = function(): any
					return nil
				end
				local ahead = Sprites.holdEffects(sheet, { "infinity" })
				assets.CreateEditableImage = create
				local now = Sprites.holdEffects(sheet, { "infinity" })
				local label = page:module("Battle/Icons").image(page.world.gui, {})
				Sprites.showEffect(label, sheet.effects.infinity, 0, 1, sheet)
				t.expect(label.ImageContent.Object ~= nil).toBe(true)
				ahead()
				now()
			end)
			t.expect(page.world.errors).toEqual({})
		end)
	end)

	t.describe("Silhouettes", function()
		for _, id in { "limitless_frost", "tidebreaker", "redwake_brute", "black_wolf" } do
			t.it(`{id} has the shape and place of the body`, function()
				local page = Page.new()
				local Sprites = page:module("Battle/Sprites")
				local sheet = Sprites.get(id)
				local step = if sheet.rects then 2 else 1
				local last = 0
				for _, clip in sheet.moves do
					last = math.max(last, clip.start + #clip.frames - 1)
				end
				for index = 0, last do
					local at, size, _, _, number = Sprites.bodyCell(index, sheet, 1, sheet.cell)
					local to, small, anchor, shape = Sprites.bodyCell(index, sheet, 1, sheet.cell, true)
					local body = Instances.state(Sprites.page(sheet, number).Object).pixels
					local white = Instances.state(Sprites.shape(sheet, number).Object).pixels
					assert(shape.X.Offset == small.X * step and shape.Y.Offset == small.Y * step, `size of {index}`)
					if sheet.rects then
						local rect = sheet.rects[index + 1]
						assert(math.abs(anchor.X * shape.X.Offset - rect[6]) < 0.01, `feet of {index}`)
						assert(math.abs(anchor.Y * shape.Y.Offset - rect[7]) < 0.01, `feet of {index}`)
					end
					for y = 0, small.Y - 1 do
						for x = 0, small.X - 1 do
							local solid = false
							for dy = 0, step - 1 do
								for dx = 0, step - 1 do
									local px, py = x * step + dx, y * step + dy
									if px < size.X and py < size.Y then
										local from = ((at.Y + py) * body.width + at.X + px) * 4
										solid = solid or buffer.readu8(body.data, from + 3) > 0
									end
								end
							end
							local seen = buffer.readu32(white.data, ((to.Y + y) * white.width + to.X + x) * 4)
							assert(seen == if solid then 0xFFFFFFFF else 0, `{index} at {x}, {y}`)
						end
					end
				end
			end)
		end
	end)

	t.describe("Small sheets", function()
		local page = Page.new({ state = "midgame" })
		local Sprites = page:module("Battle/Sprites")

		local function pixels(sheet: any, index: number): string
			local offset, size, _, _, page = Sprites.bodyCell(index, sheet, 1, 100)
			local image = Instances.state(Sprites.page(sheet, page).Object).pixels
			local rows = {}
			for y = 0, size.Y - 1 do
				rows[y + 1] = buffer.readstring(image.data, ((offset.Y + y) * image.width + offset.X) * 4, size.X * 4)
			end
			return table.concat(rows)
		end

		-- black_wolf has poses two cells wide; jade_empress and redwake_brute are painted.
		for _, id in { "black_wolf", "jade_empress", "redwake_brute", "duskveil_twin" } do
			t.it(`{id} looks the same in both`, function()
				local small = Sprites.small(id)
				local whole = Sprites.get(id)
				for name, clip in small.poses do
					for i = 0, #clip.frames - 1 do
						local from, to = clip.start + i, whole.poses[name].start + i
						assert(pixels(small, from) == pixels(whole, to), `{name} {i}`)
						local _, _, a, b = Sprites.bodyCell(from, small, -1, 100)
						local _, _, c, d = Sprites.bodyCell(to, whole, -1, 100)
						assert(a == c and b == d, `{name} {i} stands elsewhere`)
					end
				end
				local attack = small.moves.ATTACK
				for i = 0, if attack then #attack.frames - 1 else -1 do
					local to = whole.moves.ATTACK.start + i
					assert(pixels(small, attack.start + i) == pixels(whole, to), `ATTACK {i}`)
				end
			end)
		end

		t.it("a figure gets the big sheet when it needs another pose", function()
			local figure = page:module("UI/Figure").new(page.world.gui, { unitId = "limitless_frost", still = true })
			if not figure.sheet.small then
				return -- the big one was still there
			end
			figure:play("ATTACK")
			t.expect(figure.sheet.small).toBe(true)
			figure:play("ULT")
			t.expect(figure.sheet.small).toBe(nil)
			t.expect(figure.clip ~= nil).toBe(true)
			t.expect(figure.image.ImageContent).toBe(figure.sheet.content)
		end)

		t.it("frees what left the shelf, but nothing on screen", function()
			local label = page:module("Battle/Icons").image(page.world.gui, {})
			local shown = Sprites.get("black_wolf")
			label.ImageContent = shown.content
			local passed = {}
			for _, id in
				{
					"yellow_flash",
					"tidebreaker",
					"crimson_crow",
					"shrine_tyrant",
					"orange_fox_ninja",
					"lightning_avenger",
					"awakened_wolf",
					"jade_empress",
					"limitless_frost",
					"duskveil_umbra",
				}
			do
				table.insert(passed, Sprites.get(id) or error(id))
			end
			Sprites.sweep(page.world.gui)
			local function gone(sheet: any): boolean
				return Instances.state(sheet.content.Object).destroyed
			end
			t.expect(gone(shown)).toBe(false)
			t.expect(gone(passed[1])).toBe(true)
			t.expect(gone(passed[#passed])).toBe(false)
			t.expect(gone(Sprites.get("yellow_flash"))).toBe(false) -- made anew
			label:Destroy()
			Sprites.sweep(page.world.gui)
			t.expect(gone(shown)).toBe(true)
		end)
	end)
end
