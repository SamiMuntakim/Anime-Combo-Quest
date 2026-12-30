--!strict
-- The popup that shows what a player just got.

local Button = require("./Button")
local Label = require("./Label")
local Motion = require("./Motion")
local Overlay = require("./Overlay")
local Press = require("./Press")
local Shapes = require("./Shapes")
local Sound = require("./Sound")
local Theme = require("./Theme")
local Tiles = require("./Tiles")

local Rewards = {}

export type Options = {
	title: string?, -- default "YOU GOT"
	note: string?, -- one line under the tiles
	button: string?, -- default "NICE!"
	onClose: (() -> ())?,
}

local PER_ROW = 6

-- `entries` come from Tiles.grantedEntries (or rewardEntries). Doesn't yield.
function Rewards.show(entries: { Tiles.RewardEntry }, options: Options?)
	local opts: Options = options or {}
	if #entries == 0 then
		if opts.onClose then
			opts.onClose()
		end
		return
	end
	local rows = math.ceil(math.min(#entries, PER_ROW * 2) / PER_ROW)
	local columns = math.min(#entries, PER_ROW)
	local pitchX, pitchY = 108, 122
	local width = math.max(columns * pitchX + 60, 420)
	local window = Overlay.window({
		size = Vector2.new(width, 176 + rows * pitchY + (if opts.note then 28 else 0)),
		onClose = opts.onClose,
	})
	local box = window.body.Parent :: Frame

	-- Light bars turn slowly behind the window.
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.BackgroundTransparency = 1
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromOffset(4, 4)
	rays.ZIndex = 1
	rays.Parent = window.root
	for i = 0, 5 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.BackgroundColor3 = Theme.tone("gold").light
		ray.BackgroundTransparency = 0.82
		ray.BorderSizePixel = 0
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Rotation = i * 30
		ray.Size = UDim2.fromOffset(1500, 46)
		ray.Parent = rays
	end
	Motion.loop(rays, function(t)
		rays.Rotation = t * 8 % 360
	end)

	local title = opts.title or "YOU GOT"
	local plate = Shapes.slant(
		box,
		{ tone = "gold", width = math.max(#title * 20 + 90, 260), height = 52, lip = 2 },
		{ Name = "TitlePlate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0) }
	)
	Label.heading(plate, title, {
		Size = UDim2.new(1, 0, 1, -4),
		TextSize = Theme.HEADING,
		TextColor3 = Theme.INK,
	})

	for i, entry in entries do
		if i > PER_ROW * 2 then
			break
		end
		local row, column = (i - 1) // PER_ROW, (i - 1) % PER_ROW
		local inRow = math.min(#entries - row * PER_ROW, PER_ROW)
		local x = window.size.X / 2 + (column - (inRow - 1) / 2) * pitchX
		local spot = Instance.new("Frame")
		spot.Name = "Entry" .. i
		spot.AnchorPoint = Vector2.new(0.5, 0)
		spot.BackgroundTransparency = 1
		spot.Position = UDim2.fromOffset(x, 26 + row * pitchY)
		spot.Size = UDim2.fromOffset(pitchX, 118)
		spot.Parent = window.body
		Tiles.reward(spot, {
			entry = entry,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
		})
		Label.body(spot, if entry.new then `New! {entry.name}` else entry.name, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 94),
			Size = UDim2.fromOffset(pitchX - 4, 24),
			TextSize = Theme.NOTE,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = if entry.new then Theme.GOLD else Theme.TEXT,
			fit = true,
		})
		if not Motion.reduced then
			spot.Visible = false
			task.delay(0.12 + i * 0.07, function()
				if not window.closed then
					spot.Visible = true
					Motion.pop(spot, 0.4)
					Sound.play(if entry.kind == "resource" then "coins" else "tap", 1 + i * 0.05)
				end
			end)
		end
	end
	if opts.note then
		Label.body(window.body, opts.note, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -62),
			Size = UDim2.new(1, 0, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = Theme.MUTED,
			fit = true,
		})
	end
	local ok = Button.new(window.body, {
		Name = "Ok",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(220, 54),
		text = opts.button or "NICE!",
		kind = "primary",
		onPress = window.close,
	})
	Press.focus(ok.root)
	Sound.reward()
end

return Rewards
