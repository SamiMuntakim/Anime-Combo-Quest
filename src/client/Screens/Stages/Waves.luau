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

local GOALS = 3
local ICONS: { [string]: string } = { gear = "WEAPON", pet = "PETS", cosmetic = "CROWN", unit = "TEAM" }

local function goal(parent: Frame, wave: number, y: number)
	local stage = StageData.wave(wave)
	local row = Kit.group(parent, {
		Name = "Goal" .. wave,
		Position = UDim2.fromOffset(12, y),
		Size = UDim2.new(1, -24, 0, 50),
	})
	Kit.icon(row, if stage.boss then "CROWN" else "WAVES", { Position = UDim2.fromOffset(12, 9) })
	-- A deep wave is somewhere: its world is named under it.
	local place = if stage.world then StageData.chapters[stage.world].name else nil
	Kit.heading(row, `WAVE {wave}`, {
		Position = UDim2.fromOffset(54, if place then 5 else 0),
		Size = if place then UDim2.fromOffset(150, 22) else UDim2.new(0, 150, 1, 0),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	if place then
		Kit.body(row, place, {
			Name = "Place",
			Position = UDim2.fromOffset(54, 26),
			Size = UDim2.fromOffset(150, 18),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			fit = true,
		})
	end
	-- Things there is one of have no number, so more of them fit.
	local x = 212
	for _, entry in Kit.rewardEntries(stage.firstClear) do
		Kit.icon(row, if entry.kind == "resource" then entry.id else ICONS[entry.kind], {
			Name = "Prize_" .. entry.id,
			Position = UDim2.fromOffset(x, 9),
		})
		if entry.amount == 1 then
			x += 40
			continue
		end
		Kit.heading(row, tostring(entry.amount), {
			Position = UDim2.fromOffset(x + 36, 0),
			Size = UDim2.new(0, 36, 1, 0),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		x += 76
	end
end

-- Draws into `parent`, Map.SIZE big. `chosen` is a wave's stage id.
function Waves.draw(parent: Frame, chosen: string, onChoose: (stageId: string) -> ())
	parent:ClearAllChildren()
	local p = Store.profile
	if not Stages.wavesOpen(p) then
		local card = Kit.panel(parent, {
			Name = "Closed",
			Position = UDim2.fromOffset(20, 90),
			Size = UDim2.fromOffset(Map.SIZE.X - 60, 280),
		})
		Kit.empty(card, {
			icon = "LOCK",
			title = "INFINITE WAVES",
			text = `Beat {Info.title(StageData.get(StageData.WAVES_AFTER) :: any)} to open them.`,
		})
		return
	end

	local top = Kit.slant(parent, {
		tone = "teal",
		width = Map.SIZE.X - 20,
		height = 104,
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
	local options = {}
	for i = #starts, 1, -1 do -- the furthest first
		local wave = starts[i]
		-- Deep waves travel through the worlds, ten waves each.
		local stage = StageData.get(`wave-{wave}`)
		table.insert(options, {
			id = `wave-{wave}`,
			name = "From" .. wave,
			text = `WAVE {wave}`,
			note = if stage and stage.world then StageData.chapters[stage.world].name else nil,
		})
	end
	Kit.heading(parent, "START FROM", {
		Name = "StartFrom",
		Position = UDim2.fromOffset(12, 174),
		Size = UDim2.fromOffset(150, 56),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.picker(parent, {
		Name = "Start",
		Position = UDim2.fromOffset(168, 174),
		Size = UDim2.fromOffset(Map.SIZE.X - 176, 56),
		title = "START FROM",
		textSize = Theme.LABEL,
		options = options,
		selected = chosen,
		onPick = onChoose,
	})

	local goals = Kit.panel(parent, {
		Name = "Goals",
		title = "FIRST TIME PRIZES",
		Position = UDim2.fromOffset(0, 242),
		Size = UDim2.fromOffset(Map.SIZE.X - 8, 222),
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
