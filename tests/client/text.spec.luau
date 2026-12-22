--!strict
-- Words and numbers shown to players.

local fs = require("@lune/fs")

local Text = require("../../src/client/App/Text")

-- Every error code written down in a folder of source files.
local function codesIn(dir: string, out: { [string]: boolean })
	for _, name in fs.readDir(dir) do
		local path = `{dir}/{name}`
		if fs.isDir(path) then
			codesIn(path, out)
		elseif string.sub(name, -5) == ".luau" then
			local source = fs.readFile(path)
			for _, pattern in { 'err = "([A-Z_]+)"', 'err%("([A-Z_]+)"%)', 'fail%("([A-Z_]+)"%)' } do
				for code in string.gmatch(source, pattern) do
					out[code] = true
				end
			end
		end
	end
end

return function(t)
	t.describe("Text", function()
		t.it("has a sentence for every error code in the game", function()
			local codes: { [string]: boolean } = {}
			codesIn("src/shared/Meta", codes)
			codesIn("src/server", codes)
			codesIn("src/client/App", codes)
			t.expect(next(codes) ~= nil).toBe(true)
			local missing = {}
			for code in codes do
				if not Text.hasError(code) then
					table.insert(missing, code)
				end
			end
			table.sort(missing)
			t.expect(table.concat(missing, " ")).toBe("")
		end)

		t.it("never shows a raw code", function()
			t.expect(Text.error("SOMETHING_NEW")).toBe("That didn't work. Please try again.")
			t.expect(Text.error("UNKNOWN_STAGE")).toBe("That isn't in the game right now.")
			t.expect(Text.error(nil)).toBe("That didn't work. Please try again.")
		end)

		t.it("writes numbers", function()
			t.expect(Text.number(0)).toBe("0")
			t.expect(Text.number(999)).toBe("999")
			t.expect(Text.number(123456)).toBe("123,456")
			t.expect(Text.number(-1234567)).toBe("-1,234,567")
		end)

		t.it("shortens big numbers without rounding up", function()
			t.expect(Text.short(9999)).toBe("9,999")
			t.expect(Text.short(12399)).toBe("12.3K")
			t.expect(Text.short(999999)).toBe("999K")
			t.expect(Text.short(1284500)).toBe("1.2M")
			t.expect(Text.short(3e9)).toBe("3B")
		end)

		t.it("writes percents, times and plurals", function()
			t.expect(Text.percent(0.125)).toBe("12.5%")
			t.expect(Text.percent(0.03)).toBe("3%")
			t.expect(Text.countdown(2 * 86400 + 3 * 3600 + 59)).toBe("2d 3h")
			t.expect(Text.countdown(3600)).toBe("1h")
			t.expect(Text.countdown(245)).toBe("4m 05s")
			t.expect(Text.countdown(-5)).toBe("0s")
			t.expect(Text.plural(1, "pull")).toBe("1 pull")
			t.expect(Text.plural(1200, "pull")).toBe("1,200 pulls")
		end)
	end)
end
