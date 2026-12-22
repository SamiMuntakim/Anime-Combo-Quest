--!strict
-- The event that is on now, drawn as its own festival: its place, its name, its
-- stages, quests and token shop. After it ends the shop stays for a while.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local EarnGuide = require("../App/EarnGuide")
local EventShop = require("@self/Shop")
local EventStages = require("@self/Stages")
local Header = require("../App/Header")
local Kit = require("../UI")
local Router = require("../App/Router")
local Scenes = require("../UI/Scenes")
local Screens = require("../Screens")
local Store = require("../App/Store")
local TaskRow = require("./Quests/TaskRow")

local Events = require(ReplicatedStorage.Shared.Meta.Domains.Events)

local Theme = Kit.Theme

local BODY = 136 -- canvas y where the tab's content starts

local function drawQuests(parent: Frame, view: Events.View)
	local size = Vector2.new(452, 90)
	for i, task in view.quests do
		local row = TaskRow.new(parent, task, size, function(button)
			Act.claim(button, "Events.claimQuest", { questId = task.id })
		end)
		row.Position = UDim2.fromOffset(24 + (i - 1) % 2 * (size.X + 8), (i - 1) // 2 * (size.Y + 8))
	end
end

return {
	title = "EVENT",
	tone = "pink",
	backdrop = "FESTIVAL",
	header = false, -- it wears the event's own name
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "Event", Size = UDim2.fromScale(1, 1) })
		local built: Screens.Built = {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
		local first = Events.view(Store.profile, Store.ctx())
		if not first then
			Header.new(root, { title = "EVENT", tone = "pink", wallet = {} }, ctx.scope, Router.back)
			Kit.empty(root, {
				icon = "EVENT",
				title = "NO EVENT RIGHT NOW",
				text = "The next festival is being set up. Check back soon!",
				button = "HOME",
				onPress = Router.home,
			})
			return built
		end

		local tone = Scenes.tone(first.tint)
		Scenes.new(root, first.id, first.tint, UDim2.fromScale(0.5, 0.5))
		Header.new(root, { title = first.name, tone = tone, wallet = {} }, ctx.scope, Router.back)
		local strip = Kit.currencies(root, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 10),
			ZIndex = 6,
			resources = { "EVENT_TOKENS" },
			onPlus = EarnGuide.open,
		})
		local top = Kit.group(root, { Name = "Top", Size = UDim2.fromScale(1, 1), ZIndex = 4 })
		local body = Kit.group(root, {
			Name = "Body",
			Position = UDim2.fromOffset(0, BODY),
			Size = UDim2.new(1, 0, 1, -BODY),
			ZIndex = 3,
		})

		local params = ctx.params
		local tabs: Kit.Tabs? = nil
		local drawnPhase = ""
		local draw: () -> ()

		local function drawTop(view: Events.View)
			top:ClearAllChildren()
			local open = view.phase == "ACTIVE"
			local list = {
				{ id = "quests", text = "QUESTS", icon = "QUESTS" },
				{ id = "shop", text = "SHOP", icon = "SHOP" },
			}
			if open then
				table.insert(list, 1, { id = "stages", text = "STAGES", icon = "PLAY" })
			end
			if not params.tab or (params.tab == "stages" and not open) then
				params.tab = if open then "stages" else "shop"
			end
			tabs = Kit.tabs(top, {
				Position = UDim2.fromOffset(24, 80),
				tabWidth = 156,
				tabs = list,
				selected = params.tab,
				onSelect = function(id: string)
					params.tab = id
					draw()
				end,
			})
			local left = 24 + #list * 140 + 34
			local info = Kit.panel(top, {
				Name = "Info",
				Position = UDim2.fromOffset(left, 78),
				Size = UDim2.fromOffset(936 - left, 48),
			})
			Kit.body(
				info,
				if open
					then view.blurb
					else "The stages have closed. You can still use your tokens. After the shop closes, leftover tokens are gone.",
				{
					Name = "Blurb",
					Position = UDim2.fromOffset(14, 2),
					Size = UDim2.new(1, -186, 1, -4),
					TextSize = Theme.NOTE,
					TextYAlignment = Enum.TextYAlignment.Center,
					fit = true,
				}
			)
			Kit.heading(info, if open then "OPEN FOR" else "SHOP OPEN FOR", {
				Name = "When",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 6),
				Size = UDim2.fromOffset(150, 16),
				TextSize = Theme.SMALL,
				TextColor3 = Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Right,
				fit = true,
			})
			Kit.countdown(info, {
				Name = "Left",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 23),
				Size = UDim2.fromOffset(150, 20),
				TextXAlignment = Enum.TextXAlignment.Right,
				endsAt = if open then view.endsAt else view.shopEndsAt,
				now = Store.now,
				doneText = "Closed",
				onDone = function()
					task.defer(draw)
				end,
			})
		end

		local gone = false
		function draw()
			local view = Events.view(Store.profile, Store.ctx())
			if not view or view.id ~= first.id then
				if not gone then
					gone = true
					top:ClearAllChildren()
					body:ClearAllChildren()
					local card = Kit.panel(body, {
						Name = "Over",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.new(0.5, 0, 0, 20),
						Size = UDim2.fromOffset(520, 300),
					})
					Kit.empty(card, {
						icon = "EVENT",
						title = "THAT'S A WRAP!",
						text = "This event is over. Thank you for playing!",
						button = "HOME",
						onPress = Router.home,
					})
				end
				return
			end
			strip.set({ EVENT_TOKENS = view.tokens })
			if view.phase ~= drawnPhase then
				drawnPhase = view.phase
				drawTop(view)
			end
			local ready = false
			for _, task in view.quests do
				ready = ready or task.ready
			end
			if tabs then
				tabs.setReady("quests", ready)
			end
			body:ClearAllChildren()
			if params.tab == "stages" then
				local chosen = params.stage or EventStages.nextUp(view)
				EventStages.draw(body, view, chosen, tone, function(index)
					params.stage = index
					draw()
				end)
			elseif params.tab == "quests" then
				drawQuests(body, view)
			else
				EventShop.draw(body, view, params.item, function(itemId)
					params.item = itemId
					draw()
				end)
			end
		end
		ctx.scope:add(Store.watch({ "event", "counters", "cosmetics", "teams", "roster", "session" }, draw))
		return built
	end,
} :: Screens.Screen
