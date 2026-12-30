--!strict
-- The three star goals of a story stage while it is fought: a small chip at the top left
-- with how the two harder ones stand, and all of them in words in the pause menu. Counts
-- the same things as the server's replay (Meta/Replay).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTheme = require("../../Battle/Theme")
local Kit = require("../../UI")
local PixelText = require("../../Battle/PixelText")
local Rig = require("./Rig")

local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Theme = Kit.Theme

local Goals = {}
Goals.__index = Goals

local HEIGHT, STAR = 32, 20
local UNDER = 72 -- as far down as the battlefield's chip on the right

export type Goals = typeof(setmetatable(
	{} :: {
		rig: Rig.Rig,
		goal: StageData.StarGoal,
		combo: number,
		chases: number,
		round: number,
		lost: number,
		shown: boolean,
		chip: BattleTheme.Button,
	},
	Goals
))

type Line = { text: string, short: string, met: boolean }

function Goals.new(rig: Rig.Rig, goal: StageData.StarGoal, onTap: () -> ()): Goals
	local chip = BattleTheme.button(rig.hud.root, "", {
		Name = "Goals",
		Size = UDim2.fromOffset(100, HEIGHT),
		Visible = false,
	}, BattleTheme.panelSkin(BattleTheme.GOLD), 8)
	chip.hit.Activated:Connect(function()
		Kit.Sound.tap()
		onTap()
	end)
	return setmetatable({
		rig = rig,
		goal = goal,
		combo = 0,
		chases = 0,
		round = 1,
		lost = 0,
		shown = false,
		chip = chip,
	}, Goals)
end

-- The two goals besides winning, as they stand now.
function Goals.lines(self: Goals): { Line }
	local goal = self.goal
	local have = if goal.kind == "COMBO" then self.combo elseif goal.kind == "CHASES" then self.chases else self.round
	local count = `{have}/{goal.value}`
	return {
		{
			text = "Nobody is knocked out",
			short = if self.lost > 0 then `{self.lost} KO` else "NO KO",
			met = self.lost == 0,
		},
		{
			text = `{goal.text} ({count})`,
			short = if goal.kind == "COMBO"
				then `{count} HITS`
				elseif goal.kind == "CHASES" then `{count} CHASES`
				else `ROUND {count}`,
			met = Stages.goalMet(goal, { maxCombo = self.combo, chases = self.chases, rounds = self.round }),
		},
	}
end

function Goals.draw(self: Goals)
	local chip, hud, stage = self.chip, self.rig.hud, self.rig.stage
	local face = chip.plaque.root
	for _, old in face:GetChildren() do
		if string.sub(old.Name, 1, 4) == "Goal" then
			old:Destroy()
		end
	end
	local x = 10
	for i, line in self:lines() do
		Kit.icon(face, if line.met then "STAR" else "STAR_EMPTY", {
			Name = "GoalStar" .. i,
			Position = UDim2.fromOffset(x, (HEIGHT - 2 - STAR) / 2),
			Size = UDim2.fromOffset(STAR, STAR),
		})
		local wide = PixelText.measure(line.short, 15) + 2
		BattleTheme.label(face, {
			Name = "GoalText" .. i,
			Position = UDim2.fromOffset(x + STAR + 4, 0),
			Size = UDim2.new(0, wide, 1, -2),
			Text = line.short,
			TextColor3 = if line.met then BattleTheme.TEXT else BattleTheme.GLANCE,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		x += STAR + 4 + wide + 10
	end
	local width = math.ceil(x / 2) * 2
	chip.hit.Size = UDim2.fromOffset(width, chip.hit.Size.Y.Offset)
	chip.hit.Position =
		UDim2.fromOffset(math.ceil(stage.safe.Min.X / 2) * 2 + 6, math.floor(stage.safe.Min.Y / 2) * 2 + 6 + UNDER)
	chip.hit.Visible = self.shown
	hud.aside = if self.shown then width else 0
end

function Goals.show(self: Goals)
	self.shown = true
	self:draw()
end

-- After a turn has played out. `state` is the battle's.
function Goals.count(self: Goals, events: { any }, state: any)
	for _, e in events do
		if e.type == "CHASE_TRIGGERED" and string.sub(e.chaser, 1, 1) == "A" then
			self.chases += 1
			self.combo = math.max(self.combo, e.comboCount)
		elseif e.type == "TEAM_FINISH" and string.sub(e.unit, 1, 1) == "A" then
			self.combo = math.max(self.combo, e.comboCount)
		end
	end
	self.round, self.lost = state.round, 0
	for _, id in state.sides.A do
		self.lost += if state.units[id].alive then 0 else 1
	end
	self:draw()
end

-- All three in words, for the pause menu.
function Goals.panel(self: Goals, parent: Instance, props: { [string]: any })
	props.Name = "StarGoals"
	props.title = "STAR GOALS"
	local panel = Kit.panel(parent, props)
	local all: { any } = { { text = "Win the fight", met = false } }
	for _, line in self:lines() do
		table.insert(all, line)
	end
	for i, line in all do
		local y = 48 + (i - 1) * 62
		Kit.icon(panel, if line.met then "STAR" else "STAR_EMPTY", {
			Name = "Star" .. i,
			Position = UDim2.fromOffset(14, y + 8),
			Size = UDim2.fromOffset(32, 32),
		})
		Kit.body(panel, line.text, {
			Name = "Goal" .. i,
			Position = UDim2.fromOffset(56, y),
			Size = UDim2.new(1, -68, 0, 50),
			TextColor3 = if line.met then Theme.TEXT else Theme.MUTED,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
end

function Goals.destroy(self: Goals)
	self.shown = false
	self.rig.hud.aside = 0
	self.chip.hit:Destroy()
end

return Goals
