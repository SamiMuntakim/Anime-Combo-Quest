--!strict
-- The boss as the menus show it: big, on a slanted light, with something to say, its
-- name, what it does and what beats it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Scenes = require("../../UI/Scenes")

local Raids = require(ReplicatedStorage.Shared.Data.Raids)

local Theme = Kit.Theme

local Boss = {}

Boss.WIDTH = 348

function Boss.tone(boss: Raids.BossDef): string
	return Scenes.tone(boss.tint)
end

local function figure(parent: Frame, boss: Raids.BossDef, x: number, feet: number): Kit.Figure
	return Kit.figure(parent, {
		unitId = boss.id,
		scale = 4 / 3, -- one art pixel is two canvas pixels then
		look = 1,
		shadow = false,
		Position = UDim2.fromOffset(x, feet),
		ZIndex = 2,
	})
end

local function ground(parent: Frame, x: number, y: number)
	for i, part in { { 200, 8 }, { 164, 16 }, { 108, 24 } } do
		local bar = Instance.new("Frame")
		bar.Name = "Ground" .. i
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.BackgroundColor3 = Theme.INK
		bar.BackgroundTransparency = 0.55
		bar.BorderSizePixel = 0
		bar.Position = UDim2.fromOffset(x, y)
		bar.Size = UDim2.fromOffset(part[1], part[2])
		bar.Parent = parent
	end
end

-- A figure with its light and shadow.
function Boss.stand(parent: Frame, boss: Raids.BossDef, x: number, feet: number): Kit.Figure
	local light = Kit.slant(parent, {
		tone = Boss.tone(boss),
		width = 330,
		height = 190,
		lip = 0,
		halftone = true,
	}, { Name = "Light", Position = UDim2.fromOffset(x - 165, feet - 214), ZIndex = 1 })
	light.ImageTransparency = 0.15
	Kit.Motion.slide(light, -200, 0, 0.3)
	ground(parent, x, feet)
	return figure(parent, boss, x, feet)
end

-- The left column of the hall and the lobby, 456 high.
function Boss.column(parent: Frame, boss: Raids.BossDef)
	Boss.stand(parent, boss, Boss.WIDTH / 2, 320)
	local bubble = Kit.panel(parent, {
		Name = "Says",
		tone = "raised",
		Position = UDim2.fromOffset(4, 0),
		Size = UDim2.fromOffset(Boss.WIDTH - 8, 36),
		ZIndex = 5,
	})
	Kit.body(bubble, `"{boss.quote}"`, {
		Name = "Quote",
		Position = UDim2.fromOffset(12, 2),
		Size = UDim2.new(1, -24, 1, -4),
		TextSize = Theme.NOTE,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.heading(parent, string.upper(boss.name), {
		Name = "BossName",
		Position = UDim2.fromOffset(0, 324),
		Size = UDim2.fromOffset(Boss.WIDTH, 32),
		TextSize = Theme.HEADING,
		outline = 3,
		ZIndex = 4,
		fit = true,
	})
	local panel = Kit.panel(parent, {
		Name = "About",
		Position = UDim2.fromOffset(0, 360),
		Size = UDim2.fromOffset(Boss.WIDTH, 96),
		ZIndex = 3,
	})
	for i, text in { boss.text, boss.tip } do
		local y = 4 + (i - 1) * 44
		Kit.icon(panel, if i == 1 then boss.element else "STAR", {
			Name = "Mark" .. i,
			Position = UDim2.fromOffset(10, y + 6),
			Size = UDim2.fromOffset(32, 32),
		})
		Kit.body(panel, text, {
			Name = "Line" .. i,
			Position = UDim2.fromOffset(50, y),
			Size = UDim2.new(1, -62, 0, 44),
			TextSize = Theme.NOTE,
			TextColor3 = if i == 2 then Theme.GOLD else Theme.TEXT,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
end

return Boss
