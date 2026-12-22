--!strict
-- The battle's own buttons, top right: Auto, speed, skip and pause, and the
-- marker that a repeat run is on.

local Kit = require("../../UI")
local Net = require("../../App/Net")
local Rig = require("./Rig")
local Screen = require("../../App/Screen")
local Store = require("../../App/Store")

local Bar = {}

export type Bar = {
	root: Frame,
	setAuto: (on: boolean) -> (),
	setRepeat: (wins: number?) -> (), -- nil: not repeating
}

local HEIGHT = 44
local AUTO_SAVE_AFTER = 1.5 -- seconds without another tap

-- `onPause` and `onStop` (end the repeat run) are button presses.
function Bar.new(parent: Frame, rig: Rig.Rig, scope: Kit.Scope, onPause: () -> (), onStop: () -> ()): Bar
	local root = Kit.group(parent, { Name = "Bar", Size = UDim2.new(1, 0, 0, 60), ZIndex = 5 })
	local x = 950
	local function add(name: string, text: string, width: number, onPress: (any) -> ()): any
		x -= width
		local button = Kit.button(root, {
			Name = name,
			Position = UDim2.fromOffset(x, 6),
			Size = UDim2.fromOffset(width, HEIGHT),
			kind = "quiet",
			text = text,
			textSize = Kit.Theme.SMALL,
			onPress = onPress,
		})
		x -= 6
		return button
	end
	local function light(button: any, on: boolean)
		button:setTone(if on then "gold" else "quiet")
	end

	local pause = add("Pause", "", 48, onPause)
	-- Two bars: the pause sign.
	for i = 0, 1 do
		local mark = Instance.new("Frame")
		mark.BackgroundColor3 = Kit.Theme.TEXT
		mark.BorderSizePixel = 0
		mark.Position = UDim2.fromOffset(15 + i * 12, 8)
		mark.Size = UDim2.fromOffset(6, 20)
		mark.Parent = pause.face
	end
	local skip = add("Skip", "SKIP", 66, function(button)
		Rig.skip = not Rig.skip
		rig.player.skip = Rig.skip
		light(button, Rig.skip)
	end)
	local speed = add("Speed", `{Rig.speed}X`, 54, function(button)
		Rig.speed = if Rig.speed == 1 then 2 else 1
		rig.clock.timeScale = Rig.speed
		button:setText(`{Rig.speed}X`)
		light(button, Rig.speed > 1)
	end)
	local taps = 0
	local bar: Bar
	local auto = add("Auto", "AUTO", 76, function()
		bar.setAuto(not rig.controls.auto)
		-- Kept for the next battle. Not for every tap, and never in the way.
		taps += 1
		local mine = taps
		task.delay(AUTO_SAVE_AFTER, function()
			local on = rig.controls.auto
			if mine == taps and root.Parent and Store.profile.settings.autoBattle ~= on then
				Net.request("Loadout.setSetting", { key = "autoBattle", on = on })
			end
		end)
	end)
	light(skip, Rig.skip)
	light(speed, Rig.speed > 1)

	local repeating = Kit.button(root, {
		Name = "Stop",
		Position = UDim2.fromOffset(x - 118, 6),
		Size = UDim2.fromOffset(118, HEIGHT),
		kind = "good",
		text = "STOP",
		textSize = Kit.Theme.SMALL,
		note = "Repeat",
		Visible = false,
		onPress = onStop,
	})
	-- Clear of Roblox's own menu button.
	scope:add(Screen.watchCorner(function(corner)
		(rig.hud.roundLabel.Parent :: Frame).Position = UDim2.fromOffset(12 + corner, 10)
		rig.hud.strip.Position = UDim2.fromOffset(142 + corner, 6)
	end))

	bar = {
		root = root,
		setAuto = function(on)
			rig.controls:setAuto(on)
			light(auto, on)
		end,
		setRepeat = function(wins: number?)
			repeating.root.Visible = wins ~= nil
			if wins then
				repeating:setNote(if wins == 0 then "Repeat on" else `{wins} won`)
			end
		end,
	}
	return bar
end

return Bar
