--!strict
-- How battles look: borrowed art and its staging, words over the fighters, colour
-- of the last chapter.

local Instances = require("../../tools/ui/preview/Instances")
local Page = require("../../tools/ui/preview/Page")
local StageData = require("../../src/shared/Data/Stages")

return function(t: any)
	local page = Page.new({ state = "midgame" })

	t.describe("Battle look", function()
		t.it("mob chromas change the palette and preserve shading across all frames", function()
			local sprites = page:module("Battle/Sprites")
			local manifests = page:module("Battle/Manifests")
			local function pixels(id: string): buffer
				local sheet = sprites.get(id)
				return Instances.state(sheet.content.Object).pixels.data
			end
			local function luma(pixel: number): number
				return 299 * bit32.extract(pixel, 0, 8)
					+ 587 * bit32.extract(pixel, 8, 8)
					+ 114 * bit32.extract(pixel, 16, 8)
			end
			for _, id in
				{
					"one_boom_wizard",
					"copy_eye_sensei",
					"cursebound_headmaster",
					"cursebound_smudge",
					"cursebound_pupil",
					"cursebound_locker",
				}
			do
				local base, variant = pixels(manifests.sheetOf(id)), pixels(id)
				t.expect(buffer.len(variant)).toBe(buffer.len(base))
				local palette = {}
				local changed = false
				for at = 0, buffer.len(base) - 4, 4 do
					local a, b = buffer.readu32(base, at), buffer.readu32(variant, at)
					if palette[a] == nil then
						t.expect(bit32.rshift(b, 24)).toBe(bit32.rshift(a, 24))
						t.expect(math.abs(luma(a) - luma(b)) <= 500).toBe(true)
						palette[a] = b
						changed = changed or a ~= b
					elseif palette[a] ~= b then
						error(`{id} changed the drawing at byte {at}`)
					end
				end
				t.expect(changed).toBe(true)
				if id == "one_boom_wizard" then
					t.expect(palette[0xFF8DD5EF]).toBe(0xFF8DD5EF)
				end
			end
		end)

		t.it("borrowed art is staged like its owner's", function()
			local Manifests = page:module("Battle/Manifests")
			local MoveStaging = page:module("Battle/MoveStaging")
			local missing: { [string]: boolean } = {}
			for _, chapter in StageData.chapters do
				for _, id in chapter.stages do
					for _, enemy in (StageData.get(id) :: any).enemies do
						local sheet = Manifests.sheetOf(enemy.unitId)
						-- The raid bosses strike from where they stand.
						if not string.find(sheet, "^raid_") and not MoveStaging[sheet .. "_attack"] then
							missing[sheet] = true
						end
					end
				end
			end
			t.expect(missing).toEqual({})
		end)

		t.it("a staging only names templates that exist", function()
			local Templates = page:module("Battle/Templates")
			for id, staging in page:module("Battle/MoveStaging") do
				assert(not staging.template or Templates.has(staging.template), id)
			end
		end)

		t.it("shouts every name with one mark", function()
			local shout = page:module("Battle/Theme").shout
			t.expect(shout("Second Wick")).toBe("SECOND WICK!")
			t.expect(shout("Wake Up!")).toBe("WAKE UP!")
			t.expect(shout("Is Nobody Home?")).toBe("IS NOBODY HOME?")
		end)

		t.it("The Blank Page gets its colours stage by stage", function()
			local Arenas = page:module("Battle/Arenas")
			t.expect(Arenas.color("s1-01")).toBe(1)
			t.expect(Arenas.color("s10-10")).toBe(1)
			t.expect(Arenas.color("h10-03") < Arenas.color("h10-04")).toBe(true)
			local function spread(color: number?): number
				local most = 0
				for _, rgb in Arenas.load("BlankPage", color).palette do
					most = math.max(most, math.max(rgb[1], rgb[2], rgb[3]) - math.min(rgb[1], rgb[2], rgb[3]))
				end
				return most
			end
			t.expect(spread(0)).toBe(0)
			t.expect(spread(0.1) < spread(0.5)).toBe(true)
			t.expect(spread(0.5) < spread(nil)).toBe(true)
		end)
	end)

	t.describe("Battle callouts", function()
		local Callouts = page:module("Battle/Callouts")
		local FLOOR = 100

		-- A unit is only a place and a side to them.
		local function unit(x: number, y: number, facing: number): any
			return {
				facing = facing,
				labelTop = function()
					return (page:module("Battle/Worlds/Look") :: any).at(x, y)
				end,
			}
		end
		local function board(): (any, any)
			local clock = { now = 0 }
			local parent = page:module("Battle/Theme").frame(nil, {})
			local callouts = Callouts.new(clock, {
				callouts = parent,
				safe = { Min = { X = 0, Y = 0 }, Max = { X = 852, Y = 480 } },
				toScreen = function(_, at)
					return at
				end,
			}, function()
				return FLOOR
			end)
			return callouts, clock
		end

		t.it("says once what happens to several at once", function()
			local callouts, clock = board()
			callouts:add(unit(500, 200, -1), "SHIELD")
			callouts:add(unit(600, 200, -1), "SHIELD")
			t.expect(#callouts.list).toBe(1)
			t.expect(callouts.list[1].label.Text).toBe("SHIELD x2")
			callouts:update()
			t.expect(callouts.list[1].x).toBe(550)
			callouts:add(unit(200, 200, 1), "SHIELD") -- the other side
			t.expect(#callouts.list).toBe(2)
			clock.now = 0.5
			callouts:add(unit(500, 200, -1), "SHIELD") -- later
			t.expect(#callouts.list).toBe(3)
		end)

		t.it("keeps three lines over a unit, apart and below the HUD", function()
			local callouts = board()
			local one = unit(400, 110, -1)
			for _, words in { "BURN", "POISON", "MARK", "SLEEP" } do
				callouts:add(one, words)
			end
			t.expect(#callouts.list).toBe(3)
			t.expect(callouts.list[1].words).toBe("POISON")
			for i, callout in callouts.list do
				assert(callout.y - 14 >= FLOOR, "under the HUD")
				assert(i == 1 or math.abs(callout.y - callouts.list[i - 1].y) >= 14, "on top of each other")
			end
		end)
	end)

	t.describe("The buttons", function()
		t.it("lie over the boxes that make units tappable", function()
			local hud = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
			local targets, buttons = hud.controls.targetLayer, hud.hud.root
			t.expect(buttons.Parent).toBe(targets.Parent)
			t.expect(buttons.ZIndex > targets.ZIndex).toBe(true)
			t.expect(hud.controls.dock.ZIndex > buttons.ZIndex).toBe(true)
		end)
	end)

	t.describe("Preview", function()
		t.it("says why it can't click", function()
			page:open("Pets")
			page:step(1)
			local ok, problem = pcall(page.click, page, "MOON RABBIT")
			t.expect(ok).toBe(false)
			assert(string.find(tostring(problem), "MOON RABBIT", 1, true), tostring(problem))
		end)
	end)
end
