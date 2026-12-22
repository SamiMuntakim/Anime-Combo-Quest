--!strict
-- Infinite Waves: the best wave so far, where to start from, and the next
-- waves worth reaching.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Info = require("./Info")
local Kit = require("../../UI")
local Map = require("./Map")
local Store = require("../../App/Store")

local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Theme = Kit.Theme

local Waves = {}

local GOALS = 2

local function goal(parent: Frame, wave: number, y: number)
	local stage = StageData.wave(wave)
	local row = Kit.panel(parent, {
		Name = "Goal" .. wave,
		tone = "raised",
		Position = UDim2.fromOffset(12, y),
		Size = UDim2.new(1, -24, 0, 50),
	})
	Kit.icon(row, if stage.boss then "CROWN" else "WAVES", { Position = UDim2.fromOffset(12, 9) })
	Kit.heading(row, `WAVE {wave}`, {
		Position = UDim2.fromOffset(54, 0),
		Size = UDim2.new(0, 150, 1, 0),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local x = 210
	for _, entry in Kit.rewardEntries(stage.firstClear) do
		Kit.icon(row, if entry.kind == "resource" then entry.id else "WEAPON", {
			Position = UDim2.fromOffset(x, 9),
		})
		Kit.heading(row, tostring(entry.amount), {
			Position = UDim2.fromOffset(x + 36, 0),
			Size = UDim2.new(0, 44, 1, 0),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		x += 88
	end
end

-- Draws into `parent`, Map.SIZE big. `chosen` is a wave's stage id.
function Waves.draw(parent: Frame, chosen: string, onChoose: (stageId: string) -> ())
	parent:ClearAllChildren()
	local p = Store.profile
	if not Stages.wavesOpen(p) then
		local story = StageData.chapters[1].stages
		local card = Kit.panel(parent, {
			Name = "Closed",
			Position = UDim2.fromOffset(20, 90),
			Size = UDim2.fromOffset(Map.SIZE.X - 60, 280),
		})
		Kit.empty(card, {
			icon = "LOCK",
			title = "INFINITE WAVES",
			text = `Beat {Info.title(StageData.get(story[#story]) :: any)} to open them.`,
		})
		return
	end

	local top = Kit.slant(parent, {
		tone = "teal",
		width = Map.SIZE.X - 20,
		height = 104,
		halftone = true,
		lip = 2,
	}, { Name = "Best", Position = UDim2.fromOffset(4, 58), ZIndex = 0 })
	Kit.icon(top, "WAVES", { Position = UDim2.fromOffset(70, 26), Size = UDim2.fromOffset(48, 48) })
	Kit.heading(top, "BEST WAVE", {
		Position = UDim2.fromOffset(136, 0),
		Size = UDim2.new(0, 190, 1, -4),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.Motion.pop(
		Kit.heading(top, tostring(p.waves.best), {
			Name = "BestWave",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(420, 50),
			Size = UDim2.fromOffset(180, 80),
			TextSize = Theme.HUGE,
			TextColor3 = Theme.GOLD,
			outline = 4,
		}),
		1.4,
		0.25
	)

	local starts = Stages.waveStarts(p)
	local items = {}
	for i = #starts, 1, -1 do -- the furthest first
		table.insert(items, starts[i])
	end
	local pick = Kit.panel(parent, {
		Name = "Starts",
		title = "START FROM",
		Position = UDim2.fromOffset(0, 172),
		Size = UDim2.fromOffset(Map.SIZE.X - 8, 106),
	})
	-- One line that slides sideways: there is one more start every ten waves.
	local line = Instance.new("ScrollingFrame")
	line.Name = "Line"
	line.BackgroundTransparency = 1
	line.BorderSizePixel = 0
	line.Position = UDim2.fromOffset(12, 40)
	line.ScrollBarImageColor3 = Theme.tone("quiet").shine
	line.ScrollBarThickness = 6
	line.ScrollingDirection = Enum.ScrollingDirection.X
	line.Selectable = false
	line.Size = UDim2.new(1, -24, 0, 60)
	line.CanvasSize = UDim2.fromOffset(#items * 94, 0)
	line.Parent = pick
	for i, wave in items do
		local id = `wave-{wave}`
		Kit.button(line, {
			Name = "From" .. wave,
			Position = UDim2.fromOffset((i - 1) * 94, 0),
			Size = UDim2.fromOffset(88, 50),
			text = tostring(wave),
			kind = if id == chosen then "primary" else "quiet",
			onPress = function()
				onChoose(id)
			end,
		})
	end

	local goals = Kit.panel(parent, {
		Name = "Goals",
		title = "FIRST TIME PRIZES",
		Position = UDim2.fromOffset(0, 286),
		Size = UDim2.fromOffset(Map.SIZE.X - 8, 178),
	})
	local wave, shown = p.waves.best, 0
	while shown < GOALS do
		wave += 1
		if StageData.wave(wave).firstClear then
			goal(goals, wave, 42 + shown * 56)
			shown += 1
		end
	end
end

return Waves
