--!strict
-- Small pictures to send to the party, and the bubble they show up in.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Emotes = require("../Home/Emotes")
local Kit = require("../../UI")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)

local Cheers = {}

local SIDE, GAP = 46, 6
local SHOWN = 2.2 -- seconds

Cheers.WIDTH = #PlazaData.EMOTES * (SIDE + GAP) - GAP

-- A row of buttons, 46 high.
function Cheers.row(parent: Frame, props: { [string]: any })
	local root = Kit.group(parent, { Name = "Cheers", Size = UDim2.fromOffset(Cheers.WIDTH, SIDE) })
	for key, value in props do
		(root :: any)[key] = value
	end
	for i, id in PlazaData.EMOTES do
		local button = Kit.button(root, {
			Name = "Cheer" .. id,
			Position = UDim2.fromOffset((i - 1) * (SIDE + GAP), 0),
			Size = UDim2.fromOffset(SIDE, SIDE),
			text = "",
			kind = "quiet",
			onPress = function()
				task.spawn(function()
					Act.run(nil, "Raid.cheer", { emote = id }, { quiet = true })
				end)
			end,
		})
		Emotes.show(button.root, id, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			ZIndex = 5,
		})
	end
end

-- Pops up at `position` in `parent` for a moment.
function Cheers.bubble(parent: Instance, id: string, position: UDim2)
	if not table.find(PlazaData.EMOTES, id) then
		return
	end
	local old = parent:FindFirstChild("Bubble")
	if old then
		old:Destroy()
	end
	local box = Kit.panel(parent, {
		Name = "Bubble",
		tone = "raised",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(48, 48),
		ZIndex = 12,
	})
	Emotes.show(box, id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 2 })
	Kit.Motion.pop(box, 0.2, 0.25)
	task.delay(SHOWN, function()
		box:Destroy()
	end)
end

return Cheers
