--!strict
-- The rotating shop schedule.

local Calendar = require("../../src/shared/Meta/Calendar")
local Fixtures = require("../lib/MetaFixtures")
local Rotation = require("../../src/shared/Meta/Rotation")

local function pool(n: number): { string }
	local out = {}
	for i = 1, n do
		out[i] = `item_{i}`
	end
	return out
end

return function(t)
	t.describe("Rotation", function()
		t.it("holds still for 72 hours and changes at 00:00 UTC", function()
			local ctx = Fixtures.ctx()
			local now = Rotation.current(ctx.now, pool(30))
			t.expect(#now.items).toBe(4)
			t.expect(now.changesAt % Calendar.DAY).toBe(0)
			t.expect(now.changesAt > ctx.now and now.changesAt <= ctx.now + 72 * 3600).toBe(true)
			ctx.now = now.changesAt - 1
			t.expect(Rotation.current(ctx.now, pool(30)).items).toEqual(now.items)
			ctx.now += 1
			local after = Rotation.current(ctx.now, pool(30))
			t.expect(after.changesAt).toBe(now.changesAt + 72 * 3600)
			t.expect(table.find(now.items, after.items[1])).toBe(nil)
		end)

		t.it("shows the same thing whatever order the pool is in", function()
			local ctx = Fixtures.ctx()
			local backwards = {}
			for i, id in pool(31) do
				backwards[32 - i] = id
			end
			t.expect(Rotation.current(ctx.now, backwards)).toEqual(Rotation.current(ctx.now, pool(31)))
		end)

		t.it("uses up the whole pool before anything returns", function()
			for _, size in { 4, 5, 30, 33 } do
				local ctx = Fixtures.ctx()
				local lastSeen: { [string]: number } = {}
				for period = 1, 40 do
					local shown = {}
					for slot, id in Rotation.current(ctx.now, pool(size)).items do
						assert(not shown[id], `{id} twice at once`)
						shown[id] = true
						local at = period * 4 + slot
						assert(not lastSeen[id] or at - lastSeen[id] == size, `{id} came back early`)
						lastSeen[id] = at
					end
					ctx.now += Rotation.PERIOD
				end
				local seen = 0
				for _ in lastSeen do
					seen += 1
				end
				t.expect(seen).toBe(size)
			end
		end)

		t.it("copes with a tiny pool", function()
			t.expect(#Rotation.current(Fixtures.ctx().now, pool(2)).items).toBe(2)
			t.expect(#Rotation.current(Fixtures.ctx().now, {}).items).toBe(0)
		end)
	end)
end
