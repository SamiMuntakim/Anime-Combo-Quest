--!strict
-- Team presets and the showcase unit.

local Economy = require("../../Data/Economy")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

local Teams = {}

Teams.SIZE = 4

-- The team battles use.
function Teams.active(p: Profile): Types.TeamPreset
	return p.teams.presets[p.teams.active]
end

local function validIndex(index: number): boolean
	return index >= 1 and index == math.floor(index) and index <= Economy.TEAM_PRESETS
end

local function reach(p: Profile, index: number)
	for i = #p.teams.presets + 1, index do
		p.teams.presets[i] = { name = `Team {i}`, slots = { "", "", "", "" } }
	end
end

local function setPreset(p: Profile, _ctx: Ctx, args: any): Result
	if not validIndex(args.index) then
		return { ok = false, err = "BAD_ARGS" }
	elseif not table.find(Economy.TEAM_NAMES, args.name) then
		return { ok = false, err = "BAD_NAME" }
	end
	local slots: { string } = args.slots
	if #slots ~= Teams.SIZE then
		return { ok = false, err = "BAD_ARGS" }
	end
	local seen = {}
	for _, unitId in slots do
		if unitId ~= "" then
			if not p.roster[unitId] then
				return { ok = false, err = "UNIT_NOT_OWNED" }
			elseif seen[unitId] then
				return { ok = false, err = "DUPLICATE_UNIT" }
			end
			seen[unitId] = true
		end
	end
	reach(p, args.index)
	p.teams.presets[args.index] = { name = args.name, slots = table.clone(slots) }
	return { ok = true, data = {} }
end

local function setActive(p: Profile, _ctx: Ctx, args: any): Result
	if not validIndex(args.index) then
		return { ok = false, err = "BAD_ARGS" }
	end
	reach(p, args.index)
	p.teams.active = args.index
	return { ok = true, data = {} }
end

local function setShowcase(p: Profile, _ctx: Ctx, args: any): Result
	if not p.roster[args.unitId] then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	end
	p.teams.showcase = args.unitId
	return { ok = true, data = {} }
end

local actions: { [string]: Types.Action } = {
	setPreset = { args = { index = "number", name = "string", slots = "strings" }, run = setPreset },
	setActive = { args = { index = "number" }, run = setActive },
	setShowcase = { args = { unitId = "string" }, run = setShowcase },
}

Teams.actions = actions

return Teams
