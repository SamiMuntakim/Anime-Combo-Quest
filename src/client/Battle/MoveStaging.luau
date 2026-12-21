--!strict
-- How each move with its own animation is staged: where the unit travels and
-- what happens around it. Frame timings, contact frames and attached effects
-- come from the unit's sprite data. Safe to tune by hand.

export type EffectPlacement = {
	at: "TARGETS"?, -- play on the ground under every target instead of on the caster
	offset: Vector2?, -- extra canvas pixels
}

export type Staging = {
	dashIn: boolean?, -- run up in the DASH pose before the clip starts
	travel: { number }?, -- { first, last } clip frames during which the unit closes in
	distance: number?, -- how far from the target it stops, in canvas pixels
	dim: number?, -- how dark the arena gets
	effects: { [string]: EffectPlacement }?,
}

local MoveStaging: { [string]: Staging } = {
	lightning_avenger_attack = { dashIn = true, distance = 80 },
	-- Charges at home, sprints on frames 5-6, palm lands on frame 7.
	lightning_avenger_skill = { travel = { 5, 6 }, distance = 58, dim = 0.45 },
	-- Runs down the target dragging the blade, first cut on frame 4.
	lightning_avenger_chase = { travel = { 1, 3 }, distance = 84 },
	lightning_avenger_ult = {
		dim = 0.65,
		effects = {
			eye = { offset = Vector2.new(0, -80) }, -- clears the HP bar and move name
			inferno = { at = "TARGETS" },
		},
	},
}

return MoveStaging
