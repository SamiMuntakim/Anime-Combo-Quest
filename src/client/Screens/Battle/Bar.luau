--!strict
-- Wires up the battle HUD's own buttons (Battle/Hud): Auto and speed under
-- the turn order, pause in the corner, and beside it the marker that a repeat run is on.
-- Settings are in the pause menu.

local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local Net = require("../../App/Net")
local Rig = require("./Rig")
local Store = require("../../App/Store")
local Theme = require("../../Battle/Theme")

local Bar = {}

export type Bar = {
	root: Frame,
	setAuto: (on: boolean) -> (),
	setRepeat: (wins: number?) -> (), -- nil: not repeating
}

local AUTO_SAVE_AFTER = 1.5 -- seconds without another tap

local function setGlyph(button: Theme.Button, name: string)
	Icons.setGlyph(button.plaque.root:FindFirstChildWhichIsA("ImageLabel") :: ImageLabel, name)
end

-- `onPause` and `onStop` (end the repeat run) are button presses.
function Bar.new(rig: Rig.Rig, scope: Kit.Scope, onPause: () -> (), onStop: () -> ()): Bar
	local hud = rig.hud
	local auto, speed, pause, stop = hud.autoButton, hud.speedButton, hud.replayButton, hud.soundButton

	local function press(button: Theme.Button, fn: () -> ())
		scope:add(button.hit.Activated:Connect(function()
			Kit.Sound.tap()
			fn()
		end))
	end
	local function drawSpeed()
		speed.label.Text = `{Rig.speed}X`
		hud:light(speed, Rig.speed > 1)
	end

	auto.hit.Name, speed.hit.Name, pause.hit.Name, stop.hit.Name = "Auto", "Speed", "Pause", "Stop"
	setGlyph(pause, "PAUSE")
	pause.label.Text = "PAUSE"
	setGlyph(stop, "REPLAY")
	stop.hit.Visible = false
	drawSpeed()
	local turns = 0 -- taps on the speed button

	press(pause, onPause)
	press(stop, onStop)
	press(speed, function()
		Rig.speed = if Rig.speed >= Rig.topSpeed() then 1 else Rig.speed + 1
		rig.clock.timeScale = Rig.speed
		drawSpeed()
		-- Kept for the next visit, once the player has settled on one.
		turns += 1
		local mine = turns
		task.delay(AUTO_SAVE_AFTER, function()
			local choice = tostring(Rig.speed)
			if mine == turns and Store.profile.settings.battleSpeed ~= choice then
				Net.request("Loadout.setSetting", { key = "battleSpeed", choice = choice })
			end
		end)
	end)

	local open = true
	scope:add(function()
		open = false
	end)
	local taps = 0
	local bar: Bar = {
		root = hud.root,
		setAuto = function(on)
			drawSpeed() -- the saved one is known by now
			rig.controls:setAuto(on)
			auto.label.Text = if on then "AUTO ON" else "AUTO"
			hud:light(auto, on)
		end,
		setRepeat = function(wins: number?)
			stop.hit.Visible = wins ~= nil
			Theme.paint(stop.plaque, Theme.SKIN.GREEN)
			stop.label.Text = if not wins then "" elseif wins == 0 then "STOP" else `{wins} WON`
		end,
	}
	press(auto, function()
		bar.setAuto(not rig.controls.auto)
		-- Kept for the next battle. Not for every tap, and never in the way.
		taps += 1
		local mine = taps
		task.delay(AUTO_SAVE_AFTER, function()
			local on = rig.controls.auto
			if mine == taps and open and Store.profile.settings.autoBattle ~= on then
				Net.request("Loadout.setSetting", { key = "autoBattle", on = on })
			end
		end)
	end)
	return bar
end

return Bar
