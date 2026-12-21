--!strict
-- Minimal assertion helpers for the Lune test runner.

local Expect = {}

local function show(v: any): string
	if type(v) == "string" then
		return string.format("%q", v)
	end
	return tostring(v)
end

local function deepEqual(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

function Expect.expect(actual: any)
	return {
		toBe = function(expected: any)
			if actual ~= expected then
				error(`expected {show(actual)} to be {show(expected)}`, 2)
			end
		end,
		toEqual = function(expected: any)
			if not deepEqual(actual, expected) then
				error("expected tables to be deeply equal", 2)
			end
		end,
		toBeCloseTo = function(expected: number, epsilon: number?)
			if math.abs(actual - expected) > (epsilon or 1e-9) then
				error(`expected {show(actual)} to be close to {show(expected)}`, 2)
			end
		end,
		toBeTruthy = function()
			if not actual then
				error(`expected {show(actual)} to be truthy`, 2)
			end
		end,
		toThrow = function()
			if pcall(actual) then
				error("expected function to throw", 2)
			end
		end,
	}
end

Expect.deepEqual = deepEqual

return Expect
