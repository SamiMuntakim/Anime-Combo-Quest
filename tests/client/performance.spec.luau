--!strict
-- Keeps the game from quietly getting heavier: the short scenes of tools/perf_report against
-- their budgets, and the parts of Sprites that save memory. It fails only when a budget is
-- exceeded by a quarter; `lune run tools/perf_report` shows everything.

local Instances = require("../../tools/ui/preview/Instances")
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
			local values = Scenes.worlds(3, function() end)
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
