--!strict
-- The running event's stages, to fight for event tokens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Map = require("./Map")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Events = require(ReplicatedStorage.Shared.Meta.Domains.Events)

local Theme = Kit.Theme

local EventRoad = {}

-- The running event, or nil when there are no stages to play.
function EventRoad.view(): Events.View?
	local view = Events.view(Store.profile, Store.ctx())
	return if view and #view.stages > 0 then view else nil
end

-- The first stage still to beat, else the last one.
function EventRoad.nextUp(view: Events.View): string
	for _, entry in view.stages do
		if not entry.cleared then
			return entry.stage.id
		end
	end
	return view.stages[#view.stages].stage.id
end

-- Draws into `parent`, Map.SIZE big.
function EventRoad.draw(parent: Frame, view: Events.View, chosen: string, onChoose: (stageId: string) -> ())
	parent:ClearAllChildren()
	local wide = Map.SIZE.X - 8
	local top = Kit.slant(parent, {
		tone = "pink",
		width = wide,
		height = 76,
		halftone = true,
		lip = 2,
	}, { Name = "Event", Position = UDim2.fromOffset(0, 54), ZIndex = 0 })
	Kit.heading(top, string.upper(view.name), {
		Name = "EventName",
		Position = UDim2.fromOffset(48, 8),
		Size = UDim2.fromOffset(330, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.countdown(top, {
		Position = UDim2.fromOffset(48, 42),
		Size = UDim2.fromOffset(330, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		endsAt = view.endsAt,
		now = Store.now,
		prefix = "Ends in ",
	})
	Kit.icon(top, "EVENT_TOKENS", { Position = UDim2.fromOffset(392, 18), Size = UDim2.fromOffset(32, 32) })
	Kit.heading(top, Text.short(view.tokens), {
		Name = "Tokens",
		Position = UDim2.fromOffset(430, 14),
		Size = UDim2.fromOffset(100, 40),
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	for i, entry in view.stages do
		local stage = entry.stage
		local row = Kit.button(parent, {
			Name = "Stage" .. i,
			Position = UDim2.fromOffset(0, 138 + (i - 1) * 54),
			Size = UDim2.fromOffset(wide, 50),
			tone = if stage.id == chosen then "blue" else "quiet",
			onPress = function()
				onChoose(stage.id)
			end,
		})
		Kit.icon(row.face, if entry.cleared then "CHECK" elseif entry.open then "PLAY" else "LOCK", {
			Position = UDim2.fromOffset(14, 6),
		})
		Kit.body(row.face, `{i}. {stage.name}`, {
			Name = "StageName",
			Position = UDim2.fromOffset(58, 0),
			Size = UDim2.new(0, 330, 1, -4),
			TextSize = 20,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		if stage.boss then
			Kit.icon(row.face, "CROWN", { Position = UDim2.fromOffset(400, 6) })
		end
		Kit.icon(row.face, "EVENT_TOKENS", { Position = UDim2.fromOffset(456, 8), Size = UDim2.fromOffset(28, 28) })
		Kit.heading(row.face, `+{stage.tokens}`, {
			Position = UDim2.fromOffset(490, 0),
			Size = UDim2.new(0, 80, 1, -4),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end
	if Screens.canOpen("Event") then
		Kit.button(parent, {
			Name = "EventShop",
			Position = UDim2.fromOffset(0, 412),
			Size = UDim2.fromOffset(wide, 48),
			kind = "secondary",
			text = "EVENT PRIZES",
			icon = "GIFT",
			onPress = function()
				Router.open("Event")
			end,
		})
	end
end

return EventRoad
