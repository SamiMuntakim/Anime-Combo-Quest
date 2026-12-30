--!strict
-- Where to fight: the story map, Infinite Waves and event stages on the left,
-- the chosen stage on the right. Params: stageId (what is chosen).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Detail = require("@self/Detail")
local EventRoad = require("@self/EventRoad")
local Info = require("@self/Info")
local Kit = require("../UI")
local Map = require("@self/Map")
local Router = require("../App/Router")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Story = require("../App/Story")
local Unlocks = require("../App/Unlocks")
local Waves = require("@self/Waves")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local StoryRules = require(ReplicatedStorage.Shared.Meta.Domains.Story)

local TAB_OF = { STORY = "story", WAVE = "waves", EVENT = "event" }

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Stages", Size = UDim2.fromScale(1, 1) })
	local place = Kit.group(root, {
		Name = "Place",
		Position = UDim2.fromOffset(12, 4),
		Size = UDim2.fromOffset(Map.SIZE.X, Map.SIZE.Y),
	})
	local detail = Kit.group(root, {
		Name = "Detail",
		Position = UDim2.fromOffset(612, 4),
		Size = UDim2.fromOffset(Detail.SIZE.X, Detail.SIZE.Y),
	})
	local tabs = Kit.group(root, { Name = "TabRow", Position = UDim2.fromOffset(8, 2), ZIndex = 5 })
	local draw: () -> ()

	-- From a button elsewhere that is about the waves.
	if ctx.params.tab == "waves" and not ctx.params.stageId then
		ctx.params.stageId = Info.wave()
	end

	local function choose(stageId: string)
		if ctx.params.stageId ~= stageId then
			ctx.params.stageId = stageId
			draw()
			Kit.Motion.slide(detail, 24, 0, 0.12)
		end
	end

	function draw()
		local p = Store.profile
		-- A stage that is gone (its event ended) falls back to the next useful one.
		local stage = Info.find(ctx.params.stageId or Info.default())
		if not stage or not TAB_OF[stage.kind] then
			stage = Info.find(Info.default())
		end
		local chosen = stage :: Info.StageDef
		ctx.params.stageId = chosen.id
		local event = EventRoad.view()
		local open = TAB_OF[chosen.kind]

		tabs:ClearAllChildren()
		local list = { { id = "story", text = "STORY", icon = "STORY" } }
		if Stages.wavesOpen(p) or Ftue.teased(p, "WAVES") or open == "waves" then
			table.insert(list, { id = "waves", text = "WAVES", icon = if Stages.wavesOpen(p) then "WAVES" else "LOCK" })
		end
		if event then
			table.insert(list, { id = "event", text = "EVENT", icon = "EVENT" })
		end
		if #list > 1 then
			Kit.tabs(tabs, {
				tabs = list,
				selected = open,
				tabWidth = if #list > 2 then 150 else 160,
				onSelect = function(id: string)
					if id == "waves" then
						choose(Info.wave())
					elseif id == "event" and event then
						choose(EventRoad.nextUp(event))
					else
						choose(Stages.nextStory(p) or Map.enter(StageData.chapters[#StageData.chapters]))
					end
				end,
			})
		end

		-- At the end of the row: everything that isn't on this screen.
		if Screens.canOpen("Modes") then
			Kit.button(tabs, {
				Name = "Modes",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromOffset(588, 2),
				Size = UDim2.fromOffset(if #list > 2 then 120 else 156, 42),
				kind = "secondary",
				icon = "MODES",
				iconSize = 28,
				text = if #list > 2 then "MODES" else "ALL MODES",
				textSize = Kit.Theme.SMALL,
				onPress = function()
					Router.replace("Modes")
				end,
			})
		end

		if open == "waves" then
			Unlocks.visit("WAVES")
			Waves.draw(place, chosen.id, choose)
		elseif open == "event" and event then
			EventRoad.draw(place, event, chosen.id, choose)
		else
			local chapter = StageData.chapterOf(chosen)
			if chapter.hard then
				Unlocks.visit("HARD_MODE")
			end
			Map.draw(place, chapter, chosen.id, choose)
			-- The first look at a new chapter.
			task.spawn(Story.tell, StoryRules.opening(p, chapter))
		end
		Detail.draw(detail, chosen)
	end

	ctx.scope:add(Store.watch({ "story", "waves", "teams", "roster", "event", "session" }, draw))
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "STAGES",
	backdrop = "ROAD",
	build = build,
} :: Screens.Screen
