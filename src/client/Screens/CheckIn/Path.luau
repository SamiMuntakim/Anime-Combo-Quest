--!strict
-- The two check-in calendars: the newcomer's first seven days, with the unit
-- picks as big cards, and the 28-day cycle after that.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local CheckIn = require(ReplicatedStorage.Shared.Meta.Domains.CheckIn)

local Theme = Kit.Theme

local Path = {}

-- What a day gives besides the gems every day has.
local function extras(day: CheckIn.DayView): { Kit.RewardEntry }
	local out = {}
	for _, entry in Kit.rewardEntries(day.reward) do
		if entry.id ~= "FREE_GEMS" then
			table.insert(out, entry)
		end
	end
	return out
end

local function gems(parent: Instance, day: CheckIn.DayView, props: { [string]: any })
	local row = Kit.group(parent, { Name = "Gems", Size = UDim2.fromOffset(74, 24) })
	for key, value in props do
		(row :: any)[key] = value
	end
	local amount = (day.reward.resources :: { [string]: number }).FREE_GEMS
	Kit.icon(row, "FREE_GEMS", { Size = UDim2.fromOffset(24, 24) })
	Kit.heading(row, Text.short(amount), {
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.fromOffset(46, 24),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

-- A soft pulse on the card of the day that comes next.
local function mark(card: Frame)
	local edge = Instance.new("Frame")
	edge.Name = "Next"
	edge.BackgroundColor3 = Theme.GOLD
	edge.BackgroundTransparency = 0.8
	edge.BorderSizePixel = 0
	edge.Position = UDim2.fromOffset(4, 4)
	edge.Size = UDim2.new(1, -8, 1, -8)
	edge.ZIndex = 0
	edge.Parent = card
	Kit.Motion.loop(edge, function(t)
		edge.BackgroundTransparency = 0.82 + math.sin(t * 3) * 0.1
	end)
end

local function dayPlate(parent: Frame, day: CheckIn.DayView, width: number, tone: string)
	Kit.plate(parent, {
		Name = "Day",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -6),
		width = width,
		height = 30,
		textSize = Theme.SMALL,
		tone = tone,
		halftone = false,
		text = `DAY {day.day}`,
	})
end

-- A day with a unit to pick: the units stand there waiting.
local function choiceCard(parent: Frame, view: CheckIn.View, day: CheckIn.DayView, size: Vector2, at: UDim2)
	local choice = day.choice :: any
	local tall = size.Y > 250
	local card = Kit.panel(parent, {
		Name = "Day" .. day.day,
		Position = at,
		Size = UDim2.fromOffset(size.X, size.Y),
		tone = choice.rarity,
		edge = if day.next then Theme.GOLD else nil,
	})
	local inside = Kit.group(card, {
		Name = "Window",
		Position = UDim2.fromOffset(8, 24),
		Size = UDim2.new(1, -16, 1, if tall then -112 else -86),
		ClipsDescendants = true,
	})
	inside.BackgroundTransparency = 0
	inside.BackgroundColor3 = Theme.tone(choice.rarity).deep
	local options = CheckIn.options(Store.profile, Store.ctx(), choice.rarity)
	local shown = math.min(#options, if tall then 2 else 1)
	local floor = if tall then size.Y - 126 else 134 -- a small card shows them from the knees up
	for i = 1, shown do
		-- The first stands in front.
		local n = shown + 1 - i
		Kit.figure(inside, {
			unitId = options[n],
			scale = if tall then 1.5 else 1,
			look = if n == 1 then 1 else -1,
			aura = Theme.tone(choice.rarity).light,
			Position = UDim2.new(0.5, if shown == 1 then 0 elseif n == 1 then -26 else 32, 0, floor - (n - 1) * 96),
			ZIndex = if n == 1 then 3 else 2,
		})
	end
	if shown == 0 then
		Kit.icon(inside, "AWAKEN_MAT", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(64, 64),
		})
	end
	Kit.heading(
		card,
		if shown == 0 then `{choice.shards} SHARDS` elseif tall then "PICK A" else `PICK AN {choice.rarity}`,
		{
			Name = "Pick",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 6, 1, if tall then -62 else -38),
			Size = UDim2.new(1, -12, 0, 20),
			TextSize = Theme.SMALL,
			fit = true,
		}
	)
	if tall and shown > 0 then
		Kit.heading(card, choice.rarity, {
			Name = "Rarity",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 6, 1, -36),
			Size = UDim2.new(1, -12, 0, 24),
			TextColor3 = Theme.tone(choice.rarity).shine,
			fit = true,
		})
	end
	gems(card, day, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 6, 1, if tall then -10 else -14) })
	dayPlate(card, day, 96, if day.next then "gold" else "quiet")
	local open = false -- reached, but nothing picked yet
	for _, pending in view.pending do
		open = open or pending.milestone == choice.id
	end
	if open then
		Kit.dot(card, {})
		mark(card)
	elseif day.claimed then
		Kit.icon(card, "CHECK", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -12),
			Size = UDim2.fromOffset(64, 64),
			ZIndex = 6,
		})
	elseif day.next then
		mark(card)
	end
end

local function plainCard(parent: Frame, day: CheckIn.DayView, size: Vector2, at: UDim2)
	local card = Kit.panel(parent, {
		Name = "Day" .. day.day,
		Position = at,
		Size = UDim2.fromOffset(size.X, size.Y),
		tone = if day.claimed then "panel" else "raised",
		edge = if day.next then Theme.GOLD else nil,
	})
	if day.next then
		mark(card)
	end
	local list = extras(day)
	for i, entry in list do
		local spread = if #list > 1 then 26 else 0
		Kit.rewardTile(card, {
			entry = entry,
			done = if i == #list then day.claimed else nil,
			dim = day.claimed,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, (i - (#list + 1) / 2) * spread, 0, 32 + (i - 1) * 8),
			ZIndex = i,
		})
	end
	gems(card, day, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 6, 1, -14) })
	dayPlate(card, day, 96, if day.next then "gold" elseif day.claimed then "green" else "quiet")
end

-- Seven cards: six in two rows and day 7 beside them, twice as tall.
function Path.newcomer(parent: Frame, view: CheckIn.View, size: Vector2)
	local last = view.calendar[#view.calendar]
	local cell = Vector2.new(126, (size.Y - 16) // 2)
	for i, day in view.calendar do
		local at = UDim2.fromOffset((i - 1) % 3 * (cell.X + 8), (i - 1) // 3 * (cell.Y + 16))
		if day == last and day.choice then
			choiceCard(parent, view, day, Vector2.new(size.X - 3 * (cell.X + 8) - 4, size.Y), UDim2.fromOffset(406, 0))
		elseif day.choice then
			choiceCard(parent, view, day, cell, at)
		else
			plainCard(parent, day, cell, at)
		end
	end
end

-- Four weeks. The seventh day of each is the one with a present.
function Path.veteran(parent: Frame, view: CheckIn.View, size: Vector2)
	local gap, wide, columns = 6, 142, 7
	local cell = Vector2.new((size.X - wide - gap * 6) // 6, (size.Y - gap * 3) // 4)
	for i, day in view.calendar do
		local column, row = (i - 1) % columns, (i - 1) // columns
		local list = extras(day)
		local special = #list > 0
		local card = Kit.panel(parent, {
			Name = "Day" .. i,
			Position = UDim2.fromOffset(column * (cell.X + gap), row * (cell.Y + gap)),
			Size = UDim2.fromOffset(if special then wide else cell.X, cell.Y),
			tone = if special then "violet" elseif day.claimed then "panel" else "raised",
			edge = if day.next then Theme.GOLD else nil,
		})
		if day.next then
			mark(card)
		end
		Kit.heading(card, tostring(i), {
			Name = "Number",
			Position = UDim2.fromOffset(6, 7),
			Size = UDim2.fromOffset(if special then 34 else cell.X - 12, 24),
			TextSize = if special then Theme.LABEL else Theme.SMALL,
			TextColor3 = if day.next then Theme.GOLD elseif day.claimed then Theme.MUTED else Theme.TEXT,
			ZIndex = 3,
		})
		if special then
			Kit.icon(card, "FREE_GEMS", {
				Position = UDim2.fromOffset(8, 40),
				Size = UDim2.fromOffset(32, 32),
				ImageTransparency = if day.claimed then 0.5 else 0,
			})
			Kit.rewardTile(card, {
				entry = list[1],
				done = day.claimed,
				dim = day.claimed,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -3, 0.5, 0),
				onPress = function(tile)
					Kit.tip(tile.root, list[1].name, "You get this on day " .. i .. " of the cycle, plus gems.")
				end,
			})
		else
			Kit.icon(card, if day.claimed then "CHECK" else "FREE_GEMS", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 28),
				Size = UDim2.fromOffset(32, 32),
			})
			Kit.heading(card, Text.short((day.reward.resources :: { [string]: number }).FREE_GEMS), {
				Name = "Amount",
				Position = UDim2.fromOffset(4, 62),
				Size = UDim2.new(1, -8, 0, 20),
				TextSize = Theme.SMALL,
				TextColor3 = if day.claimed then Theme.MUTED else Theme.TEXT,
			})
		end
	end
end

return Path
