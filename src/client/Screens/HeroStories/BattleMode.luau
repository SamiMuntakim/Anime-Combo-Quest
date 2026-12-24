--!strict
-- Hero Stories on the Battle screen (Battle/Modes): where an episode is fought, its
-- scenes, and what comes after it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Results = require("../Battle/Results")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Tell = require("./Tell")

local Data = require(ReplicatedStorage.Shared.Data.HeroStories)
local HeroStories = require(ReplicatedStorage.Shared.Meta.Domains.HeroStories)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local BattleMode = { tint = { 255, 255, 255 }, restart = true }

-- Stages whose backdrop and song a place has.
local LIKE: { [Data.Place]: string } = {
	HARBOR = "s1-01",
	VILLAGE = "s2-01",
	YARD = "dummy",
	TOWN = "prologue",
}

local function episodeOf(ticket: Protocol.BattleTicket): Data.Episode
	return Data.byId[ticket.mode.hero].episodes[ticket.mode.episode]
end

function BattleMode.place(stageId: string): { like: string, boss: boolean?, tint: { number } }
	local episode = HeroStories.find(stageId)
	if not episode then
		return { like = LIKE.TOWN, tint = BattleMode.tint }
	end
	return { like = LIKE[episode.place], boss = episode.index == Data.EPISODES, tint = episode.tint }
end

function BattleMode.title(ticket: Protocol.BattleTicket): string
	return string.upper(episodeOf(ticket).name)
end

function BattleMode.note(ticket: Protocol.BattleTicket): string?
	return `{string.upper(Units.byId[ticket.mode.hero].name)}   EPISODE {ticket.mode.episode}`
end

-- Trying costs nothing.
function BattleMode.leaveCost(_ticket: Protocol.BattleTicket): string?
	return nil
end

function BattleMode.before(stageId: string)
	local episode = HeroStories.find(stageId)
	if episode and not HeroStories.blocked(Store.profile, episode) then
		Tell.before(episode)
	end
end

function BattleMode.after(ticket: Protocol.BattleTicket): (() -> ())?
	return Tell.after(episodeOf(ticket))
end

function BattleMode.result(
	parent: Frame,
	ticket: Protocol.BattleTicket,
	data: any,
	x: number,
	y: number,
	width: number
): number
	local episode = episodeOf(ticket)
	local p = Store.profile
	local story = Data.byId[episode.hero]
	local won = HeroStories.won(p, episode.hero)
	local panel = Kit.panel(parent, {
		Name = "Story",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, 104),
		edge = if data.finished then Theme.GOLD else nil,
	})
	Kit.body(panel, story.name, {
		Name = "StoryName",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -170, 0, 32),
		TextSize = 20,
		TextColor3 = Theme.GOLD,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	for i = 1, Data.EPISODES do
		local star = Kit.icon(panel, if i <= won then "STAR" else "STAR_EMPTY", {
			Name = "Star" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -120 + (i - 1) * 42, 0, 26),
			Size = UDim2.fromOffset(32, 32),
		})
		if data.first and i == episode.index then
			Kit.Motion.pop(star, 1.9, 0.35)
		end
	end
	local after = story.episodes[episode.index + 1]
	local hero = Units.byId[episode.hero].name
	Kit.body(
		panel,
		if not data.won
			then "So close! Try again as often as you like. With Auto off, you pick every move yourself."
			elseif data.finished then `The end! The title "{story.title.name}" is yours.`
			elseif not data.first then "You have won this one before, so it was just for fun."
			elseif
				after and HeroStories.blocked(p, after)
			then `{hero} has more to tell, once you are on the same team.`
			else `Next: {after.name}`,
		{
			Name = "What",
			Position = UDim2.fromOffset(16, 46),
			Size = UDim2.new(1, -32, 0, 50),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		}
	)
	return 104
end

function BattleMode.choices(
	ticket: Protocol.BattleTicket,
	data: any,
	again: (stageId: string) -> ()
): { Results.Choice }
	local episode = episodeOf(ticket)
	local back: Results.Choice = { name = "Stories", text = "STORIES", width = 118, onPress = Router.back }
	local home: Results.Choice = { name = "Home", text = "HOME", width = 92, onPress = Router.home }
	local after = Data.byId[episode.hero].episodes[episode.index + 1]
	if not data.won then
		return {
			{
				name = "Retry",
				text = "RETRY",
				main = true,
				icon = "PLAY",
				onPress = function()
					again(HeroStories.stageId(episode))
				end,
			},
			back,
			home,
		}
	elseif after and not HeroStories.blocked(Store.profile, after) then
		return {
			{
				name = "Next",
				text = "NEXT EPISODE",
				note = after.name,
				main = true,
				onPress = function()
					again(HeroStories.stageId(after))
				end,
			},
			back,
			home,
		}
	end
	back.main, back.width = true, nil
	if Screens.canOpen("Summon") and not Store.profile.roster[episode.hero] then
		return {
			back,
			{
				name = "Summon",
				text = "SUMMON",
				width = 118,
				onPress = function()
					Router.open("Summon")
				end,
			},
			home,
		}
	end
	return { back, home }
end

return BattleMode
