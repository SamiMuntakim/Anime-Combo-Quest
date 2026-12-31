--!strict
-- One quest as a row: what to do, how far along, what it pays, and one button
-- that either collects it or goes to where it is done. Events use it too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Theme = Kit.Theme

local TaskRow = {}

-- `stage` picks the one to open; without it, or if it finds none, Stages opens the next.
export type Place = { screen: string, icon: string, stage: (() -> string?)? }

-- The last story stage the player has won, or the last boss: it pays best.
local function lastWon(boss: boolean): string?
	local found: string? = nil
	for _, chapter in StageData.chapters do
		for _, stageId in chapter.stages do
			local fits = not boss or (StageData.get(stageId) :: StageData.StageDef).boss
			if fits and Stages.stars(Store.profile, stageId) > 0 then
				found = stageId
			end
		end
	end
	return found
end

-- The first stage won without all its stars: that one is easy by now. Hard Mode
-- comes after the story.
local function missingStars(): string?
	for _, chapters in { StageData.chapters, if Store.flag("HARD_MODE") then StageData.hard else {} } do
		for _, chapter in chapters do
			for _, stageId in chapter.stages do
				local stars = Stages.stars(Store.profile, stageId)
				if stars > 0 and stars < 3 then
					return stageId
				end
			end
		end
	end
	return nil
end

-- Where each counter goes up, by Counters.CounterId.
local PLACES: { [string]: Place } = {
	BATTLES_WON = { screen = "Stages", icon = "PLAY" },
	CHASES_TRIGGERED = { screen = "Stages", icon = "BOLT" },
	MAX_COMBO_REACHED = { screen = "Stages", icon = "FIST" },
	UNITS_LEVELED = { screen = "Units", icon = "XP" },
	UNITS_AWAKENED = { screen = "Units", icon = "SHARDS" },
	UPGRADES_DONE = { screen = "Units", icon = "ARROW_UP" },
	SUMMONS_PERFORMED = { screen = "Summon", icon = "SUMMON" },
	WAVES_CLEARED = { screen = "Stages", icon = "WAVES" },
	BEST_WAVE = { screen = "Stages", icon = "WAVES" },
	GEAR_UPGRADED = { screen = "Units", icon = "WEAPON" },
	TEAM_TESTED = { screen = "Team", icon = "TEAM" },
	STORY_CLEARED = { screen = "Stages", icon = "STORY" },
	STARS_EARNED = { screen = "Stages", icon = "STAR", stage = missingStars },
	UNITS_OWNED = { screen = "Summon", icon = "TEAM" },
	NON_CHAIN_WINS = { screen = "Team", icon = "SWORD" },
	DAYS_PLAYED = { screen = "CheckIn", icon = "CALENDAR" },
	GOLD_SPENT = { screen = "Units", icon = "GOLD" },
	FLAWLESS_WINS = { screen = "Stages", icon = "TEAM" },
	QUICK_WINS = { screen = "Stages", icon = "BOLT" },
	BIG_COMBO_WINS = { screen = "Stages", icon = "FIST" },
	BOSS_WINS = {
		screen = "Stages",
		icon = "SWORD",
		stage = function()
			return lastWon(true)
		end,
	},
	EVENT_WINS = { screen = "Event", icon = "PLAY" },
	REPEAT_WINS = {
		screen = "Stages",
		icon = "PLAY",
		stage = function()
			return lastWon(false)
		end,
	},
	HERO_STORIES = { screen = "HeroStories", icon = "HERO_STORIES" },
	TRIAL_WINS = { screen = "Trials", icon = "TRIALS" },
	ARENA_WON = { screen = "Arena", icon = "ARENA" },
	RAIDS_WON = { screen = "Raid", icon = "RAID" },
}

local CHIP = 46

-- Small icon-over-number rewards, right aligned at the end of `Position`.
-- Returns how wide they are.
function TaskRow.chips(parent: Instance, reward: any, props: { [string]: any }): Frame
	local entries = Kit.rewardEntries(reward)
	local root = Kit.group(parent, { Name = "Chips", Size = UDim2.fromOffset(#entries * CHIP, 48) })
	for key, value in props do
		(root :: any)[key] = value
	end
	for i, entry in entries do
		local isLook = entry.kind == "cosmetic"
		local chip = Kit.group(root, {
			Name = entry.id,
			Position = UDim2.fromOffset((i - 1) * CHIP, 0),
			Size = UDim2.fromOffset(CHIP, 48),
		})
		Kit.icon(
			chip,
			if isLook
				then "GIFT"
				elseif entry.kind == "resource" then entry.id
				elseif entry.kind == "pet" then "PETS"
				else "WEAPON",
			{
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
			}
		)
		Kit.heading(chip, if isLook then "Look" else Text.short(entry.amount), {
			Name = "Amount",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 32),
			Size = UDim2.fromOffset(CHIP, 16),
			TextSize = Theme.SMALL,
			TextColor3 = if isLook then Theme.GOLD else Theme.TEXT,
			fit = true,
		})
	end
	return root
end

-- Goes to where a task is done. Nil if that screen isn't open.
function TaskRow.place(counter: string?): Place?
	local place = PLACES[counter or ""]
	return if place and Screens.canOpen(place.screen) then place else nil
end

function TaskRow.go(place: Place)
	local params = nil
	-- Stages opens on the story by itself; wave quests want the waves.
	if place.icon == "WAVES" and Stages.wavesOpen(Store.profile) then
		local starts = Stages.waveStarts(Store.profile)
		params = { stageId = `wave-{starts[#starts]}` }
	elseif place.stage then
		params = { stageId = place.stage() }
	end
	Router.open(place.screen, params)
end

-- `size` in canvas pixels; `onClaim(button)` collects it.
function TaskRow.new(parent: Instance, task: any, size: Vector2, onClaim: (Kit.Button) -> ()): Frame
	local row = Kit.panel(parent, {
		Name = task.id,
		Size = UDim2.fromOffset(size.X, size.Y),
		tone = if task.claimed then "panel" else "raised",
		edge = if task.ready then Theme.GOLD else nil,
	})
	local known = PLACES[task.counter or ""]
	local middle = size.Y // 2
	local icon = Kit.icon(row, if known then known.icon else "QUESTS", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(34, middle),
		Size = UDim2.fromOffset(if task.claimed then 32 else 48, if task.claimed then 32 else 48),
		ImageTransparency = if task.claimed then 0.5 else 0,
	})
	icon.Name = "What"

	local right = 118
	local chips = #Kit.rewardEntries(task.reward) * CHIP
	local room = size.X - 66 - right - chips - 10
	Kit.body(row, task.text, {
		Name = "Text",
		Position = UDim2.fromOffset(66, 6),
		Size = UDim2.fromOffset(room, size.Y - 36),
		TextColor3 = if task.claimed then Theme.MUTED else Theme.TEXT,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if task.claimed then
		Kit.body(row, "Collected!", {
			Name = "Collected",
			Position = UDim2.fromOffset(66, size.Y - 30),
			Size = UDim2.fromOffset(room, 20),
			TextColor3 = Theme.GOOD,
			TextSize = Theme.NOTE,
		})
	else
		Kit.bar(row, {
			Position = UDim2.fromOffset(66, size.Y - 29),
			Size = UDim2.fromOffset(room - 6, 20),
			value = task.progress,
			max = task.target,
			tone = if task.ready then "green" else "gold",
		})
	end
	TaskRow.chips(row, task.reward, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -right, 0, middle),
	})

	if task.claimed then
		Kit.icon(row, "CHECK", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -60, 0, middle),
			Size = UDim2.fromOffset(48, 48),
		})
	else
		local place = TaskRow.place(task.counter)
		if task.ready or place then
			Kit.button(row, {
				Name = if task.ready then "Claim" else "Go",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0, middle),
				Size = UDim2.fromOffset(100, 48),
				text = if task.ready then "CLAIM" else "GO",
				kind = if task.ready then "good" else "quiet",
				onPress = function(button)
					if task.ready then
						onClaim(button)
					elseif place then
						TaskRow.go(place)
					end
				end,
			})
		end
	end
	return row
end

return TaskRow
