--!strict
-- Combat test bench for Studio: every story stage open, no menus and nothing saved.
-- Set the attribute `BattleDemo` on Workspace to true to start here instead of in the
-- game (init.client). Side A is the player (manual, or Auto when toggled).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arenas = require("./Arenas")
local Clock = require("./Clock")
local Controls = require("./Controls")
local Fx = require("./Fx")
local Hud = require("./Hud")
local Player = require("./Player")
local Sfx = require("./Sfx")
local Stage = require("./Stage")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Stages = require(ReplicatedStorage.Shared.Data.Stages)

local Demo = {}

-- The player's team until there is a team screen. Slot order matters a lot: Tidebreaker comes
-- before the other High Float chasers because he keeps the target up for them, and his
-- Knockback starts Jade Empress's chase.
local TEAM = { "tidebreaker", "orange_fox_ninja", "yellow_flash", "jade_empress" }

-- Every story stage, then an even fight against the other four finished units.
type Fight = { id: string, stageId: string, name: string, enemies: any, even: boolean? }
local FIGHTS: { Fight } = {}
for _, chapter in Stages.chapters do
	for i, stageId in chapter.stages do
		local stage = Stages.get(stageId) :: any
		table.insert(FIGHTS, {
			id = `{chapter.id}-{i}`,
			stageId = stageId,
			name = stage.name,
			enemies = Snapshot.enemies(stage),
		})
	end
end
table.insert(FIGHTS, {
	id = "VS",
	stageId = "arena-vs",
	name = "Rival Team",
	enemies = Snapshot.team({ "lightning_avenger", "crimson_crow", "shrine_tyrant", "limitless_frost" }),
	even = true,
})

function Demo.start()
	local clock = Clock.new()
	local stage = Stage.new(clock)
	local hud = Hud.new(clock, stage)
	local fx = Fx.new(clock, stage.fx, stage.hud, function()
		return stage.full.Width
	end)
	local sfx = Sfx.new()
	local player = Player.new(clock, stage, hud, fx, sfx)
	local controls = Controls.new(clock, stage, sfx)

	player.onPassive = function(unitId)
		controls:pulsePassive(unitId)
	end

	local seed = 1
	local generation = 0
	local current = 1 -- in FIGHTS
	local won = false

	local function battle()
		generation += 1
		local mine = generation
		clock:reset() -- abandons any battle still playing
		controls:cancel()
		hud:reset()

		won = false
		local fight = FIGHTS[current]
		stage:setArena(Arenas.pick(fight.stageId), Arenas.color(fight.stageId))
		hud.stageLabel.Text = fight.id
		hud:setBanner(`{fight.id}  {string.upper(fight.name)}`)

		local state = BattleSim.new(Snapshot.team(TEAM), fight.enemies, seed, {
			manual = { A = true },
			secondSideShield = if fight.even then BattleSim.Config.SECOND_SIDE_SHIELD else nil,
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
		if generation == mine then
			won = state.winner == "A"
			hud.againButton.label.Text = if not won
				then "TRY AGAIN"
				elseif current < #FIGHTS then "NEXT STAGE"
				else "PLAY AGAIN"
		end
	end

	local function start(index: number)
		current = math.clamp(index, 1, #FIGHTS)
		seed += 1
		task.spawn(battle)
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
	hud.replayButton.hit.Activated:Connect(function()
		start(current)
	end)
	hud.againButton.hit.Activated:Connect(function()
		start(if won then current + 1 else current)
	end)
	hud.backButton.hit.Activated:Connect(function()
		start(current - 1)
	end)
	hud.nextButton.hit.Activated:Connect(function()
		start(current + 1)
	end)
	hud:light(hud.soundButton, true)
	hud.soundButton.hit.Activated:Connect(function()
		sfx.muted = not sfx.muted
		hud:light(hud.soundButton, not sfx.muted)
		hud.soundButton.label.Text = if sfx.muted then "MUTED" else "SOUND"
	end)
	-- After the handlers above, so unmuting is heard.
	local buttons = { hud.autoButton, hud.speedButton, hud.skipButton, hud.replayButton, hud.againButton }
	for _, b in { hud.soundButton, hud.backButton, hud.nextButton, table.unpack(buttons) } do
		b.hit.Activated:Connect(function()
			sfx:play("tap")
		end)
	end

	task.spawn(battle)
end

return Demo
