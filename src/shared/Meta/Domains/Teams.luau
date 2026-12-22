--!strict
-- Team presets and the showcase unit.

local Economy = require("../../Data/Economy")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

local Teams = {}

Teams.SIZE = 4

-- Presets the player can use right now. Any above this stay saved and visible,
-- but can't be edited or fought with.
function Teams.limit(passes: { [string]: boolean }): number
	return Economy.TEAM_PRESETS_FREE + (if passes.PASS_PRESETS then Economy.TEAM_PRESETS_PASS else 0)
end

-- The team battles use. Falls back to team 1 if the active preset needs a pass
-- that isn't active any more.
function Teams.active(p: Profile, passes: { [string]: boolean }): Types.TeamPreset
	local index = if p.teams.active <= Teams.limit(passes) then p.teams.active else 1
	return p.teams.presets[index]
end

local function checkIndex(ctx: Ctx, index: number): string?
	if index < 1 or index ~= math.floor(index) or index > Economy.TEAM_PRESETS_FREE + Economy.TEAM_PRESETS_PASS then
		return "BAD_ARGS"
	elseif index > Teams.limit(ctx.passes) then
		return "PRESET_LOCKED"
	end
	return nil
end

local function reach(p: Profile, index: number)
	for i = #p.teams.presets + 1, index do
		p.teams.presets[i] = { name = `Team {i}`, slots = { "", "", "", "" } }
	end
end

local function setPreset(p: Profile, ctx: Ctx, args: any): Result
	local err = checkIndex(ctx, args.index)
	if err then
		return { ok = false, err = err }
	end
	if not table.find(Economy.TEAM_NAMES, args.name) then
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

local function setActive(p: Profile, ctx: Ctx, args: any): Result
	local err = checkIndex(ctx, args.index)
	if err then
		return { ok = false, err = err }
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
