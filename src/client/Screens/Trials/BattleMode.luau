--!strict
-- Combo Trials on the Battle screen (Battle/Modes): the goal in the corner, the
-- end as soon as it is decided, and what comes after it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Desk = require("./Desk")
local Goal = require("./Goal")
local Kit = require("../../UI")
local Order = require("./Order")
local Results = require("../Battle/Results")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Data = require(ReplicatedStorage.Shared.Data.Trials)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local TrialFight = require(ReplicatedStorage.Shared.Content.TrialFight)
local Trials = require(ReplicatedStorage.Shared.Meta.Domains.Trials)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local BattleMode = { tint = { 255, 255, 255 }, restart = true, plain = true }

local last: TrialFight.Judge? = nil -- of the battle on screen, for its result
local readHint = function() end -- draws the hint on that result again

local function trialOf(ticket: Protocol.BattleTicket): Data.Trial
	return Data.byId[ticket.mode.trial]
end

function BattleMode.title(ticket: Protocol.BattleTicket): string
	return string.upper(trialOf(ticket).name)
end

function BattleMode.note(ticket: Protocol.BattleTicket): string?
	return string.upper(trialOf(ticket).goal.text)
end

-- Trying costs nothing.
function BattleMode.leaveCost(_ticket: Protocol.BattleTicket): string?
	return nil
end

function BattleMode.headline(won: boolean): string
	return if won then "SOLVED!" else "SO CLOSE!"
end

function BattleMode.follow(over: Frame, ticket: Protocol.BattleTicket): any
	local trial = trialOf(ticket)
	local judge = TrialFight.judge(trial)
	last = judge
	local panel = Goal.panel(over, judge)
	return {
		alone = trial.pick == "ORDER",
		watch = function(events: { BattleSim.Event }, state: BattleSim.BattleState): boolean
			local status = TrialFight.watch(judge, events, state)
			panel.update(judge)
			return status ~= "OPEN"
		end,
		won = function(): boolean
			return judge.status == "MET"
		end,
		known = function(): any?
			return if judge.status == "MET" then nil else { solved = false, trial = trial.id }
		end,
	}
end

-- One of the borrowed heroes the player could still get, by playing on.
local function stranger(trial: Data.Trial): string?
	if Screens.canOpen("Summon") then
		for _, unitId in trial.team do
			if not Store.profile.roster[unitId] then
				return unitId
			end
		end
	end
	return nil
end

function BattleMode.result(
	parent: Frame,
	ticket: Protocol.BattleTicket,
	data: any,
	x: number,
	y: number,
	width: number
): number
	local trial = trialOf(ticket)
	local judge = last or TrialFight.judge(trial)
	local panel = Kit.panel(parent, {
		Name = "Goal",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, 96),
		edge = if data.solved then Theme.GOLD else nil,
	})
	local icon = Kit.icon(panel, if data.solved then "STAR" else "STAR_EMPTY", {
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.fromOffset(48, 48),
	})
	if data.solved then
		Kit.Motion.pop(icon, 1.9, 0.35)
	end
	Kit.body(panel, trial.goal.text, {
		Name = "Text",
		Position = UDim2.fromOffset(76, 8),
		Size = UDim2.new(1, -90, 0, 48),
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local value, most, text = Goal.read(judge)
	Kit.bar(panel, {
		Name = "Progress",
		Position = UDim2.fromOffset(14, 62),
		Size = UDim2.new(1, -28, 0, 24),
		value = value,
		max = most,
		tone = if data.solved then "gold" else "red",
		text = text,
	})
	local used = 96

	if not data.solved then
		local orders = trial.pick ~= "MOVES"
		local card = Kit.panel(parent, {
			Name = "TryAgain",
			Position = UDim2.fromOffset(x, y + used + 8),
			Size = UDim2.fromOffset(width, if orders then 264 else 92),
		})
		local label = Kit.body(card, "", {
			Name = "Hint",
			Position = UDim2.fromOffset(16, 6),
			Size = UDim2.new(1, -32, 0, if orders then 42 else 78),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		function readHint()
			local shown = Desk.hints(trial)
			label.Text = if shown > 0
				then trial.hints[shown]
				elseif orders then "Try another order: tap two to swap them."
				else "Stuck? Hints are free, and nobody will ever know."
			label.TextColor3 = if shown > 0 then Theme.GOLD else Theme.TEXT
		end
		readHint()
		if orders then
			-- The next try is right here.
			local row = Kit.group(card, {
				Name = "Row",
				Position = UDim2.fromOffset((width - Order.SIZE.X) / 2, 52),
				Size = UDim2.fromOffset(Order.SIZE.X, Order.SIZE.Y),
			})
			Order.draw(row, trial)
		end
		return used + card.Size.Y.Offset + 8
	end

	local set = Data.sets[trial.set]
	local solved = Trials.count(Store.profile, set.id)
	local who = stranger(trial)
	local note = Kit.panel(parent, {
		Name = "Set",
		tone = "raised",
		Position = UDim2.fromOffset(x, y + used + 8),
		Size = UDim2.fromOffset(width, if who then 78 else 38),
	})
	Kit.body(
		note,
		if data.setDone
			then `That's all of "{set.name}"! The set bonus is in there, too.`
			else `{set.name}: {solved} of {#set.trials} solved.`,
		{
			Name = "Count",
			Position = UDim2.fromOffset(14, 6),
			Size = UDim2.new(1, -28, 0, 26),
			TextColor3 = if data.setDone then Theme.GOLD else Theme.TEXT,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		}
	)
	if who then
		Kit.body(note, `Liked {Units.byId[who].name}? This hero was borrowed, but can join you for good from Summon.`, {
			Name = "Borrowed",
			Position = UDim2.fromOffset(14, 32),
			Size = UDim2.new(1, -28, 0, 40),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	return used + 8 + note.Size.Y.Offset
end

function BattleMode.choices(
	ticket: Protocol.BattleTicket,
	data: any,
	again: (stageId: string) -> ()
): { Results.Choice }
	local trial = trialOf(ticket)
	local list: Results.Choice = { name = "List", text = "TRIALS", width = 108, onPress = Router.back }
	local home: Results.Choice = { name = "Home", text = "HOME", width = 92, onPress = Router.home }
	if not data.solved then
		local retry: Results.Choice = {
			name = "Retry",
			text = "RETRY",
			main = true,
			icon = "PLAY",
			onPress = function()
				again(Desk.stageId(trial))
			end,
		}
		if Desk.hints(trial) == #trial.hints then
			return { retry, list, home }
		end
		local hint: Results.Choice = {
			name = "Hint",
			text = "HINT",
			width = 108,
			onPress = function(button)
				Desk.showHint(trial)
				readHint()
				button:setEnabled(Desk.hints(trial) < #trial.hints)
			end,
		}
		return { retry, hint, list, home }
	end
	local nextId = Trials.next(Store.profile, trial.id)
	if not nextId then
		list.main, list.width = true, nil
		return { list, home }
	end
	return {
		{
			name = "Next",
			text = "NEXT TRIAL",
			note = Data.byId[nextId].name,
			main = true,
			onPress = function()
				Desk.choose(nextId)
				Router.back()
			end,
		},
		list,
		home,
	}
end

return BattleMode
