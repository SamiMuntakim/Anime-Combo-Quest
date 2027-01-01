--!strict
-- Stand-in Roblox instances for running client code in Lune. Every member is
-- checked against Roblox's API (tools/roblox_check_lib): unknown, read-only, locked
-- and deprecated ones are errors, and so is a value of the wrong type. Defaults come
-- from Lune's class list.

local roblox = require("@lune/roblox")

local Api = require("../../roblox_check_lib")
local Signal = require("./Signal")

-- World supplies these; see World.luau.
export type Host = {
	dirty: boolean, -- something changed since the last layout
	layout: () -> (), -- fills `box` of every GuiObject
	spawn: (fn: (...any) -> ...any, ...any) -> (),
	invoke: (name: string, args: any) -> any, -- a RemoteFunction call
	heard: (remote: string, ...any) -> (), -- FireServer on a RemoteEvent
}

-- What Layout.luau works out for one object, in screen pixels.
export type Box = {
	x: number,
	y: number,
	w: number,
	h: number,
	scale: number, -- every UIScale above, multiplied
	textSize: number?, -- after TextScaled and UIScale
	lines: { any }?,
	textW: number?,
	textH: number?,
	contentW: number?, -- layouts
	contentH: number?,
	canvasW: number?, -- scrolling frames
	canvasH: number?,
}

export type State = {
	class: string,
	props: { [string]: any },
	children: { any },
	parent: any,
	signals: { [string]: any },
	changed: { [string]: any },
	attributes: { [string]: any },
	destroyed: boolean,
	box: Box?,
	pixels: any, -- EditableImage: { width, height, data }
	path: string?, -- ModuleScript: source file
	id: number,
}

local Instances = {}

local NIL, MISSING = {}, {}
local templates: { [string]: any } = {}
local defaults: { [string]: { [string]: any } } = {}
local enums: { [string]: any } = {}

-- Lune makes a new object for every enum lookup; Roblox does not, and code uses
-- enum items as table keys.
local function sameEnum(item: any): any
	local key = tostring(item)
	if enums[key] == nil then
		enums[key] = item
	end
	return enums[key]
end

Instances.Enum = setmetatable({}, {
	__index = function(self: any, typeName: string)
		local real = (roblox.Enum :: any)[typeName]
		local wrapped = setmetatable({}, {
			__index = function(_, itemName: string)
				if itemName == "GetEnumItems" then
					return function()
						local items = {}
						for i, item in real:GetEnumItems() do
							items[i] = sameEnum(item)
						end
						return items
					end
				end
				return sameEnum(real[itemName])
			end,
		})
		rawset(self, typeName, wrapped)
		return wrapped
	end,
})

-- Members Lune's class list can't give a default for.
local EXTRA: { [string]: any } = {
	Font = Instances.Enum.Font.SourceSans,
}
local COMPUTED: { [string]: (Box) -> any } = {
	AbsolutePosition = function(b)
		return roblox.Vector2.new(b.x, b.y)
	end,
	AbsoluteSize = function(b)
		return roblox.Vector2.new(b.w, b.h)
	end,
	AbsoluteContentSize = function(b)
		return roblox.Vector2.new(b.contentW or 0, b.contentH or 0)
	end,
	AbsoluteCanvasSize = function(b)
		return roblox.Vector2.new(b.canvasW or b.w, b.canvasH or b.h)
	end,
	AbsoluteWindowSize = function(b)
		return roblox.Vector2.new(b.w, b.h)
	end,
	TextBounds = function(b)
		return roblox.Vector2.new(b.textW or 0, b.textH or 0)
	end,
	TextFits = function(b)
		return (b.textW or 0) <= b.w + 0.5 and (b.textH or 0) <= b.h + 0.5
	end,
}
local function template(class: string): any
	if templates[class] == nil then
		local ok, made = pcall(roblox.Instance.new, class :: any)
		templates[class] = if ok then made else false
	end
	return templates[class]
end

-- For what Lune's class list doesn't know.
local PLAIN: { [string]: any } =
	{ bool = false, int = 0, int64 = 0, float = 0, double = 0, string = "", ContentId = "" }

-- The default of a property, NIL for "nil by default", or nil if there is no such member.
local function defaultOf(class: string, key: string): any
	local known = defaults[class]
	if not known then
		known = {}
		defaults[class] = known
	end
	if known[key] == MISSING then
		return nil
	elseif known[key] ~= nil then
		return known[key]
	end
	local value: any = MISSING
	local real = template(class)
	local member = Api.member(class, key)
	if not member or member.kind ~= "property" then
		known[key] = MISSING
		return nil
	end
	if real then
		local ok, result = pcall(function()
			return real[key]
		end)
		if ok then
			value = if result == nil then NIL elseif typeof(result) == "EnumItem" then sameEnum(result) else result
		elseif EXTRA[key] and string.find(tostring(result), "malformed") then
			value = EXTRA[key]
		end
	end
	if value == MISSING then
		value = PLAIN[member.type]
		if value == nil then
			value = NIL
		end
	end
	known[key] = value
	if value == MISSING then
		return nil
	end
	return value
end

local methods: { [string]: (...any) -> ...any } = {}
local meta = {}

local function state(node: any): State
	return rawget(node, "_")
end

function Instances.is(value: any): boolean
	return type(value) == "table" and getmetatable(value) == meta
end

function Instances.state(node: any): State
	return state(node)
end

local function nameOf(node: any): string
	return state(node).props.Name or state(node).class
end

function Instances.path(node: any): string
	local parts = {}
	local at = node
	while at and state(at).class ~= "DataModel" do
		table.insert(parts, 1, nameOf(at))
		at = state(at).parent
	end
	return table.concat(parts, ".")
end

local function hostOf(node: any): Host
	return rawget(node, "host")
end

local function signal(node: any, bucket: string, key: string): any
	local signals = (state(node) :: any)[bucket]
	if not signals[key] then
		signals[key] = Signal.new(hostOf(node).spawn)
	end
	return signals[key]
end

function Instances.fire(node: any, event: string, ...: any)
	local found = state(node).signals[event]
	if found then
		found:Fire(...)
	end
end

local function fireChanged(node: any, key: string)
	local s = state(node)
	if s.changed[key] then
		s.changed[key]:Fire()
	end
	if s.signals.Changed then
		s.signals.Changed:Fire(key)
	end
end
Instances.fireChanged = fireChanged

local function setParent(node: any, parent: any)
	local s = state(node)
	if s.destroyed and parent ~= nil then
		error(`The Parent property of {nameOf(node)} is locked: it was destroyed`, 3)
	end
	if parent ~= nil and not Instances.is(parent) then
		error(`Parent of {nameOf(node)} must be an Instance, got {type(parent)}`, 3)
	end
	if s.parent == parent then
		return
	end
	if s.parent then
		local siblings = state(s.parent).children
		local at = table.find(siblings, node)
		if at then
			table.remove(siblings, at)
		end
		Instances.fire(s.parent, "ChildRemoved", node)
	end
	s.parent = parent
	hostOf(node).dirty = true
	if parent then
		table.insert(state(parent).children, node)
		Instances.fire(parent, "ChildAdded", node)
	end
	fireChanged(node, "Parent")
end

local function assign(node: any, key: string, value: any)
	local s = state(node)
	if key == "Parent" then
		setParent(node, value)
		return
	end
	local member = Api.member(s.class, key)
	if member and member.kind == "callback" then
		s.props[key] = value
		return
	elseif not member or member.locked or member.hidden or member.deprecated then
		error(`{Api.problem(s.class, key)} ("{Instances.path(node)}")`, 3)
	elseif member.readOnly or member.kind ~= "property" then
		error(`{key} of {s.class} "{Instances.path(node)}" is read only`, 3)
	end
	local default = defaultOf(s.class, key)
	local want = if default == NIL then "Instance" else typeof(default)
	local got = if Instances.is(value) then "Instance" else typeof(value)
	if want == "string" and got == "number" then
		value = tostring(value)
	elseif want == "string" and typeof(value) ~= "string" then
		error(`{key} of {s.class} "{Instances.path(node)}" must be a string, got {got}`, 3)
	elseif want == "Instance" then
		if value ~= nil and got ~= "Instance" then
			error(`{key} of {s.class} must be an Instance, got {got}`, 3)
		end
	elseif want ~= got and not (want == "Content" and type(value) == "table") then
		error(`{key} of {s.class} "{Instances.path(node)}" must be a {want}, got {got}`, 3)
	elseif want == "EnumItem" then
		local enumType = string.match(tostring(default), "^Enum%.(%w+)")
		if string.match(tostring(value), "^Enum%.(%w+)") ~= enumType then
			error(`{key} of {s.class} must be an Enum.{enumType}, got {value}`, 3)
		end
		value = sameEnum(value)
	elseif want == "number" and value ~= value then
		error(`{key} of {s.class} "{Instances.path(node)}" is not a number (NaN)`, 3)
	end
	if s.props[key] == value and value ~= nil then
		return
	end
	s.props[key] = if value == nil then NIL else value
	if key == "Font" then
		s.props.FontFace = nil -- in Roblox the two are one setting
	end
	hostOf(node).dirty = true
	fireChanged(node, key)
end

function meta.__index(node: any, key: string): any
	local s: State = rawget(node, "_")
	local member = Api.member(s.class, key)
	if member and (member.locked or member.hidden or member.deprecated) then
		error(`{Api.problem(s.class, key)} ("{Instances.path(node)}")`, 2)
	elseif member and member.kind == "method" then
		return methods[key] or error(`the preview has no {s.class}:{key} yet; add it to Instances.luau`, 2)
	end
	if key == "Parent" then
		return s.parent
	elseif key == "ClassName" then
		return s.class
	elseif key == "Name" then
		return nameOf(node)
	end
	local value = s.props[key]
	if value ~= nil then
		return if value == NIL then nil else value
	end
	if COMPUTED[key] then
		local host = hostOf(node)
		if host.dirty then
			host.layout()
		end
		local box = s.box
		return if box then COMPUTED[key](box) else roblox.Vector2.new(0, 0)
	end
	local default = defaultOf(s.class, key)
	if default ~= nil then
		return if default == NIL then nil else default
	end
	if member and member.kind == "event" then
		return signal(node, "signals", key)
	end
	for _, child in s.children do
		if nameOf(child) == key then
			return child
		end
	end
	error(`{key} is not a valid member of {s.class} "{Instances.path(node)}"`, 2)
end

meta.__newindex = assign
meta.__tostring = nameOf

function methods.IsA(node: any, class: string): boolean
	return Api.isA(state(node).class, class)
end

function methods.GetChildren(node: any): { any }
	return table.clone(state(node).children)
end

function methods.GetDescendants(node: any): { any }
	local out = {}
	local function walk(at: any)
		for _, child in state(at).children do
			table.insert(out, child)
			walk(child)
		end
	end
	walk(node)
	return out
end

function methods.FindFirstChild(node: any, name: string, recursive: boolean?): any
	for _, child in state(node).children do
		if nameOf(child) == name then
			return child
		end
	end
	if recursive then
		for _, child in state(node).children do
			local found = methods.FindFirstChild(child, name, true)
			if found then
				return found
			end
		end
	end
	return nil
end

function methods.FindFirstChildOfClass(node: any, class: string): any
	for _, child in state(node).children do
		if state(child).class == class then
			return child
		end
	end
	return nil
end

function methods.FindFirstChildWhichIsA(node: any, class: string): any
	for _, child in state(node).children do
		if child:IsA(class) then
			return child
		end
	end
	return nil
end

function methods.FindFirstAncestorWhichIsA(node: any, class: string): any
	local at = state(node).parent
	while at do
		if at:IsA(class) then
			return at
		end
		at = state(at).parent
	end
	return nil
end
methods.FindFirstAncestorOfClass = methods.FindFirstAncestorWhichIsA

function methods.FindFirstAncestor(node: any, name: string): any
	local at = state(node).parent
	while at and nameOf(at) ~= name do
		at = state(at).parent
	end
	return at
end

function methods.WaitForChild(node: any, name: string, timeout: number?): any
	local found = methods.FindFirstChild(node, name)
	if not found and not timeout then
		error(`WaitForChild("{name}") would wait forever on {Instances.path(node)}`, 2)
	end
	return found
end

function methods.IsDescendantOf(node: any, ancestor: any): boolean
	local at = state(node).parent
	while at do
		if at == ancestor then
			return true
		end
		at = state(at).parent
	end
	return false
end

function methods.IsAncestorOf(node: any, other: any): boolean
	return methods.IsDescendantOf(other, node)
end

function methods.GetFullName(node: any): string
	return Instances.path(node)
end

function methods.GetPropertyChangedSignal(node: any, key: string): any
	local member = Api.member(state(node).class, key)
	assert(member and member.kind == "property", `{key} is not a property of {state(node).class}`)
	return signal(node, "changed", key)
end

function methods.SetAttribute(node: any, key: string, value: any)
	state(node).attributes[key] = value
end

function methods.GetAttribute(node: any, key: string): any
	return state(node).attributes[key]
end

function methods.Destroy(node: any)
	local s = state(node)
	if s.destroyed then
		return
	end
	Instances.fire(node, "Destroying")
	setParent(node, nil)
	s.destroyed = true
	for _, child in table.clone(s.children) do
		methods.Destroy(child)
	end
	for _, found in s.signals do
		found:DisconnectAll()
	end
	for _, found in s.changed do
		found:DisconnectAll()
	end
end

function methods.ClearAllChildren(node: any)
	for _, child in table.clone(state(node).children) do
		methods.Destroy(child)
	end
end

function methods.Clone(node: any): any
	local s = state(node)
	local copy = Instances.new(hostOf(node), s.class)
	for key, value in s.props do
		state(copy).props[key] = value
	end
	for _, child in s.children do
		methods.Clone(child).Parent = copy
	end
	return copy
end

-- Sound, TextBox, remotes, EditableImage.
function methods.Play(node: any)
	local played = rawget(node, "played") or 0
	rawset(node, "played", played + 1)
	state(node).props.IsPlaying = true
end
function methods.Pause(node: any)
	state(node).props.IsPlaying = false
end
function methods.Resume(node: any)
	state(node).props.IsPlaying = true
end
function methods.Stop(node: any)
	state(node).props.IsPlaying = false
end
function methods.CaptureFocus(node: any)
	Instances.fire(node, "Focused")
end
function methods.ReleaseFocus(node: any, submitted: boolean?)
	Instances.fire(node, "FocusLost", submitted == true)
end
function methods.IsFocused(): boolean
	return false
end
function methods.InvokeServer(node: any, name: string, args: any): any
	Api.checkPlain(args, name)
	return hostOf(node).invoke(name, args)
end
function methods.FireServer(node: any, ...: any)
	for i, value in { ... } do
		Api.checkPlain(value, `argument {i} of {nameOf(node)}`)
	end
	hostOf(node).heard(nameOf(node), ...)
end
function methods.WritePixelsBuffer(node: any, at: any, size: any, data: buffer)
	assert(at.X == 0 and at.Y == 0, "the preview only supports writing a whole image")
	assert(buffer.len(data) == size.X * size.Y * 4, "pixel buffer has the wrong size")
	state(node).pixels = { width = size.X, height = size.Y, data = data }
end

local nextId = 0
function Instances.new(host: Host, class: string, parent: any): any
	if not Api.class(class) then
		error(`no class {class} in tools/roblox_check_api: run "lune run tools/roblox_check update"`, 3)
	end
	nextId += 1
	local s: State = {
		class = class,
		props = {},
		children = {},
		parent = nil,
		signals = {},
		changed = {},
		attributes = {},
		destroyed = false,
		box = nil,
		pixels = nil,
		path = nil,
		id = nextId,
	}
	local node = setmetatable({ _ = s, host = host }, meta) :: any
	if parent then
		node.Parent = parent
	end
	return node
end

return Instances
