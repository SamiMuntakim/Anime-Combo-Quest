--!strict
-- M2 combat demo: runs a battle locally, one turn at a time, and plays each
-- turn back. Side A is the player (manual, or Auto when toggled). M3 replaces
-- the BattleSim.step calls here with requests to the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clock = require("./Clock")
local Controls = require("./Controls")
local Fx = require("./Fx")
local Hud = require("./Hud")
local Player = require("./Player")
local Sfx = require("./Sfx")
local Stage = require("./Stage")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)

local Demo = {}

-- All seven units with art are here; Shrine Tyrant fights on both sides to fill the eighth place.
-- Slot order matters a lot: this one is close to even on Auto, and Tidebreaker comes before the
-- other High Float chasers because he keeps the target up for them.
local TEAM_A = { "tidebreaker", "orange_fox_ninja", "yellow_flash", "shrine_tyrant" }
local TEAM_B = { "lightning_avenger", "crimson_crow", "shrine_tyrant", "limitless_frost" }

function Demo.start()
	local clock = Clock.new()
	local stage = Stage.new(clock)
	local hud = Hud.new(clock, stage)
	local fx = Fx.new(clock, stage.fx, stage.hud)
	local sfx = Sfx.new()
	local player = Player.new(clock, stage, hud, fx, sfx)
	local controls = Controls.new(clock, stage, sfx)

	player.onPassive = function(unitId)
		controls:pulsePassive(unitId)
	end

	local seed = 1
	local generation = 0

	local function battle()
		generation += 1
		local mine = generation
		clock:reset() -- abandons any battle still playing
		controls:cancel()
		hud:reset()

		local state = BattleSim.new(Snapshot.team(TEAM_A), Snapshot.team(TEAM_B), seed, {
			manual = { A = true },
			secondSideShield = BattleSim.Config.SECOND_SIDE_SHIELD,
		})
		-- Show the units before the first turn, so targets exist to tap.
		local events, awaiting = BattleSim.step(state)
		player:play(events)
		controls:setActors(player.actors)

		while state.phase ~= "ENDED" and generation == mine do
			local input = if awaiting then controls:request(state, awaiting) else nil
			if generation ~= mine then
				return
			end
			events, awaiting = BattleSim.step(state, input)
			player:play(events)
			controls:refresh()
		end
	end

	hud.autoButton.hit.Activated:Connect(function()
		controls:setAuto(not controls.auto)
		hud:light(hud.autoButton, controls.auto)
		hud.autoButton.label.Text = if controls.auto then "AUTO ON" else "AUTO"
	end)
	hud.speedButton.hit.Activated:Connect(function()
		clock.timeScale = if clock.timeScale == 1 then 2 else 1
		hud:light(hud.speedButton, clock.timeScale > 1)
		hud.speedButton.label.Text = `{clock.timeScale}X`
	end)
	hud.skipButton.hit.Activated:Connect(function()
		player.skip = not player.skip
		hud:light(hud.skipButton, player.skip)
		hud.skipButton.label.Text = if player.skip then "SKIP ON" else "SKIP"
	end)
	for _, again in { hud.replayButton, hud.againButton } do
		again.hit.Activated:Connect(function()
			seed += 1
			task.spawn(battle)
		end)
	end
	hud:light(hud.soundButton, true)
	hud.soundButton.hit.Activated:Connect(function()
		sfx.muted = not sfx.muted
		hud:light(hud.soundButton, not sfx.muted)
		hud.soundButton.label.Text = if sfx.muted then "MUTED" else "SOUND"
	end)
	-- After the handlers above, so unmuting is heard.
	for _, b in { hud.autoButton, hud.speedButton, hud.skipButton, hud.replayButton, hud.againButton, hud.soundButton } do
		b.hit.Activated:Connect(function()
			sfx:play("tap")
		end)
	end

	task.spawn(battle)
end

return Demo
