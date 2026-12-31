--!strict
-- The way back into a story fight: whoever leaves its results for Team or Units gets a
-- gold FIGHT button there, and Back leads to that stage on the map.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../UI")
local Router = require("./Router")
local Store = require("./Store")

local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Rematch = {}

local WIDE, GAP = 172, 8
local SCREENS: { [string]: boolean } = { Team = true, Units = true }

local waiting: StageData.StageDef? = nil

Router.changed:connect(function(id: string)
	-- Pets is a tab of the same screen to the player. Anywhere else, the fight is left behind.
	if not SCREENS[id] and id ~= "Pets" then
		waiting = nil
	end
end)

-- Which fight to offer after this one: the same again, or after a win the next stage if
-- it is still to be won.
function Rematch.after(stage: StageData.StageDef, won: boolean, nextId: string?): StageData.StageDef?
	if stage.kind ~= "STORY" then
		return nil
	end
	local ahead = if won and nextId then StageData.get(nextId) else nil
	if ahead and ahead.kind == "STORY" and Stages.stars(Store.profile, ahead.id) == 0 then
		stage = ahead
	end
	return if Stages.unlocked(Store.profile, stage) then stage else nil
end

-- The results are up: `nextId` is what follows `stage`.
function Rematch.ended(stage: StageData.StageDef, won: boolean, nextId: string?)
	waiting = Rematch.after(stage, won, nextId)
end

-- Router.replace for the results.
function Rematch.leave(id: string, params: { [string]: any }?): boolean
	local stage = waiting
	if stage and SCREENS[id] then
		return Router.replaceOver(id, params, "Stages", { stageId = stage.id })
	end
	return Router.replace(id, params)
end

-- How much of its row the button needs: 0 if there is none.
function Rematch.room(): number
	return if waiting then WIDE + GAP else 0
end

-- At the right end of a row `width` wide. `before` may yield: a team is saved first.
function Rematch.button(parent: Instance, width: number, before: (() -> ())?)
	local stage = waiting
	if not stage then
		return
	end
	Kit.button(parent, {
		Name = "Rematch",
		Position = UDim2.fromOffset(width - WIDE, 0),
		Size = UDim2.fromOffset(WIDE, 44),
		kind = "primary",
		icon = "PLAY",
		iconSize = 24,
		text = `FIGHT {if stage.hard then "HARD " else ""}{stage.chapter}-{stage.index}`,
		textSize = Kit.Theme.SMALL,
		onPress = function(button)
			button:setBusy(true)
			if before then
				before()
			end
			if button.root.Parent and not Router.replace("Battle", { stageId = stage.id }) then
				button:setBusy(false)
			end
		end,
	})
end

return Rematch
