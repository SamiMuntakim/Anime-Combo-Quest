--!strict
-- How far a trial is, in words: read from the judge that also decides
-- (Content/TrialFight). Drawn in the corner of the battle and on its result.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTheme = require("../../Battle/Theme")
local Kit = require("../../UI")

local TrialFight = require(ReplicatedStorage.Shared.Content.TrialFight)

type Judge = TrialFight.Judge

local Theme = Kit.Theme

local Goal = {}

-- The part of the goal that can be counted: how much of how much, and what.
function Goal.read(judge: Judge): (number, number, string)
	local trial = judge.trial
	local goal = trial.goal
	local best, wanted = TrialFight.reach(goal, judge.best)
	if best then
		local word = if goal.combo
			then "HITS"
			elseif goal.links then "CHASES"
			elseif goal.members then "UNITS IN ONE CHAIN"
			elseif goal.states then "COMBO STATES"
			elseif goal.defeats then "BEATEN BY ONE MOVE"
			else "BROKEN AND BEATEN"
		return best, wanted, `{math.min(best, 99)} / {wanted} {word}`
	elseif goal.mark then
		local status = BattleTheme.STATUS[goal.mark.status]
		return judge.marked, goal.mark.enemies, `{judge.marked} / {goal.mark.enemies} {string.upper(status.label)}`
	elseif goal.hold then
		local done = if judge.status == "MET" then trial.rounds else judge.round - 1
		return done, trial.rounds, `{done} / {trial.rounds} ROUNDS`
	end
	return #judge.defeated, #trial.enemies, `{#judge.defeated} / {#trial.enemies} BEATEN`
end

export type Panel = { update: (judge: Judge) -> () }

-- The corner of the battle, where story stages show their tip.
function Goal.panel(parent: Frame, judge: Judge): Panel
	local panel = Kit.panel(parent, {
		Name = "TrialGoal",
		tone = "raised",
		edge = Theme.GOLD,
		-- Left of the turn order, under Roblox's own buttons and over the HP bars.
		Position = UDim2.fromOffset(12, 58),
		Size = UDim2.fromOffset(300, 62),
		ZIndex = 4,
	})
	local icon = Kit.icon(panel, "TRIALS", { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(32, 32) })
	Kit.body(panel, judge.trial.goal.text, {
		Name = "Text",
		Position = UDim2.fromOffset(44, 2),
		Size = UDim2.new(1, -52, 0, 36),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local value, most, text = Goal.read(judge)
	local bar = Kit.bar(panel, {
		Name = "Progress",
		Position = UDim2.fromOffset(8, 38),
		Size = UDim2.new(1, -16, 0, 18),
		value = value,
		max = most,
		tone = "gold",
		text = text,
	})
	Kit.Motion.slide(panel, 0, -30, 0.25)
	local shown = value
	return {
		update = function(now)
			local nowValue, nowMost, nowText = Goal.read(now)
			bar.set(nowValue, nowMost, nowText)
			if now.status ~= "OPEN" then
				Kit.setIcon(icon, if now.status == "MET" then "CHECK" else "CROSS")
				Kit.Motion.pop(icon, 2, 0.35)
			elseif nowValue > shown then
				Kit.Motion.pop(panel, 1.06, 0.2)
			end
			shown = nowValue
		end,
	}
end

return Goal
