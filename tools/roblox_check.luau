--!strict
-- Compares src/ and default.project.json with the real Roblox: classes, members,
-- enums, sides, image and script sizes, project settings. The type checker does
-- the rest, with the definitions a normal game script gets.
--
--   lune run tools/roblox_check           list problems; exit code 1 if there are any
--   lune run tools/roblox_check update    fetch the newest API dump and rewrite
--                                         tools/roblox_check_api.luau. Needs the
--                                         internet; sends nothing about the game.
--
-- What the fake Roblox checks while tests run is in tools/ui/preview/Instances and
-- tests/lib/FakeServer. What nobody can check without Studio is in
-- docs/06-production-and-launch/studio-checklist.md.

local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local serde = require("@lune/serde")

local DATA = "tools/roblox_check_api.luau"
local VERSION = "https://clientsettingscdn.roblox.com/v2/client-version/WindowsStudio64"
local DUMP = "https://setup.rbxcdn.com/%s-Full-API-Dump.json"
-- Used by the fakes or the project file without being named in src.
local MORE = {
	"DataModel",
	"EditableImage",
	"Folder",
	"GlobalDataStore",
	"LocalScript",
	"ModuleScript",
	"MemoryStoreSortedMap",
	"OrderedDataStore",
	"Pages",
	"PlayerGui",
	"PlayerScripts",
	"Script",
	"StarterPlayer",
	"StarterPlayerScripts",
	"TextFilterResult",
	"TextService",
	"ChatWindowConfiguration",
	"Workspace",
	"InputObject",
	"UIGridLayout",
	"UIAspectRatioConstraint",
	"ImageButton",
} -- stylua: ignore

local function get(url: string): any
	local answer = net.request(url)
	assert(answer.ok, `{url} answered {answer.statusCode}`)
	return serde.decode("json", answer.body)
end

local function has(list: { string }?, name: string): boolean
	return list ~= nil and table.find(list, name) ~= nil
end

local function update()
	local version = get(VERSION)
	local dump = get(string.format(DUMP, version.clientVersionUpload))
	local all, enums = {}, {}
	for _, class in dump.Classes do
		all[class.Name] = class
	end
	for _, enum in dump.Enums do
		enums[enum.Name] = enum
	end

	-- Every class and enum whose name is in our source, and what they build on.
	local wanted: { [string]: boolean }, wantedEnums: { [string]: boolean } = {}, {}
	local function want(name: string)
		while all[name] and not wanted[name] do
			wanted[name] = true
			name = all[name].Superclass
		end
	end
	local function read(dir: string)
		for _, entry in fs.readDir(dir) do
			local path = `{dir}/{entry}`
			if fs.isDir(path) then
				read(path)
			elseif string.sub(entry, -5) == ".luau" then
				local source = fs.readFile(path)
				if not string.find(source, "pixels = ", 1, true) then
					-- In a call, or as a type.
					for name in string.gmatch(source, "[\"'](%u%w+)[\"']") do
						want(name)
					end
					for name in string.gmatch(source, "[:|{%.]%s*(%u%w+)") do
						want(name)
					end
				end
				for name in string.gmatch(source, "Enum%.(%w+)") do
					wantedEnums[name] = enums[name] ~= nil or nil
				end
			end
		end
	end
	read("src")
	for _, name in MORE do
		want(name)
	end

	local lines = {
		"--!strict",
		"-- Made by `lune run tools/roblox_check update` from Roblox's API dump. Don't edit.",
		"-- Only what the game uses. The marks are explained in tools/roblox_check_lib.",
		"-- stylua: ignore start",
		"return {",
		`\tversion = "{version.version}",`,
		"\tclasses = {",
	}
	local names = {}
	for name in wanted do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local class = all[name]
		local parts: { [string]: { string } } = { p = {}, m = {}, e = {}, c = {} }
		for _, member in class.Members do
			local kind = string.lower(string.sub(member.MemberType, 1, 1))
			kind = if member.MemberType == "Function" then "m" elseif kind == "c" then "c" else kind
			local security = member.Security
			local readable = if type(security) == "table" then security.Read == "None" else security == "None"
			local writable = if type(security) == "table" then security.Write == "None" else readable
			local marks = ""
			if has(member.Tags, "NotScriptable") then
				marks ..= "%"
			elseif not readable then
				marks ..= "#"
			elseif kind == "p" and (has(member.Tags, "ReadOnly") or not writable) then
				marks ..= "!"
			end
			marks ..= if has(member.Tags, "Deprecated") then "~" else ""
			marks ..= if has(member.Tags, "Yields") then "*" else ""
			local entry = member.Name .. marks
			if kind == "p" then
				entry ..= ":" .. string.gsub(member.ValueType.Name, "%s", "")
				if member.ValueType.Category == "Enum" then
					wantedEnums[member.ValueType.Name] = true
				end
			end
			-- Old doubles in lower case only cost room, and so do locked members
			-- that no game script could name by accident.
			if not string.find(entry, "~", 1, true) or string.find(member.Name, "^%u") then
				if string.match(member.Name, "^[%w_]+$") then
					table.insert(parts[kind], entry)
				end
			end
		end
		local fields = {}
		if all[class.Superclass] then
			table.insert(fields, `super = "{class.Superclass}"`)
		end
		if not has(class.Tags, "NotCreatable") and not has(class.Tags, "Deprecated") then
			table.insert(fields, "creatable = true")
		end
		if has(class.Tags, "Service") then
			table.insert(fields, "service = true")
		end
		for _, kind in { "p", "m", "e", "c" } do
			if #parts[kind] > 0 then
				table.insert(fields, `{kind} = "{table.concat(parts[kind], " ")}"`)
			end
		end
		table.insert(lines, `\t\t{name} = \{ {table.concat(fields, ", ")} \},`)
	end
	table.insert(lines, "\t},\n\tenums = {")
	local enumNames = {}
	for name in wantedEnums do
		table.insert(enumNames, name)
	end
	table.sort(enumNames)
	for _, name in enumNames do
		local items = {}
		for _, item in enums[name].Items do
			if not has(item.Tags, "Deprecated") then
				table.insert(items, item.Name)
			end
		end
		table.insert(lines, `\t\t{name} = "{table.concat(items, " ")}",`)
	end
	table.insert(lines, "\t},\n}\n")
	fs.writeFile(DATA, table.concat(lines, "\n"))
	print(`{DATA}: {#names} classes and {#enumNames} enums of Roblox {version.version}`)
end

if process.args[1] == "update" then
	update()
	return
end

local Api = (require :: any)("./roblox_check_lib") -- not there before the first update

local sources: { [string]: string } = {}
local paths = Api.files("src")
for _, path in paths do
	sources[path] = fs.readFile(path)
end
local own = Api.ownMethods(sources)
local problems = {}
local longest, longestPath = 0, ""
for _, path in paths do
	table.move(Api.scan(path, sources[path], own), 1, 1000, #problems + 1, problems)
	if #sources[path] > longest then
		longest, longestPath = #sources[path], path
	end
end
local project = serde.decode("json", fs.readFile("default.project.json"))
table.move(Api.scanProject("default.project.json", project), 1, 1000, #problems + 1, problems)

for _, problem in problems do
	print(`{problem.file}:{problem.line}: {problem.text}`)
end
print(
	`{#paths} files against Roblox {Api.version}: {#problems} problems. Longest script: {longest} of {Api.LIMITS.source} letters ({longestPath})`
)
process.exit(if #problems == 0 then 0 else 1)
