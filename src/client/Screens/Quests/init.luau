--!strict
-- Quests: the next goal on top, then daily, weekly and achievement rows beside
-- the reward they add up to.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local CosmeticView = require("../UI/CosmeticView")
local Kit = require("../UI")
local Lead = require("../App/Lead")
local Router = require("../App/Router")
local Screens = require("../Screens")
local Store = require("../App/Store")
local TaskRow = require("@self/TaskRow")
local Text = require("../App/Text")
local TownTab = require("@self/TownTab")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Quests = require(ReplicatedStorage.Shared.Meta.Domains.Quests)
local Town = require(ReplicatedStorage.Shared.Meta.Domains.Town)

local Theme = Kit.Theme

local LEFT, TOP = 24, 126
local LIST = Vector2.new(620, 342)
local CARD = Vector2.new(280, 342)

local function anyReady(tasks: { any }): boolean
	for _, task in tasks do
		if task.ready then
			return true
		end
	end
	return false
end

local function claim(button: Kit.Button, questId: string)
	Act.claim(button, "Quests.claim", { questId = questId })
end

-- The strip that says what to do next.
local function drawGoal(parent: Frame, view: Quests.View, primary: boolean)
	local main = view.gift or view.main
	local collects = main.screen == "Quests" -- the next step is a reward on this very screen
	local row = Kit.panel(parent, {
		Name = "Goal",
		Position = UDim2.fromOffset(LEFT, 0),
		Size = UDim2.fromOffset(912, 64),
		edge = Theme.GOLD,
	})
	Kit.icon(row, "STORY", { Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(48, 48) })
	Kit.heading(row, "NEXT GOAL", {
		Position = UDim2.fromOffset(74, 9),
		Size = UDim2.fromOffset(200, 16),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.body(row, main.text, {
		Name = "Text",
		Position = UDim2.fromOffset(74, 27),
		Size = UDim2.fromOffset(if main.target > 1 then 400 else 640, 30),
		TextSize = 22,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if main.target > 1 then
		Kit.bar(row, {
			Position = UDim2.fromOffset(486, 22),
			Size = UDim2.fromOffset(240, 22),
			value = main.progress,
			max = main.target,
		})
	end
	if collects or Screens.canOpen(main.screen) then
		Kit.hero(row, {
			Name = "GoalGo",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(156, 52),
			text = if collects then "COLLECT" else "GO",
			kind = if primary then "primary" else "secondary",
			onPress = function(button)
				if collects then
					claim(button, main.id)
				else
					Router.open(main.screen, main.params)
				end
			end,
		})
	end
end

-- "Any 3 of 5": three marks to fill, the prize, and when new quests come.
local function drawTrack(parent: Frame, track: Quests.Track, what: string)
	local bonus = track.track
	local card = Kit.panel(parent, {
		Name = "Track",
		Position = UDim2.fromOffset(LEFT + 912 - CARD.X, TOP),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		edge = if bonus.ready then Theme.GOLD else nil,
	})
	Kit.plate(card, {
		Name = "Heading",
		Position = UDim2.fromOffset(12, 10),
		width = CARD.X - 24,
		height = 38,
		tone = if what == "weekly" then "violet" else "teal",
		text = `ANY {bonus.target} OF {#track.tasks}`,
	})

	local entries = Kit.rewardEntries(bonus.reward)
	local prize = Kit.group(card, {
		Name = "Prize",
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.fromOffset(CARD.X, 116),
	})
	local first = entries[1]
	if first and first.id == "FREE_GEMS" then
		-- Gems are the big one: show them that way.
		for i = 0, 3 do
			local ray = Instance.new("Frame")
			ray.Name = "Ray"
			ray.AnchorPoint = Vector2.new(0.5, 0.5)
			ray.BackgroundColor3 = Theme.tone("blue").light
			ray.BackgroundTransparency = 0.85
			ray.BorderSizePixel = 0
			ray.Position = UDim2.new(0, 78, 0.5, 0)
			ray.Rotation = i * 45
			ray.Size = UDim2.fromOffset(112, 18)
			ray.Parent = prize
			Kit.Motion.loop(ray, function(t)
				ray.Rotation = (i * 45 + t * 14) % 360
			end)
		end
		local gem = Kit.icon(prize, "FREE_GEMS", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 78, 0.5, 0),
			Size = UDim2.fromOffset(80, 80),
			ZIndex = 2,
		})
		Kit.Motion.loop(gem, function(t)
			gem.Position = UDim2.new(0, 78, 0.5, math.floor(math.sin(t * 2) * 2) * 2)
		end)
		Kit.heading(prize, Text.number(first.amount), {
			Name = "Amount",
			Position = UDim2.fromOffset(124, 18),
			Size = UDim2.fromOffset(146, 46),
			TextSize = Theme.TITLE,
		})
		Kit.heading(prize, "GEMS", {
			Position = UDim2.fromOffset(124, 64),
			Size = UDim2.fromOffset(146, 24),
			TextColor3 = Theme.tone("blue").light,
		})
		local rest = table.clone(bonus.reward)
		rest.resources = nil
		if #Kit.rewardEntries(rest) > 0 then
			Kit.body(prize, `+{rest.seasonXp} Season XP`, {
				Position = UDim2.fromOffset(124, 90),
				Size = UDim2.fromOffset(146, 20),
				TextSize = Theme.NOTE,
				TextColor3 = Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Center,
				fit = true,
			})
		end
	else
		local pitch = math.min(98, (CARD.X - 16) / #entries)
		for i, entry in entries do
			Kit.rewardTile(prize, {
				entry = entry,
				done = bonus.claimed,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, (i - (#entries + 1) / 2) * pitch, 0.5, 0),
				Size = UDim2.fromOffset(math.min(92, pitch - 4), 92),
			})
		end
	end

	-- One mark per quest that still counts.
	for i = 1, bonus.target do
		local filled = i <= bonus.progress
		local mark = Kit.panel(card, {
			Name = "Mark" .. i,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, (i - (bonus.target + 1) / 2) * 64, 0, 180),
			Size = UDim2.fromOffset(52, 52),
			tone = if filled then "green" else "panel",
		})
		if filled then
			Kit.icon(mark, "CHECK", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
			})
		else
			Kit.heading(mark, tostring(i), {
				Size = UDim2.fromScale(1, 1),
				TextColor3 = Theme.MUTED,
			})
		end
	end

	if bonus.claimed then
		Kit.heading(card, "COLLECTED!", {
			Name = "Collected",
			Position = UDim2.fromOffset(0, 250),
			Size = UDim2.new(1, 0, 0, 40),
			TextColor3 = Theme.GOOD,
		})
	else
		Kit.button(card, {
			Name = "ClaimTrack",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 246),
			Size = UDim2.fromOffset(CARD.X - 32, 52),
			text = if bonus.ready then "CLAIM" else `{bonus.target - bonus.progress} MORE TO GO`,
			kind = if bonus.ready then "good" else "quiet",
			enabled = bonus.ready,
			onPress = function(button)
				claim(button, bonus.id)
			end,
		})
	end
	Kit.countdown(card, {
		Name = "Reset",
		Position = UDim2.fromOffset(8, CARD.Y - 34),
		Size = UDim2.new(1, -16, 0, 20),
		TextColor3 = Theme.MUTED,
		endsAt = track.resetsAt,
		now = Store.now,
		prefix = `New {what} quests in `,
		doneText = "New quests are here!",
		fit = true,
	})
end

-- Achievements add up to looks: show the closest one, worn.
local function drawNextLook(parent: Frame)
	local card = Kit.panel(parent, {
		Name = "NextLook",
		Position = UDim2.fromOffset(LEFT + 912 - CARD.X, TOP),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
	})
	local near = Quests.nextLook(Store.profile, Store.ctx())
	Kit.plate(card, {
		Name = "Heading",
		Position = UDim2.fromOffset(12, 10),
		width = CARD.X - 24,
		height = 38,
		tone = "gold",
		text = if near then "CLOSEST LOOK" else "ALL YOURS",
	})
	if not near then
		Kit.empty(card, {
			Position = UDim2.fromOffset(0, 48),
			Size = UDim2.new(1, 0, 1, -48),
			icon = "CROWN",
			title = "YOU GOT THEM ALL",
			text = "Every achievement look is yours. Wow!",
		})
		return
	end
	local unitId, skin = Lead.get()
	local def = Cosmetics.byId[near.cosmeticId]
	CosmeticView.new(card, {
		cosmeticId = near.cosmeticId,
		unitId = unitId,
		skin = skin,
		scale = 1,
		Position = UDim2.fromOffset(12, 50),
		Size = UDim2.fromOffset(CARD.X - 24, 166),
	})
	Kit.heading(card, def.name, {
		Name = "Name",
		Position = UDim2.fromOffset(12, 220),
		Size = UDim2.new(1, -24, 0, 24),
		TextColor3 = Theme.GOLD,
		fit = true,
	})
	Kit.body(card, `{Kit.KIND_NAME[def.kind]}: {near.task.text}`, {
		Name = "How",
		Position = UDim2.fromOffset(16, 246),
		Size = UDim2.new(1, -32, 0, 44),
		TextSize = Theme.NOTE,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Kit.bar(card, {
		Position = UDim2.fromOffset(20, CARD.Y - 42),
		Size = UDim2.new(1, -40, 0, 24),
		value = near.task.progress,
		max = near.task.target,
	})
end

-- Waiting ones first, then the closest, finished ones last.
local function byInterest(tasks: { any }): { any }
	local function rank(task: any): number
		return if task.ready then 2 elseif task.claimed then -1 else task.progress / task.target
	end
	local order: { [any]: number } = {}
	for i, task in tasks do
		order[task] = i
	end
	local out = table.clone(tasks)
	table.sort(out, function(a, b)
		local x, y = rank(a), rank(b)
		return if x == y then order[a] < order[b] else x > y
	end)
	return out
end

-- The first tab with something to claim.
local function firstReady(): string
	local view = Quests.view(Store.profile, Store.ctx())
	if anyReady(view.daily.tasks) or view.daily.track.ready then
		return "daily"
	elseif anyReady(view.weekly.tasks) or view.weekly.track.ready then
		return "weekly"
	elseif anyReady(view.achievements) then
		return "achievements"
	end
	return if Town.ready(Store.profile, Store.ctx()) then "town" else "daily"
end

return {
	title = "QUESTS",
	tone = "teal",
	backdrop = "STUDY",
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "Quests", Size = UDim2.fromScale(1, 1) })
		local tab: string = ctx.params.tab or firstReady()
		local goal = Kit.group(root, { Name = "GoalArea", Size = UDim2.fromScale(1, 1), ZIndex = 1 })
		local bar = Kit.group(root, { Name = "Bar", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
		local body = Kit.group(root, { Name = "Rows", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
		local rows: Kit.Grid? = nil

		local list: { Kit.Tab } = {
			{ id = "daily", text = "DAILY" },
			{ id = "weekly", text = "WEEKLY" },
			{ id = "achievements", text = "ACHIEVEMENTS" },
		}
		if #Town.view(Store.profile, Store.ctx()) > 0 then
			table.insert(list, { id = "town", text = "TOWN" })
			-- Four are a squeeze: the long word gets the room the short ones can spare.
			list[1].width, list[3].width, list[4].width = 140, 222, 140
		elseif tab == "town" then
			tab = "daily"
		end
		ctx.params.tab = tab -- the same one after going back
		local draw: () -> ()
		local tabs = Kit.tabs(bar, {
			Position = UDim2.fromOffset(LEFT, 74),
			tabWidth = if #list > 3 then 172 else 210,
			selected = tab,
			tabs = list,
			onSelect = function(id: string)
				tab = id
				ctx.params.tab = id
				rows = nil
				draw()
			end,
		})
		local collect = Kit.group(bar, {
			Name = "Collect",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(LEFT + 912, 72),
			Size = UDim2.fromOffset(280, 48),
		})

		function draw()
			local view = Quests.view(Store.profile, Store.ctx())
			local daily = anyReady(view.daily.tasks) or view.daily.track.ready
			local weekly = anyReady(view.weekly.tasks) or view.weekly.track.ready
			local achievements = anyReady(view.achievements)
			local waiting = daily or weekly or achievements
			tabs.setReady("daily", daily)
			tabs.setReady("weekly", weekly)
			tabs.setReady("achievements", achievements)
			if #list > 3 then
				tabs.setReady("town", Town.ready(Store.profile, Store.ctx()))
			end

			goal:ClearAllChildren()
			drawGoal(goal, view, not waiting)
			collect:ClearAllChildren()
			if waiting then
				Kit.button(collect, {
					Name = "ClaimAll",
					Size = UDim2.fromScale(1, 1),
					text = "CLAIM ALL",
					icon = "GIFT",
					kind = "primary",
					onPress = function(button)
						Act.claim(button, "Quests.claimAll")
					end,
				})
			end

			if tab == "achievements" then
				-- Keeps its place in the list when something is claimed.
				local list = byInterest(view.achievements)
				if rows then
					local card = body:FindFirstChild("NextLook")
					if card then
						card:Destroy()
					end
					rows.set(list, true)
				else
					body:ClearAllChildren()
					local cell = Vector2.new(LIST.X - 24, 64)
					rows = Kit.grid(body, {
						Position = UDim2.fromOffset(LEFT - 8, TOP - 8),
						Size = UDim2.fromOffset(LIST.X + 8, LIST.Y + 12),
						cell = cell,
						columns = 1,
						gap = 6,
						items = list,
						render = function(parent, task)
							return TaskRow.new(parent, task, cell, function(button)
								claim(button, task.id)
							end)
						end,
					})
				end
				drawNextLook(body)
				return
			end
			if tab == "town" then
				local people = TownTab.list()
				local card = body:FindFirstChild("Neighbors")
				if card then
					card:Destroy()
				end
				if rows then
					rows.set(people, true)
				else
					body:ClearAllChildren()
					local cell = Vector2.new(LIST.X - 24, 64)
					rows = Kit.grid(body, {
						Position = UDim2.fromOffset(LEFT - 8, TOP - 8),
						Size = UDim2.fromOffset(LIST.X + 8, LIST.Y + 12),
						cell = cell,
						columns = 1,
						gap = 6,
						items = people,
						render = function(parent, neighbor)
							return TownTab.row(parent, neighbor, cell)
						end,
					})
				end
				TownTab.card(body, UDim2.fromOffset(LEFT + 912 - CARD.X, TOP), CARD)
				return
			end
			body:ClearAllChildren()
			local track = if tab == "weekly" then view.weekly else view.daily
			local high = 64
			local pitch = (LIST.Y - high) / (#track.tasks - 1)
			for i, task in track.tasks do
				local row = TaskRow.new(body, task, Vector2.new(LIST.X, high), function(button)
					claim(button, task.id)
				end)
				row.Position = UDim2.fromOffset(LEFT, math.floor(TOP + (i - 1) * pitch))
			end
			drawTrack(body, track, tab)
		end
		ctx.scope:add(Store.watch({
			"counters",
			"story",
			"waves",
			"wallet",
			"roster",
			"teams",
			"ftue",
			"hub",
			"session",
		}, draw))
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
