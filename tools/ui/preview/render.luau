--!strict
-- Takes pictures of a real screen without Studio:
--
--   lune run tools/ui/preview/render <screenId> [state] [option=value ...]
--
-- state   new, midgame (default), buyer, rich, everything, first, or how far the
--         story is won: at-2-5 with Studio's features, live-2-5 with the public ones
-- device  desktop (960x540), phone (852x393 with a notch), tablet, ultrawide, or all.
--         Default: desktop and phone.
-- click   what to tap first, in order: click=Daily,Claim All
-- params  what to open the screen with: params=tab:weekly,unit:crimson_crow
-- date    the day it is there: date=2027-02-20 (events and seasons have dates)
-- wait    seconds to let pass before the picture
-- size    2 doubles the pixels (default 1)
-- out     folder for the PNGs (default /tmp/acq-ui)
-- people  how many others are on the plaza (default 11)
-- barred  1 is a player Roblox bars from paid random items
-- stubs   1 pretends every planned screen exists, so all hub buttons show
--
-- "Gallery" shows every piece of the kit; "list" names the screens.

local fs = require("@lune/fs")
local process = require("@lune/process")

local Calendar = require("../../../src/shared/Meta/Calendar")
local Page = require("./Page")
local States = require("./States")

local options: { [string]: string } = {}
local words: { string } = {}
for _, arg in process.args do
	local key, value = string.match(arg, "^(%w+)=(.*)$")
	if key then
		options[key] = value :: string
	else
		table.insert(words, arg)
	end
end

local wanted, stateName = words[1], words[2] or "midgame"
local gallery = wanted ~= nil and string.lower(wanted) == "gallery"

if not wanted or wanted == "list" then
	local page = Page.new()
	print("Screens: " .. table.concat(page:module("Screens").list(), ", "))
	print("States:  " .. table.concat(States.order, ", "))
	process.exit(0)
end

local out = options.out or "/tmp/acq-ui"
if not fs.isDir(out) then
	fs.writeDir(out)
end
local devices = if options.device == "all"
	then { "desktop", "phone", "tablet", "ultrawide" }
	elseif options.device then { options.device }
	else { "desktop", "phone" }

local params: { [string]: string } = {}
for pair in string.gmatch(options.params or "", "[^,]+") do
	local key, value = string.match(pair, "^([^:]+):(.*)$")
	params[key :: string] = value :: string
end

local now: number? = nil
if options.date then
	local year, month, day = string.match(options.date, "^(%d+)-(%d+)-(%d+)$")
	assert(year, "write the date like 2027-02-20")
	now = Calendar.utc(tonumber(year) :: number, tonumber(month) :: number, tonumber(day) :: number)
		+ 12 * Calendar.HOUR
end

local troubled = false
for _, device in devices do
	local page = Page.new({
		state = stateName,
		device = device,
		now = now,
		stubs = options.stubs == "1",
		gallery = gallery,
		people = tonumber(options.people) or 11,
		edit = if options.barred == "1"
			then function(state)
				state.restricted = true
			end
			else nil,
	})
	local id: string? = nil
	for _, name in page:module("Screens").list() do
		if string.lower(name) == string.lower(wanted) then
			id = name
		end
	end
	assert(id, `no screen "{wanted}"; try: lune run tools/ui/preview/render list`)
	if page:module("App/Router").current() ~= id and not page:open(id, params) then
		print(`{id} can't be opened by "{stateName}": it is locked or switched off for them`)
		process.exit(1)
	end
	for query in string.gmatch(options.click or "", "[^,]+") do
		page:click(query)
	end
	page:step(tonumber(options.wait) or 0.4)
	local tag = if options.name then options.name else `{string.lower(id)}-{stateName}`
	local path = `{out}/{tag}-{device}.png`
	page:shoot(path, tonumber(options.size))
	print(path)
	for _, problem in page:problems() do
		troubled = true
		print("  ! " .. problem)
	end
end
process.exit(if troubled then 1 else 0)
