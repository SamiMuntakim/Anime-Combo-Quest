--!strict
-- M2 combat proof: simulates an auto battle locally (no server yet) and plays
-- it back. M3 replaces BattleSim.run here with events streamed from the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clock = require("./Clock")
local Fx = require("./Fx")
local Hud = require("./Hud")
local Player = require("./Player")
local Stage = require("./Stage")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)

local Demo = {}

local TEAM_A = { "gale_ronin", "flame_fist", "iron_monk", "venom_shade" } -- the GDD §5.10 chain team
local TEAM_B = { "lotus_sage", "iron_monk", "venom_shade", "flame_fist" }

function Demo.start()
	local clock = Clock.new()
	local stage = Stage.new(clock)
	local hud = Hud.new(clock, stage.hud)
	local fx = Fx.new(clock, stage.fx, stage.hud)
	local player = Player.new(clock, stage, hud, fx)

	local seed = 1

	local function run()
		clock:reset() -- abandons any battle still playing
		hud:reset()
		local _, log = BattleSim.run(Snapshot.team(TEAM_A), Snapshot.team(TEAM_B), seed)
		task.spawn(function()
			player:play(log)
		end)
	end

	hud.speedButton.Activated:Connect(function()
		clock.timeScale = if clock.timeScale == 1 then 2 else 1
		hud.speedButton.Text = `{clock.timeScale}X`
	end)
	hud.skipButton.Activated:Connect(function()
		player.skip = not player.skip
		hud.skipButton.Text = if player.skip then "SKIP:ON" else "SKIP:OFF"
	end)
	hud.replayButton.Activated:Connect(function()
		seed += 1
		run()
	end)

	run()
end

return Demo
