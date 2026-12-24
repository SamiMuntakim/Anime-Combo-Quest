--!strict
-- What the real engine does and a simple fake would not: messages that overtake each
-- other, and a window that changes its size.

local Page = require("../../tools/ui/preview/Page")

return function(t)
	t.describe("Real engine", function()
		t.it("hands over an answer only once its Sync is here", function()
			local page = Page.new({})
			local world: any = page.world
			local deliver = world.sync
			-- Counted right away, delivered after the answer.
			world.sync = function(self: any, message: any)
				self.syncs += 1
				local n = self.syncs
				self.environment.task.delay(0.5, function()
					self.syncs -= 1
					deliver(self, message)
					self.syncs = math.max(self.syncs, n)
				end)
			end
			local before, seen, answered = nil :: boolean?, nil :: boolean?, false
			page:run(function()
				local Store = page:module("App/Store")
				before = Store.profile.settings.refuseGifts
				local result = page:module("App/Net")
					.request("Loadout.setSetting", { key = "refuseGifts", on = not before })
				assert(result.ok, result.err)
				seen, answered = Store.profile.settings.refuseGifts, true
			end)
			t.expect(answered).toBe(false)
			page:step(1)
			t.expect(#world.errors).toBe(0)
			t.expect(answered).toBe(true)
			t.expect(seen).toBe(not before)
		end)

		t.it("keeps outlines in step with the canvas", function()
			local page = Page.new({})
			local canvas = page:find("App.Canvas")
			local function widest(): number
				local most = 0
				for _, node in page.world.gui:GetDescendants() do
					if node:IsA("UIStroke") and node:GetAttribute("Width") then
						local width = node:GetAttribute("Width") * canvas.UIScale.Scale
						t.expect(math.abs(node.Thickness - width) < 0.001).toBe(true)
						most = math.max(most, node.Thickness)
					end
				end
				return most
			end
			local before = widest()
			t.expect(before > 0).toBe(true)
			local device = table.clone(page.device :: any)
			device.w, device.h = device.w * 2, device.h * 2
			page.world.options.device = device
			page.world.dirty = true
			page:step(0.2)
			t.expect(math.abs(widest() - before * 2) < 0.01).toBe(true)
		end)
	end)
end
