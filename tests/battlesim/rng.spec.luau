--!strict
local BattleSim = require("../../src/shared/BattleSim")
local Rng = BattleSim.Rng

return function(t)
	t.describe("Rng", function()
		t.it("produces the same sequence for the same seed", function()
			local a, b = Rng.new(12345), Rng.new(12345)
			for _ = 1, 1000 do
				t.expect(Rng.nextU32(a)).toBe(Rng.nextU32(b))
			end
		end)

		t.it("produces different sequences for different seeds", function()
			local a, b = Rng.new(1), Rng.new(2)
			local same = 0
			for _ = 1, 100 do
				if Rng.nextU32(a) == Rng.nextU32(b) then
					same += 1
				end
			end
			t.expect(same < 5).toBeTruthy()
		end)

		t.it("matches known xorshift32 reference values", function()
			-- Reference: x=1 -> 270369, 67634689, 2647435461
			local r = Rng.new(1)
			t.expect(Rng.nextU32(r)).toBe(270369)
			t.expect(Rng.nextU32(r)).toBe(67634689)
			t.expect(Rng.nextU32(r)).toBe(2647435461)
		end)

		t.it("keeps float in [0, 1) and int within bounds", function()
			local r = Rng.new(777)
			for _ = 1, 10000 do
				local f = Rng.float(r)
				t.expect(f >= 0 and f < 1).toBeTruthy()
				local i = Rng.int(r, 3, 7)
				t.expect(i >= 3 and i <= 7 and i == math.floor(i)).toBeTruthy()
			end
		end)

		t.it("never gets stuck when seeded with 0", function()
			local r = Rng.new(0)
			t.expect(Rng.nextU32(r) ~= 0).toBeTruthy()
		end)

		t.it("state is a plain copyable table", function()
			local r = Rng.new(42)
			Rng.nextU32(r)
			local copy = table.clone(r)
			t.expect(Rng.nextU32(r)).toBe(Rng.nextU32(copy))
		end)
	end)
end
