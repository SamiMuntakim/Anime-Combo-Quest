--!strict
-- Going on in Infinite Waves from the wave that was just lost, instead of from
-- a checkpoint. A revive is bought in the shop and waits in `commerce.revives`
-- until it is used here, so one that arrives late isn't lost.

local Stages = require("./Stages")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

export type View = {
	wave: number, -- the wave to go on from
	left: number, -- revives this run still allows
	credits: number, -- revives the player has
}

local Revive = {}

Revive.MAX = 3 -- in one run

-- What a revive would do right now; nil and a reason if it would do nothing.
function Revive.view(p: Profile): (View?, string?)
	local waves = p.waves
	if waves.lost == 0 then
		return nil, "NO_RUN_TO_REVIVE"
	elseif table.find(Stages.waveStarts(p), waves.lost) then
		return nil, "REVIVE_NOT_NEEDED" -- that wave is open anyway
	elseif waves.revives >= Revive.MAX then
		return nil, "REVIVE_LIMIT"
	end
	return { wave = waves.lost, left = Revive.MAX - waves.revives, credits = p.commerce.revives }, nil
end

local function use(p: Profile, ctx: Ctx): Result
	local view, err = Revive.view(p)
	if not view then
		return { ok = false, err = err :: string }
	elseif view.credits < 1 then
		return { ok = false, err = "NO_REVIVE" }
	end
	p.commerce.revives -= 1
	p.waves.revives += 1
	p.waves.run = view.wave - 1
	p.waves.lost, p.waves.tries = 0, 0
	table.insert(ctx.log, { name = "wave_revived", fields = { wave = view.wave, used = p.waves.revives } })
	return { ok = true, data = { wave = view.wave } }
end

local actions: { [string]: Types.Action } = {
	use = { args = {}, run = use },
}

Revive.actions = actions

return Revive
