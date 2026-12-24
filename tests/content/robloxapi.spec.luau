--!strict
-- The checks of tools/roblox_check, and that they still see what they should.

local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Api = require("../../tools/roblox_check_lib")
local Instances = require("../../tools/ui/preview/Instances")

local host: any = {
	dirty = false,
	layout = function() end,
	spawn = function(fn: any, ...: any)
		fn(...)
	end,
}

local function found(path: string, code: string): string
	local out = {}
	for _, problem in Api.scan(path, code) do
		table.insert(out, `{problem.line}: {problem.text}`)
	end
	return table.concat(out, "\n")
end

return function(t)
	t.describe("Roblox API", function()
		t.it("has nothing against our source", function()
			local sources: { [string]: string } = {}
			for _, path in Api.files("src") do
				sources[path] = fs.readFile(path)
			end
			local own = Api.ownMethods(sources)
			local out = {}
			for path, source in sources do
				for _, problem in Api.scan(path, source, own) do
					table.insert(out, `{problem.file}:{problem.line}: {problem.text}`)
				end
			end
			t.expect(table.concat(out, "\n")).toBe("")
		end)

		t.it("has nothing against the project file", function()
			local project = serde.decode("json", fs.readFile("default.project.json"))
			t.expect(#Api.scanProject("default.project.json", project)).toBe(0)
			project.tree.Players["$properties"].CharacterAutoLoad = true
			project.tree.StarterGui["$properties"].ScreenOrientation = "Sideways"
			t.expect(#Api.scanProject("default.project.json", project)).toBe(3) -- the second is wrong twice
		end)

		t.it("sees what Roblox would refuse", function()
			local cases = {
				{ "client", 'Instance.new("Fram")', "Fram is not in" },
				{ "client", 'Instance.new("Players")', "can't create a Players" },
				{ "client", 'game:GetService("DataStoreService")', "only works on the server" },
				{ "server", 'game:GetService("UserInputService")', "only works on the client" },
				{ "server", 'game:GetService("PlayerService")', "not a service" },
				{ "client", "local a = Enum.TextXAlignment.Middle", "has no Middle" },
				{ "client", 'local Run = game:GetService("RunService")\nRun:Nope()', "2: Nope is not a valid member" },
				{
					"client",
					'local S = game:GetService("StarterGui")\nS.ClipsDescendantsSupportsRotation = 1',
					"can't be used",
				},
				{ "server", "remote:FireServer(1)", "FireServer only works on the client" },
				{ "client", "game:BindToClose(f)", "BindToClose only works on the server" },
				{ "client", "label:SetTxt(1)", "has a method SetTxt" },
				{ "client", "wait(1)", "wait() is old" },
				{ "client", 'local a: { [Frame]: number } = setmetatable({}, { __mode = "k" })', "can lose a Frame" },
				{
					"client",
					'return {\n\twidth = 1025,\n\tpalette = {},\n\tpixels = "1Z",\n}',
					"1025 pixels in width",
				},
				{ "client", string.rep("-", 200000), "Roblox scripts may have" },
			}
			for _, case in cases do
				local got = found(`src/{case[1]}/X.luau`, case[2])
				if not string.find(got, case[3], 1, true) then
					error(`{string.sub(case[2], 1, 80)} gave "{got}", expected "{case[3]}"`)
				end
			end
		end)

		t.it("leaves comments, strings and the task library alone", function()
			local code =
				'-- wait(1) Enum.Nope.X\nlocal s = "Enum.Nope.X:Nope("\ntask.wait(1) --[[\nEnum.Nope.X ]] local x = [[Enum.Nope]]'
			t.expect(found("src/client/X.luau", code)).toBe("")
		end)
	end)

	t.describe("The fake instances", function()
		local function refuses(why: string, fn: () -> ())
			local ok, err = pcall(fn)
			t.expect(ok).toBe(false)
			if not string.find(tostring(err), why, 1, true) then
				error(`expected "{why}", got "{err}"`)
			end
		end

		t.it("refuse what Roblox refuses", function()
			local frame = Instances.new(host, "Frame", nil)
			refuses("not a valid member", function()
				frame.Colour = 1
			end)
			refuses("read only", function()
				frame.AbsoluteRotation = 1
			end)
			refuses("must be a number", function()
				frame.ZIndex = "2"
			end)
			refuses("deprecated", function()
				frame:TweenPosition()
			end)
			refuses("not a valid member", function()
				frame:Play()
			end)
			refuses("not a valid member", function()
				frame.Activated:Connect(print)
			end)
			refuses("no class", function()
				Instances.new(host, "Fram", nil)
			end)
		end)

		t.it("refuse what remotes would change on the way", function()
			for _, value in { { 1, a = 2 }, { [1] = 1, [3] = 3 }, 0 / 0, { f = print }, "\255" } :: { any } do
				t.expect((pcall(Api.checkPlain, value, "value"))).toBe(false)
			end
			Api.checkPlain({ a = { 1, 2 }, b = "é", c = false }, "value")
		end)
	end)
end
