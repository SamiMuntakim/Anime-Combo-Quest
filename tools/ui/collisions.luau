--!strict
-- Looks for buttons and words that run into each other, on every screen:
--
--   lune run tools/ui/collisions [screen=Shop] [state=rich,midgame] [device=desktop,phone] [deep=1]
--
-- deep=1 also taps every button of each screen once and looks at what that opens.

local process = require("@lune/process")

local Page = require("./preview/Page")

local options: { [string]: string } = {}
for _, arg in process.args do
	local key, value = string.match(arg, "^(%w+)=(.*)$")
	assert(key and value, `write options like device=phone, not "{arg}"`)
	options[key] = value
end

local PARAMS: { [string]: any } = { Battle = { stageId = "s1-01" } }
local seen: { [string]: boolean } = {}
local count = 0

local function report(where: string, page: any)
	page.world:relayout()
	for _, problem in page:collisions() do
		local plain = string.gsub(string.gsub(problem, "%-?%d+", "#"), "_[%l_]+", "_*")
		if not seen[plain] then
			seen[plain] = true
			count += 1
			print(`{where}: {problem}`)
		end
	end
end

for device in string.gmatch(options.device or "desktop,phone", "[^,]+") do
	for state in string.gmatch(options.state or "rich", "[^,]+") do
		local function fresh(): any
			return Page.new({ state = state, device = device })
		end
		local page = fresh()
		for _, id in page:module("Screens").list() do
			if options.screen and options.screen ~= id then
				continue
			end
			local function open(): boolean
				page:run(page:module("App/Router").home)
				page:step(0.6)
				return id == "Home" or page:open(id, table.clone(PARAMS[id] or {}))
			end
			if not open() then
				continue
			end
			local where = `{device} {state} {id}`
			report(where, page)
			if options.deep ~= "1" or id == "Battle" then
				continue
			end
			local names: { string } = {}
			local known: { [string]: boolean } = {}
			for _, node in page.world.gui:FindFirstChild("App"):GetDescendants() do
				if node:IsA("GuiButton") and node.Selectable and not node:FindFirstAncestor("Plaza") then
					local name = if node.Parent then `{node.Parent.Name}.{node.Name}` else node.Name
					local kind = string.gsub(name, "%d+", "#")
					if not known[kind] and not string.find(name, "Header") and not string.find(name, "Back$") then
						known[kind] = true
						table.insert(names, name)
					end
				end
			end
			for _, name in names do
				local ok, err = pcall(function()
					if open() then
						page:click(name)
						report(`{where} > {name}`, page)
					end
				end)
				if not ok then
					if
						not string.find(tostring(err), "covered by")
						and not string.find(tostring(err), "on screen")
						and not string.find(tostring(err), "not a button")
					then
						print(`{where} > {name}: {err}`)
					end
					page = fresh()
				end
			end
		end
	end
end
print(`{count} found`)
process.exit(if count > 0 then 1 else 0)
