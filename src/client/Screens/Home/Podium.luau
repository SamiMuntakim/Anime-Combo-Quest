--!strict
-- The best three players in this server on their steps, by one board of
-- Data/Plaza. Drawn again only when the order or someone's look changes.

local Kit = require("../../UI")
local Landmarks = require("../../UI/Scenes/Plaza/Landmarks")
local Ranks = require("../../App/Ranks")
local Text = require("../../App/Text")

local Theme = Kit.Theme

-- Gold in the middle, silver on the left, bronze on the right.
local STEPS = {
	{ x = 0, up = 76 },
	{ x = -74, up = 44 },
	{ x = 76, up = 32 },
}

local Podium = {}

function Podium.new(world: Frame, board: string, x: number, base: number, onTap: () -> ()): () -> ()
	local art = Landmarks.list.podium
	local root = Kit.group(world, {
		Name = "Podium_" .. board,
		Position = UDim2.fromOffset(x, base),
		Size = UDim2.fromOffset(2, 2),
		ZIndex = 4,
	})
	local image = Instance.new("ImageLabel")
	image.Name = "Steps"
	image.AnchorPoint = Vector2.new(0.5, 1)
	image.BackgroundTransparency = 1
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Size = UDim2.fromOffset(art.width * 2, art.height * 2)
	local picture = Landmarks.picture("podium")
	if picture.content then
		image.ImageContent = picture.content
	end
	image.Parent = root
	local tap = Instance.new("TextButton")
	tap.Name = "TapPodium"
	tap.AnchorPoint = Vector2.new(0.5, 1)
	tap.BackgroundTransparency = 1
	tap.Selectable = false
	tap.Size = UDim2.fromOffset(236, 230)
	tap.Text = ""
	tap.ZIndex = 5
	tap.Parent = root
	tap.Activated:Connect(function()
		onTap()
	end)
	Kit.plate(root, {
		Name = "Sign",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(0, -238),
		text = Ranks.BOARDS[board].title,
		icon = Ranks.BOARDS[board].icon,
		tone = "gold",
		width = 200, -- clear of the sign between the two podiums
		height = 36,
		textSize = Theme.SMALL,
		ZIndex = 3,
	})

	local people = Kit.group(root, { Name = "People", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	local shown = ""
	return function()
		local best = Ranks.here(board)
		local key = ""
		for place = 1, math.min(3, #best) do
			local row = best[place]
			key ..= `{row.look.userId}:{row.look.unit}:{row.look.skin}:{row.score}|`
		end
		if key == shown then
			return
		end
		shown = key
		people:ClearAllChildren()
		for place = 1, math.min(3, #best) do
			local row, step = best[place], STEPS[place]
			Kit.figure(people, {
				unitId = row.look.unit,
				skin = row.look.skin,
				look = if step.x > 0 then -1 else 1,
				glow = false,
				Position = UDim2.fromOffset(step.x, -step.up),
				ZIndex = 5 - place,
			})
			Kit.heading(people, Text.short(row.score), {
				Name = "Score" .. place,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromOffset(step.x, -step.up - 128),
				Size = UDim2.fromOffset(80, 20),
				TextSize = Theme.SMALL,
				TextColor3 = if place == 1 then Theme.GOLD else Theme.TEXT,
				ZIndex = 6,
			})
		end
	end
end

return Podium
