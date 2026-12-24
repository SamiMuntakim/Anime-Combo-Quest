--!strict
-- Plays a story scene over whatever is on screen: dark bars, the speakers, and
-- a box where the words appear letter by letter. A tap finishes the line, the
-- next tap goes on. SKIP, Backspace and B on a gamepad end the scene.
-- App/Story decides which scene to play and when.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Button = require("./Button")
local Cast = require("@self/Cast")
local Icon = require("./Icon")
local Label = require("./Label")
local Motion = require("./Motion")
local Music = require("./Music")
local Overlay = require("./Overlay")
local Press = require("./Press")
local Sound = require("./Sound")
local Theme = require("./Theme")
local Widgets = require("./Widgets")

local Scenes = require(ReplicatedStorage.Shared.Data.Scenes)

local Dialogue = {}

local CANVAS = Theme.CANVAS
local TOP, BOTTOM = 60, 96 -- the dark bars
local BOX = { x = 28, y = 396, w = 904, h = 128 }
local LETTERS_PER_SECOND = 48
local BLIP_EVERY = 3 -- letters
local GRACE = 0.15 -- seconds; a tap meant to finish a line that just finished itself

local LOOK: { [string]: { size: number, color: Color3 } } = {
	SHOUT = { size = 34, color = Theme.GOLD },
	WHISPER = { size = 24, color = Theme.MUTED },
}
local PLAIN = { size = 28, color = Theme.TEXT }

-- They run on past the canvas, over the sides of a wide phone.
local function bars(root: Frame)
	for _, top in { true, false } do
		local frame = Instance.new("Frame")
		frame.Name = if top then "BarTop" else "BarBottom"
		frame.AnchorPoint = Vector2.new(0.5, if top then 1 else 0)
		frame.BackgroundColor3 = Theme.INK
		frame.BorderSizePixel = 0
		frame.Position = UDim2.new(0.5, 0, 0, if top then TOP else CANVAS.Y - BOTTOM)
		frame.Size = UDim2.new(3, 0, 0, 600)
		frame.Parent = root
		Motion.slide(frame, 0, if top then -TOP else BOTTOM, 0.2)
	end
end

-- Plays the lines and yields until they are over. True if the player saw the
-- last one, false if they skipped, or the scene was closed by something else.
function Dialogue.play(lines: Scenes.Scene, lead: Cast.Lead, music: Scenes.Music?): boolean
	local thread = coroutine.running()
	local finished = false
	-- A window, so back closes it and changing screens cleans it up.
	local window = Overlay.window({
		size = Vector2.new(100, 100),
		onClose = function()
			task.defer(thread, finished)
		end,
	})
	window.scope:add(Music.scene(music or "soft"))
	Sound.play("scene")
	local empty = window.body.Parent :: Frame
	empty.Visible = false
	local shade = window.root:FindFirstChild("Shade") :: GuiObject
	shade.BackgroundTransparency = 0.36

	local root = Widgets.group(window.root, { Name = "Scene", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	local stage = Widgets.group(root, { Name = "Cast", Size = UDim2.fromScale(1, 1), ZIndex = 1 })
	local front = Widgets.group(root, { Name = "Front", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	bars(Widgets.group(root, { Name = "Bars", Size = UDim2.fromScale(1, 1), ZIndex = 2 }))

	local box = Widgets.panel(front, {
		Name = "Words",
		Position = UDim2.fromOffset(BOX.x, BOX.y),
		Size = UDim2.fromOffset(BOX.w, BOX.h),
		edge = Theme.GOLD,
	})
	local words = Label.body(box, "", {
		Name = "Text",
		Position = UDim2.fromOffset(32, 26),
		Size = UDim2.new(1, -104, 1, -40),
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	local more = Icon.new(box, "ARROW_DOWN", {
		Name = "More",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -18),
		ImageColor3 = Theme.GOLD,
	})
	local rest = more.Position
	Motion.loop(more, function(t)
		more.Position = rest - UDim2.fromOffset(0, math.floor(t * 2.5) % 2 * 4)
	end)

	local places: { [string]: { who: string, actor: Cast.Actor } } = {}
	local plate: GuiObject? = nil
	local at = 0
	local stopTyping: (() -> ())? = nil
	local ready = 0 -- when the next tap counts

	local function finishLine()
		if stopTyping then
			stopTyping()
			stopTyping = nil
		end
		words.MaxVisibleGraphemes = -1
		more.Visible = true
	end

	local function say(line: Scenes.Line)
		local place = Cast.place(line)
		local there = places[place]
		if not there or there.who ~= line.who then
			if there then
				there.actor.root:Destroy()
			end
			local crash = line.who == "CREASE" and line.mood == "SHAKE" and next(places) == nil
			places[place] = { who = line.who, actor = Cast.enter(stage, line, lead, crash) }
		else
			there.actor.speak(line.mood)
		end
		for id, entry in places do
			entry.actor.listen(id ~= place)
		end

		local name, tone, pitch = Cast.voice(line.who, lead)
		if plate then
			plate:Destroy()
		end
		local right = Cast.side(line) == "RIGHT"
		local width = math.clamp(#name * 14 + 70, 170, 400)
		plate = Widgets.plate(front, {
			Name = "Speaker",
			Position = UDim2.fromOffset(if right then BOX.x + BOX.w - width - 16 else BOX.x + 16, BOX.y - 20),
			width = width,
			height = 40,
			tone = tone,
			text = string.upper(name),
			textSize = Theme.LABEL,
			ZIndex = 3,
		})

		local look = if line.mood then LOOK[line.mood] or PLAIN else PLAIN
		words.Text = line.text
		words.TextSize = look.size
		words.TextColor3 = look.color
		local letters = utf8.len(line.text) or #line.text
		if line.mood == "SHOUT" then
			Motion.slide(box, 0, 10, 0.12)
		end
		if Motion.reduced then
			finishLine()
			return
		end
		more.Visible = false
		words.MaxVisibleGraphemes = 0
		local shown = 0
		stopTyping = Motion.loop(words, function(t)
			local count = math.floor(t * LETTERS_PER_SECOND)
			if count >= letters then
				finishLine()
				ready = Motion.clock.real + GRACE
				return
			end
			if count // BLIP_EVERY > shown // BLIP_EVERY and line.mood ~= "WHISPER" then
				Sound.play("talk", pitch)
			end
			shown = count
			words.MaxVisibleGraphemes = count
		end)
	end

	local function go()
		if window.closed then
			return
		elseif stopTyping then
			finishLine()
			return
		elseif Motion.clock.real < ready then
			return
		end
		at += 1
		if lines[at] then
			if at > 1 then
				Sound.play("page")
			end
			say(lines[at])
			return
		end
		finished = true
		window.close()
	end

	-- One tap area over the canvas, for a gamepad to rest on, and one around it.
	-- Without the second, a tap beside the canvas would close the window.
	for i, size in { 3, 1 } do
		local tap = Press.button(if i == 1 then "Around" else "Tap")
		tap.AnchorPoint = Vector2.new(0.5, 0.5)
		tap.Position = UDim2.fromScale(0.5, 0.5)
		tap.Size = UDim2.fromScale(size, size)
		tap.Selectable = i == 2
		tap.SelectionImageObject = Widgets.group(tap, { Name = "NoFrame", Visible = false })
		tap.ZIndex = 4
		tap.Parent = root
		Press.bind(tap, { quiet = true, press = go })
		if i == 2 then
			Press.focus(tap)
		end
	end
	Button.new(root, {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(CANVAS.X - 16, 6),
		Size = UDim2.fromOffset(120, 46),
		text = "SKIP",
		textSize = Theme.SMALL,
		kind = "quiet",
		ZIndex = 5,
		quietPress = true,
		onPress = function()
			Sound.back()
			window.close()
		end,
	})
	window.scope:add(UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space then
			go()
		end
	end))

	go()
	return coroutine.yield()
end

return Dialogue
