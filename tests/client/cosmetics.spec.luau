--!strict
-- Every look we hand out or sell is really drawn, and shows up on the hub.

local roblox = require("@lune/roblox")

local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Instances = require("../../tools/ui/preview/Instances")
local Page = require("../../tools/ui/preview/Page")
local StandInArt = require("../../src/shared/Data/StandInArt")
local Units = require("../../src/shared/Data/Units")

return function(t)
	t.describe("Cosmetics", function()
		t.it("every one can be shown", function()
			local page = Page.new({ state = "rich" })
			local Kit, View = page:module("UI"), page:module("UI/CosmeticView")
			local found = {}
			for _, id in Cosmetics.order do
				page:run(function()
					local window = Kit.window({ size = roblox.Vector2.new(500, 400) })
					View.new(window.body, {
						cosmeticId = id,
						unitId = "yellow_flash",
						Size = roblox.UDim2.fromOffset(window.size.X, window.size.Y),
					})
				end)
				page:step(0.5)
				for _, problem in page:problems() do
					table.insert(found, `{id}: {problem}`)
				end
				page:run(page:module("App/Router").back)
			end
			t.expect(table.concat(found, "\n")).toBe("")
		end)

		-- The outlines of his skin and belt turned into green, blue and red specks.
		t.it("a recolored Black Wolf keeps the dark edges of skin and leather", function()
			local page = Page.new()
			local Sprites, Tiles = page:module("Battle/Sprites"), page:module("UI/Tiles")
			local assets = page.world.services.AssetService
			local create = assets.CreateEditableImage
			local last: any = nil
			assets.CreateEditableImage = function(self: any, options: any): any
				last = create(self, options)
				return last
			end
			local EDGES = { 116 + 66 * 0x100 + 56 * 0x10000, 160 + 106 * 0x100 + 81 * 0x10000 }
			local function edges(skin: any): number
				page:run(function()
					Sprites.get("black_wolf", skin)
				end)
				local data = Instances.state(last).pixels.data
				local count = 0
				for at = 0, buffer.len(data) - 4, 4 do
					if table.find(EDGES, bit32.band(buffer.readu32(data, at), 0xFFFFFF)) then
						count += 1
					end
				end
				return count
			end
			local plain = edges({ key = "plain", recolor = { hue = 0, saturation = 1, value = 1, keepSkin = true } })
			t.expect(plain > 1000).toBe(true)
			for _, id in { "skin_black_wolf_pumpkin", "skin_black_wolf_forest", "skin_black_wolf_dawn" } do
				t.expect(edges(Tiles.skin(id))).toBe(plain)
			end
		end)

		t.it("the shop knows which units still borrow their art", function()
			local Manifests = Page.new({}):module("Battle/Manifests")
			local borrowed, listed = {}, table.clone(StandInArt)
			for id in Units.byId do
				if not Manifests.hasOwnArt(id) then
					table.insert(borrowed, id)
				end
			end
			table.sort(borrowed)
			table.sort(listed)
			t.expect(table.concat(borrowed, " ")).toBe(table.concat(listed, " "))
		end)

		t.it("auras, trails and frames each have their own colours", function()
			local page = Page.new({})
			local Art = page:module("UI/CosmeticArt")
			local seen: { [string]: string } = {}
			for _, id in Cosmetics.order do
				local def = Cosmetics.byId[id]
				if def.kind == "AURA" or def.kind == "TRAIL" or def.kind == "FRAME" then
					local main, second = Art.colors(id)
					t.expect(main ~= nil and second ~= nil).toBe(true)
					local look = `{def.kind} {main} {second}`
					t.expect(seen[look]).toBe(nil)
					seen[look] = id
				end
			end
		end)

		t.it("the hub thanks whoever started a celebration, for as long as it lasts", function()
			local page = Page.new({ state = "everything" })
			local function thanked(): boolean
				return string.find(table.concat(page:texts(), "\n"), "MoonRunner", 1, true) ~= nil
			end
			t.expect(thanked()).toBe(true)
			page.world:step(900, 10) -- in big steps, or this takes minutes
			t.expect(thanked()).toBe(false)
		end)
	end)
end
