--!strict
-- Check-in: today's gift, one tap to take it, and the days around it. Days are
-- counted, never chained, and the screen says so.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local Kit = require("../UI")
local Path = require("@self/Path")
local Picker = require("@self/Picker")
local Screens = require("../Screens")
local Store = require("../App/Store")

local CheckIn = require(ReplicatedStorage.Shared.Meta.Domains.CheckIn)

local Theme = Kit.Theme

local GIFT = Vector2.new(316, 452)

-- Turning light behind the present.
local function rays(parent: Frame, center: UDim2, tone: string)
	local root = Kit.group(parent, { Name = "Rays", Position = center, Size = UDim2.fromOffset(2, 2), ZIndex = 1 })
	for i = 0, 5 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.BackgroundColor3 = Theme.tone(tone).light
		ray.BackgroundTransparency = 0.86
		ray.BorderSizePixel = 0
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(204, 26)
		ray.Parent = root
		Kit.Motion.loop(ray, function(t)
			ray.Rotation = (i * 30 + t * 10) % 360
		end)
	end
end

local function drawGift(parent: Frame, view: CheckIn.View, onClaim: (Kit.Button) -> ())
	parent:ClearAllChildren()
	local waiting = view.pending[1]
	local day: CheckIn.DayView? = nil -- today's gift, or the one after it
	for _, entry in view.calendar do
		if entry.next then
			day = entry
		end
	end
	local card = Kit.panel(parent, {
		Name = "Gift",
		Position = UDim2.fromOffset(24, 8),
		Size = UDim2.fromOffset(GIFT.X, GIFT.Y),
		edge = if view.canClaim or waiting then Theme.GOLD else nil,
	})
	Kit.plate(card, {
		Name = "Heading",
		Position = UDim2.fromOffset(12, 10),
		width = GIFT.X - 24,
		height = 42,
		tone = if view.canClaim or waiting then "gold" else "quiet",
		text = if view.canClaim then "TODAY'S GIFT" elseif waiting then "YOUR PICK" else "NEXT GIFT",
	})

	local center = UDim2.new(0.5, 0, 0, 132)
	if view.canClaim or waiting then
		rays(card, center, if waiting and not view.canClaim then waiting.rarity else "gold")
	end
	local box = Kit.icon(card, if view.canClaim or waiting then "GIFT" else "CLOCK", {
		Name = "Box",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = center,
		Size = UDim2.fromOffset(112, 112),
		ZIndex = 2,
	})
	if view.canClaim then
		-- It can't wait to be opened.
		Kit.Motion.loop(box, function(t)
			local beat = t % 1.8
			local hop = if beat < 0.5 then math.abs(math.sin(beat / 0.5 * math.pi * 2)) else 0
			box.Position = center - UDim2.fromOffset(0, math.floor(hop * 7) * 2)
		end)
	end

	if waiting and not view.canClaim then
		local rarity = string.lower(waiting.rarity)
		local text = if #waiting.options > 0
			then `Pick a new {rarity} unit. It waits here for you, so take your time.`
			else `You have every {rarity} unit already, so there are shards in here for you.`
		Kit.body(card, text, {
			Position = UDim2.fromOffset(20, 214),
			Size = UDim2.new(1, -40, 0, 70),
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Kit.hero(card, {
			Name = "Pick",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -72),
			Size = UDim2.fromOffset(284, 72),
			text = if #waiting.options > 0 then "PICK A UNIT" else "OPEN IT",
			textSize = Theme.HEADING,
			kind = "primary",
			ready = true,
			onPress = function()
				Picker.open(waiting.milestone)
			end,
		})
	elseif day then
		local entries = Kit.rewardEntries(day.reward)
		local count = #entries + (if day.choice then 1 else 0)
		for i, entry in entries do
			Kit.rewardTile(card, {
				entry = entry,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, (i - (count + 1) / 2) * 98, 0, 208),
				ZIndex = 2,
			})
		end
		if day.choice then
			local pick = Kit.panel(card, {
				Name = "PickTile",
				tone = day.choice.rarity,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, (count - (count + 1) / 2) * 98, 0, 208),
				Size = UDim2.fromOffset(92, 92),
				ZIndex = 2,
			})
			Kit.icon(pick, "TEAM", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 14),
				Size = UDim2.fromOffset(48, 48),
			})
			Kit.heading(pick, "Your pick", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -6),
				Size = UDim2.new(1, -8, 0, 18),
				TextSize = Theme.SMALL,
				fit = true,
			})
		end
		if view.canClaim then
			Kit.hero(card, {
				Name = "ClaimGift",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -56),
				Size = UDim2.fromOffset(284, 80),
				text = "OPEN IT",
				textSize = Theme.HEADING,
				kind = "primary",
				onPress = onClaim,
			})
		else
			Kit.countdown(card, {
				Name = "Ready",
				Position = UDim2.fromOffset(8, 322),
				Size = UDim2.new(1, -16, 0, 26),
				TextSize = Theme.LABEL,
				TextColor3 = Theme.GOLD,
				endsAt = view.nextAt,
				now = Store.now,
				prefix = "Ready in ",
				doneText = "Ready now!",
				fit = true,
			})
			Kit.body(card, "You got today's gift. See you next time!", {
				Name = "Got",
				Position = UDim2.fromOffset(20, 352),
				Size = UDim2.new(1, -40, 0, 26),
				TextXAlignment = Enum.TextXAlignment.Center,
				fit = true,
			})
		end
	else
		Kit.body(card, "You finished this whole calendar! A new one starts next time.", {
			Position = UDim2.fromOffset(20, 220),
			Size = UDim2.new(1, -40, 0, 60),
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Kit.countdown(card, {
			Name = "Ready",
			Position = UDim2.fromOffset(8, 300),
			Size = UDim2.new(1, -16, 0, 26),
			TextSize = Theme.LABEL,
			TextColor3 = Theme.GOLD,
			endsAt = view.nextAt,
			now = Store.now,
			prefix = "Ready in ",
			doneText = "Ready now!",
			fit = true,
		})
	end
	Kit.heading(card, `{view.days} {if view.days == 1 then "DAY" else "DAYS"} SO FAR`, {
		Name = "Days",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -16),
		Size = UDim2.new(1, -16, 0, 20),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
	})
end

local function drawCalendar(parent: Frame, view: CheckIn.View)
	parent:ClearAllChildren()
	local area = Kit.group(parent, {
		Name = "Calendar",
		Position = UDim2.fromOffset(24 + GIFT.X + 16, 8),
		Size = UDim2.fromOffset(580, GIFT.Y),
	})
	Kit.heading(area, if view.newcomer then "YOUR FIRST 7 DAYS" else "YOUR 28 DAYS", {
		Name = "CalendarTitle",
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.body(area, "Missed a day? That's fine! Your days wait for you and never start over.", {
		Name = "MissedDays",
		Position = UDim2.fromOffset(0, 26),
		Size = UDim2.new(1, 0, 0, 24),
		TextColor3 = Theme.tone("teal").light,
		fit = true,
	})
	local days = Kit.group(area, {
		Name = "Days",
		Position = UDim2.fromOffset(0, if view.newcomer then 64 else 56),
		Size = UDim2.new(1, 0, 1, if view.newcomer then -64 else -56),
	})
	if view.newcomer then
		Path.newcomer(days, view, Vector2.new(580, GIFT.Y - 64))
	else
		Path.veteran(days, view, Vector2.new(580, GIFT.Y - 56))
	end
end

return {
	title = "CHECK-IN",
	tone = "pink",
	backdrop = "STUDY",
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "CheckIn", Size = UDim2.fromScale(1, 1) })
		local gift = Kit.group(root, { Name = "GiftArea", Size = UDim2.fromScale(1, 1) })
		local calendar = Kit.group(root, { Name = "CalendarArea", Size = UDim2.fromScale(1, 1) })

		local function claim(button: Kit.Button)
			local result = Act.run(button, "CheckIn.claim")
			if not result.ok then
				return
			end
			local data = result.data
			Kit.rewards(Kit.grantedEntries(data.granted, Store.profile.gear), {
				title = `DAY {data.day}`,
				note = if (data.granted.toInbox or 0) > 0
					then "Your bag is full, so some gear is waiting in your inbox."
					else nil,
				button = if data.choose then "NOW PICK A UNIT" else nil,
				onClose = function()
					if data.choose and not ctx.scope.closed then
						Picker.open(data.choose)
					end
				end,
			})
		end
		local function draw()
			local view = CheckIn.view(Store.profile, Store.ctx())
			drawGift(gift, view, claim)
			drawCalendar(calendar, view)
		end
		ctx.scope:add(Store.watch({ "checkIn", "roster", "cosmetics", "session" }, draw))
		-- Midnight can pass while the screen is open.
		local open = CheckIn.view(Store.profile, Store.ctx()).canClaim
		Kit.Motion.loop(root, function()
			local now = CheckIn.view(Store.profile, Store.ctx()).canClaim
			if now ~= open then
				open = now
				draw()
			end
		end, true)
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
