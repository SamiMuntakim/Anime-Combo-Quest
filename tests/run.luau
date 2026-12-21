--!strict
-- Tiny headless test runner for pure Luau code (run with `lune run tests/run`).
-- Finds every *.spec.luau file under tests/, runs it, prints results and exits
-- non-zero if anything failed. A spec file returns `function(t: TestApi)`.

local fs = require("@lune/fs")
local process = require("@lune/process")
local stdio = require("@lune/stdio")

local Expect = require("./lib/Expect")

type TestCase = { name: string, fn: () -> () }

local function findSpecs(dir: string, out: { string })
	local entries = fs.readDir(dir)
	table.sort(entries)
	for _, name in entries do
		local path = `{dir}/{name}`
		if fs.isDir(path) then
			findSpecs(path, out)
		elseif string.sub(name, -10) == ".spec.luau" then
			table.insert(out, path)
		end
	end
end

local filter = process.args[1] -- optional substring filter on file or test name

local specs: { string } = {}
findSpecs("tests", specs)

local passed, failed = 0, 0
local failures: { string } = {}

for _, specPath in specs do
	local cases: { TestCase } = {}
	local prefix: { string } = {}

	local api = {
		describe = function(name: string, body: () -> ())
			table.insert(prefix, name)
			body()
			table.remove(prefix)
		end,
		it = function(name: string, fn: () -> ())
			local full = table.concat(prefix, " > ")
			table.insert(cases, { name = if full == "" then name else `{full} > {name}`, fn = fn })
		end,
		expect = Expect.expect,
	}

	-- `require` paths are relative to this file, so strip the leading "tests/".
	local modulePath = "./" .. string.sub(specPath, 7, -6)
	local ok, specOrErr = pcall(require, modulePath)
	if not ok then
		failed += 1
		table.insert(failures, `{specPath}: failed to load\n    {specOrErr}`)
		continue
	end
	(specOrErr :: any)(api)

	for _, case in cases do
		if filter and not (string.find(specPath, filter, 1, true) or string.find(case.name, filter, 1, true)) then
			continue
		end
		local caseOk, err = pcall(case.fn)
		if caseOk then
			passed += 1
		else
			failed += 1
			table.insert(failures, `{specPath}: {case.name}\n    {err}`)
		end
	end
end

for _, f in failures do
	stdio.write(stdio.color("red") .. "FAIL " .. stdio.color("reset") .. f .. "\n")
end
local color = if failed == 0 then "green" else "red"
stdio.write(stdio.color(color) .. `{passed} passed, {failed} failed` .. stdio.color("reset") .. "\n")
process.exit(if failed == 0 then 0 else 1)
