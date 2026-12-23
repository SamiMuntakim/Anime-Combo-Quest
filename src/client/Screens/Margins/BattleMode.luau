--!strict
-- Fights of The Margins on the Battle screen (Battle/Modes).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Results = require("../Battle/Results")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Data = require(ReplicatedStorage.Shared.Data.Margins)
local MarginFight = require(ReplicatedStorage.Shared.Content.MarginFight)
local Margins = require(ReplicatedStorage.Shared.Meta.Domains.Margins)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

local Theme = Kit.Theme

local INK = { 236, 230, 250 }

local BattleMode = { tint = INK }

-- Before the server has answered, so from the run itself.
function BattleMode.place(_stageId: string): { like: string, boss: boolean?, tint: { number } }
	local run = Store.profile.margins.run
	local fight = if run then run.fight else nil
	if not fight then
		return { like = "s10-01", tint = INK }
	elseif fight.kind == "BOSS" then
		local boss = Data.bosses.byId[fight.foes]
		return { like = boss.like, boss = true, tint = boss.tint }
	end
	return { like = `s{string.match(fight.foes, "^%d+")}-01`, tint = INK }
end

function BattleMode.title(ticket: Protocol.BattleTicket): string
	local mode: Margins.Mode = ticket.mode
	return if mode.fight == "BOSS"
		then string.upper(Data.bosses.byId[mode.foes].name)
		elseif mode.fight == "ELITE" then string.upper(MarginFight.leader(mode.foes))
		else `STEP {mode.row}`
end

function BattleMode.note(ticket: Protocol.BattleTicket): string?
	local mode: Margins.Mode = ticket.mode
	return if mode.fight == "FIGHT" then "THE MARGINS" else `THE MARGINS   STEP {mode.row}`
end

function BattleMode.leaveCost(_ticket: Protocol.BattleTicket): string?
	local run = Store.profile.margins.run
	return if run
			and not run.spare
			and MarginFight.extra(run.boons, "again") > 0
		then "Leaving counts as losing this fight. It would use up your Spare Page."
		else "Leaving counts as losing this fight, and that ends the run."
end

function BattleMode.headline(won: boolean): string
	return if won then "VICTORY!" else "OH NO!"
end

function BattleMode.result(
	parent: Frame,
	ticket: Protocol.BattleTicket,
	data: any,
	x: number,
	y: number,
	width: number
): number
	local mode: Margins.Mode = ticket.mode
	local panel = Kit.panel(parent, {
		Name = "Run",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, 96),
		edge = if data.won and data.over then Theme.GOLD else nil,
	})
	Kit.icon(panel, "MARGINS", { Position = UDim2.fromOffset(16, 20), Size = UDim2.fromOffset(56, 56) })
	local text = if data.won and data.over
		then "The end of the page. You walked all of The Margins!"
		elseif data.won and data.pages > 0 then `{Text.plural(data.pages, "page")} for you. And now, a boon!`
		elseif data.won then "This week's pages are all paid, but there is a boon for you!"
		elseif data.spare then "RIIIP! You tear out the Spare Page. Same enemies, a second chance!"
		else `The run ends on step {mode.row} of {#Data.ROWS}. Every run is new, so try another!`
	Kit.body(panel, text, {
		Name = "Text",
		Position = UDim2.fromOffset(86, 8),
		Size = UDim2.new(1, -102, 1, -16),
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	return 96
end

function BattleMode.choices(
	ticket: Protocol.BattleTicket,
	data: any,
	again: (stageId: string) -> ()
): { Results.Choice }
	local home: Results.Choice = { name = "Home", text = "HOME", width = 92, onPress = Router.home }
	if data.spare then
		return {
			{
				name = "Retry",
				text = "TRY AGAIN",
				main = true,
				icon = "PLAY",
				onPress = function()
					again(ticket.stageId)
				end,
			},
			{ name = "Map", text = "MAP", width = 108, onPress = Router.back },
			home,
		}
	end
	return {
		{
			name = "GoOn",
			text = if data.over then "SEE THE RUN" else "PICK A BOON",
			main = true,
			onPress = Router.back,
		},
		home,
	}
end

return BattleMode
