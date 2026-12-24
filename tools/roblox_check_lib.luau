--!strict
-- Roblox's own list of classes, members and enums, for tools/roblox_check and for
-- the fake Roblox in tools/ui/preview and tests/lib. The data is a small cut of
-- the official API dump: `lune run tools/roblox_check update` makes it again.

local fs = require("@lune/fs")

local Data = require("./roblox_check_api")

export type Member = {
	name: string,
	kind: "property" | "method" | "event" | "callback",
	type: string, -- of a property
	readOnly: boolean, -- game scripts can read it, not write it
	locked: boolean, -- not for game scripts at all
	hidden: boolean, -- only for the place file (default.project.json)
	deprecated: boolean,
	yields: boolean,
}
export type Class = { super: string?, creatable: boolean, service: boolean, members: { [string]: Member } }

local Api = { version = Data.version }

local KINDS = { p = "property", m = "method", e = "event", c = "callback" }
local classes: { [string]: Class } = {}

-- "Name:type" with marks after the name: ! read only, # locked, % file only,
-- ~ deprecated, * yields.
local function parse(kind: any, list: string, into: { [string]: Member })
	for word in string.gmatch(list, "%S+") do
		local name, marks, valueType = string.match(word, "^([%w_]+)([!#%%~%*]*):?(.*)$")
		assert(name and marks and valueType, `unreadable entry "{word}"`)
		into[name] = {
			name = name,
			kind = kind,
			type = valueType,
			readOnly = string.find(marks, "!", 1, true) ~= nil,
			locked = string.find(marks, "#", 1, true) ~= nil,
			hidden = string.find(marks, "%", 1, true) ~= nil,
			deprecated = string.find(marks, "~", 1, true) ~= nil,
			yields = string.find(marks, "*", 1, true) ~= nil,
		}
	end
end

-- With everything it inherits. Nil for a class that isn't in the data.
function Api.class(name: string): Class?
	local known = classes[name]
	if known then
		return known
	end
	local raw = (Data.classes :: any)[name]
	if not raw then
		return nil
	end
	local above = if raw.super then Api.class(raw.super) else nil
	local members = if above then table.clone(above.members) else {}
	for short, kind in KINDS do
		parse(kind, raw[short] or "", members)
	end
	local class: Class =
		{ super = raw.super, creatable = raw.creatable == true, service = raw.service == true, members = members }
	classes[name] = class
	return class
end

function Api.member(class: string, name: string): Member?
	local found = classes[class] or Api.class(class) -- asked for every read and write in the fakes
	return if found then found.members[name] else nil
end

function Api.isA(class: string, other: string): boolean
	local at: string? = class
	while at do
		if at == other then
			return true
		end
		local raw = (Data.classes :: any)[at]
		at = if raw then raw.super else nil
	end
	return false
end

-- What is wrong with a game script using this member, or nil.
function Api.problem(class: string, name: string): string?
	local member = Api.member(class, name)
	if not member then
		return `{name} is not a valid member of {class}`
	elseif member.locked or member.hidden then
		return `{class}.{name} can't be used by game scripts`
	elseif member.deprecated then
		return `{class}.{name} is deprecated`
	end
	return nil
end

function Api.enumHas(enum: string, item: string): boolean?
	local items = (Data.enums :: any)[enum]
	return if items then string.find(` {items} `, ` {item} `, 1, true) ~= nil else nil
end

---------------------------------------------------------------------------
-- What remotes and DataStores refuse
---------------------------------------------------------------------------

-- Mixed or odd keys, gaps, NaN, functions, broken UTF-8. Remotes would quietly
-- change some of these; DataStores answer with an error.
function Api.checkPlain(value: any, path: string)
	local kind = type(value)
	if kind == "table" then
		assert(getmetatable(value) == nil, `{path} has a metatable`)
		local count, strings = 0, 0
		for key, item in value do
			count += 1
			strings += if type(key) == "string" then 1 else 0
			Api.checkPlain(item, `{path}.{tostring(key)}`)
		end
		assert(strings == count or (strings == 0 and #value == count), `{path} mixes keys or has gaps`)
	elseif kind == "number" then
		assert(value == value and math.abs(value) < math.huge, `{path} is not a finite number`)
	elseif kind == "string" then
		assert(utf8.len(value), `{path} is not valid UTF-8`)
	else
		assert(kind == "boolean" or kind == "nil", `{path} is a {kind}`)
	end
end

---------------------------------------------------------------------------
-- Reading our source
---------------------------------------------------------------------------

export type Problem = { file: string, line: number, text: string }

-- The code with comments blanked out, and strings too unless `keepStrings`.
-- Line breaks stay, so line numbers do.
function Api.strip(source: string, keepStrings: boolean?): string
	local out: { string } = {}
	local at, size = 1, #source
	local function blank(to: number)
		table.insert(out, (string.gsub(string.sub(source, at, to), "[^\n]", " ")))
		at = to + 1
	end
	while at <= size do
		local from = string.find(source, "[%-\"'`%[]", at)
		if not from then
			table.insert(out, string.sub(source, at))
			break
		end
		table.insert(out, string.sub(source, at, from - 1))
		at = from
		local char = string.sub(source, at, at)
		local comment = string.sub(source, at, at + 1) == "--"
		local level = string.match(source, "^%[(=*)%[", if comment then at + 2 else at)
		if level and (comment or char == "[") then
			local _, stop = string.find(source, `]{level}]`, at, true)
			if comment or not keepStrings then
				blank(stop or size)
			else
				table.insert(out, string.sub(source, at, stop or size))
				at = (stop or size) + 1
			end
		elseif comment then
			blank((string.find(source, "\n", at, true) or size + 1) - 1)
		elseif char == '"' or char == "'" then
			local stop = at + 1
			while stop <= size and string.sub(source, stop, stop) ~= char do
				stop += if string.sub(source, stop, stop) == "\\" then 2 else 1
			end
			if keepStrings then
				table.insert(out, string.sub(source, at, stop))
				at = stop + 1
			else
				blank(math.min(stop, size))
			end
		else
			table.insert(out, char) -- a lone [ or -, or a `text {code}` that is read as code
			at += 1
		end
	end
	return table.concat(out)
end

-- Every .luau file under a folder, in a fixed order.
function Api.files(dir: string, into: { string }?): { string }
	local out: { string } = into or {}
	local entries = fs.readDir(dir)
	table.sort(entries)
	for _, entry in entries do
		local path = `{dir}/{entry}`
		if fs.isDir(path) then
			Api.files(path, out)
		elseif string.sub(entry, -5) == ".luau" then
			table.insert(out, path)
		end
	end
	return out
end

-- Services with nothing in them, or an error, on the other side.
local SERVER_ONLY = {
	"DataStoreService",
	"MemoryStoreService",
	"MessagingService",
	"ServerScriptService",
	"ServerStorage",
}
local CLIENT_ONLY = { "ContextActionService", "GuiService", "StarterGui", "UserInputService" }
-- Members that error or stay silent on the other side.
local CLIENT_MEMBERS = {
	"FireServer",
	"InvokeServer",
	"OnClientEvent",
	"OnClientInvoke",
	"LocalPlayer",
	"RenderStepped",
	"PreRender",
	"BindToRenderStep",
	"SetCore",
	"SetCoreGuiEnabled",
}
local SERVER_MEMBERS = {
	"FireClient",
	"FireAllClients",
	"InvokeClient",
	"OnServerEvent",
	"OnServerInvoke",
	"BindToClose",
	"ProcessReceipt",
	"BindReceiptHandler",
	"GetUsersPriceLevelsAsync",
	"LogCustomEvent",
	"LogEconomyEvent",
	"LogOnboardingFunnelStepEvent",
}
-- Methods of values that aren't instances.
local OTHER_METHODS = {}
for _, name in
	{
		"Connect",
		"Once",
		"Wait",
		"Disconnect",
		"Fire",
		"Lerp",
		"ToHSV",
		"ToHex",
		"Min",
		"Max",
		"Dot",
		"Abs",
		"Floor",
		"NextNumber",
		"NextInteger",
		"GetEnumItems",
		"Destroy",
	} -- stylua: ignore
do
	OTHER_METHODS[name] = true
end
local OLD_GLOBALS = { "wait", "spawn", "delay", "tick", "elapsedTime", "settings", "stats", "version", "LoadLibrary" }

Api.LIMITS = {
	source = 200000, -- letters in one script; Studio can't edit or sync a longer one
	image = 1024, -- pixels along each side of an EditableImage
}

-- Methods our own code defines, so `x:Name(` can be told from a Roblox call.
function Api.ownMethods(files: { [string]: string }): { [string]: boolean }
	local own = {}
	for _, code in files do
		for name in string.gmatch(code, "function%s+[%w_%.]+[%.:]([%w_]+)") do
			own[name] = true
		end
		-- From the start of the word: some words are pictures, 100,000 letters long.
		for name in string.gmatch(code, "%f[%w_]([%w_]+)%s*[=:]%s*function") do
			own[name] = true
		end
	end
	return own
end

-- Any Roblox method, of any class in the data.
local function anyMethod(name: string): boolean
	if OTHER_METHODS[name] then
		return true
	end
	for class in Data.classes :: any do
		local member = Api.member(class, name)
		if member and member.kind == "method" and not member.locked then
			return true
		end
	end
	return false
end

-- Reads one file for calls Roblox would refuse. `side` is where it runs.
function Api.scan(path: string, source: string, own: { [string]: boolean }?): { Problem }
	local problems: { Problem } = {}
	local side = string.match(path, "^src/(%w+)/") or "shared"
	-- The pixels of painted art are one long string, and reading them as code takes minutes.
	local painted = string.find(path, "/SpriteData/", 1, true) and string.find(source, "\nreturn \"", 1, true)
	local quoted = if painted then "" else Api.strip(source, true)
	local code = if painted then "" else Api.strip(source)
	local function report(at: number, text: string)
		local _, breaks = string.gsub(string.sub(source, 1, at), "\n", "")
		table.insert(problems, { file = path, line = breaks + 1, text = text })
	end
	local function has(list: { string }, name: string): boolean
		return table.find(list, name) ~= nil
	end

	if #source >= Api.LIMITS.source then
		report(1, `{#source} letters: Roblox scripts may have {Api.LIMITS.source}`)
	end
	-- Generated pictures: nothing in them but numbers.
	if string.find(source, "pixels = ", 1, true) and string.find(source, "palette = ", 1, true) then
		for key, value in string.gmatch(source, "\n%s*(%l+) = (%d+),") do
			local pixels = tonumber(value) :: number
			if (key == "width" or key == "height") and pixels > Api.LIMITS.image then
				report(1, `an image {pixels} pixels in {key}: EditableImage allows {Api.LIMITS.image}`)
			end
		end
		return problems
	end

	for at, class in string.gmatch(quoted, "()Instance%.new%(%s*[\"'](%w+)[\"']") :: any do
		local known = Api.class(class)
		if not known then
			report(at, `{class} is not in tools/roblox_check_api: run "lune run tools/roblox_check update"`)
		elseif not known.creatable then
			report(at, `Instance.new can't create a {class}`)
		end
	end

	-- Luau may forget an instance while it is still on screen.
	for at, name in string.gmatch(quoted, "()%[?(%u%w+)%]?[^\n]*__mode") :: any do
		local line = string.match(source, "[^\n]*", at) or ""
		-- Fine where a lost entry is only looked up or made again.
		if Api.isA(name, "Instance") and not string.find(line, "-- only a cache", 1, true) then
			report(at, `a weak table can lose a {name} that is still in the game`)
		end
	end

	local services: { [string]: string } = {}
	for at, class in string.gmatch(quoted, "()game:GetService%(%s*[\"'](%w+)[\"']") :: any do
		local known = Api.class(class)
		if not known or not known.service then
			report(at, `{class} is not a service in tools/roblox_check_api`)
		elseif side ~= "server" and has(SERVER_ONLY, class) then
			report(at, `{class} only works on the server`)
		elseif side ~= "client" and has(CLIENT_ONLY, class) then
			report(at, `{class} only works on the client`)
		end
	end
	for name, class in string.gmatch(quoted, "local%s+([%w_]+)%s*=%s*game:GetService%(%s*[\"'](%w+)[\"']") do
		services[name] = class
	end
	for name, class in services do
		for at, member in string.gmatch(code, `()%f[%w_]{name}[%.:]([%a_][%w_]*)`) :: any do
			local before = string.sub(code, at - 1, at - 1)
			-- Children of a service are found by name too.
			local child = class == "ReplicatedStorage" and not Api.member(class, member)
			if before ~= "." and before ~= ":" and not child then
				local problem = Api.problem(class, member)
				if problem then
					report(at, problem)
				end
			end
		end
	end

	for at, enum, item in string.gmatch(code, "()%f[%w]Enum%.(%w+)%.?(%w*)") :: any do
		local found = Api.enumHas(enum, item)
		if found == nil then
			report(at, `Enum.{enum} is not in tools/roblox_check_api`)
		elseif item ~= "" and not found and item ~= "GetEnumItems" then
			report(at, `Enum.{enum} has no {item}`)
		end
	end

	for at, member in string.gmatch(code, "()[%.:](%u%w*)") :: any do
		if side ~= "client" and has(CLIENT_MEMBERS, member) then
			report(at, `{member} only works on the client`)
		elseif side ~= "server" and has(SERVER_MEMBERS, member) then
			report(at, `{member} only works on the server`)
		end
	end
	for at, method in string.gmatch(code, "():(%u%w*)%(") :: any do
		if not (own and own[method]) and not anyMethod(method) then
			report(at, `no Roblox class we use has a method {method}`)
		end
	end
	for _, name in OLD_GLOBALS do
		for at in string.gmatch(code, `()%f[%w_]{name}%(`) :: any do
			local before = string.sub(code, math.max(1, at - 9), at - 1)
			if not string.find(before, "[%.:]$") and not string.find(before, "function%s+$") then
				if
					not string.find(code, `function%s+{name}%f[^%w_]`) and not string.find(code, `local%s+{name}%s*=`)
				then
					report(at, `{name}() is old or not for games; use the task library or os.clock`)
				end
			end
		end
	end
	return problems
end

-- Project settings the game can't do without.
local NEEDED: { [string]: any } = {
	["Players.CharacterAutoLoads"] = false, -- there is no 3D world to spawn in
	["StarterGui.ScreenOrientation"] = "LandscapeSensor",
	-- Without it, whatever is turned sticks out of the frame that should cut it off.
	["StarterGui.ClipsDescendantsSupportsRotation"] = "Enabled",
	["Workspace.SignalBehavior"] = "Deferred", -- what the fakes do; Roblox's own templates have it too
}

-- The properties set in a Rojo project.
function Api.scanProject(path: string, project: any): { Problem }
	local problems: { Problem } = {}
	local set: { [string]: any } = {}
	local function walk(node: any, name: string)
		local class = node["$className"] or name
		for key, value in node["$properties"] or {} do
			local member = Api.member(class, key)
			set[`{class}.{key}`] = value
			if not member or member.kind ~= "property" then
				table.insert(problems, { file = path, line = 1, text = `{class} has no property {key}` })
			elseif type(value) == "string" and Api.enumHas(member.type, value) == false then
				table.insert(problems, { file = path, line = 1, text = `{class}.{key} can't be {value}` })
			end
		end
		for key, child in node do
			if type(child) == "table" and string.sub(key, 1, 1) ~= "$" then
				walk(child, key)
			end
		end
	end
	walk(project.tree, "DataModel")
	for key, value in NEEDED do
		if set[key] ~= value then
			table.insert(
				problems,
				{ file = path, line = 1, text = `{key} must be {value}: the game is tested that way` }
			)
		end
	end
	return problems
end

return Api
