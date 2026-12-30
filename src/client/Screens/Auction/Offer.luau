--!strict
-- The listing that was tapped: what it is, what it would do for the player, and
-- the button that buys it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local EarnGuide = require("../../App/EarnGuide")
local Goods = require("./Goods")
local Kit = require("../../UI")
local Stall = require("./Stall")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Auction = require(ReplicatedStorage.Shared.Meta.Domains.Auction)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

type Card = Protocol.MarketCard

local Theme = Kit.Theme

local Offer = {}

Offer.SIZE = Vector2.new(304, 414)
local WIDE = Offer.SIZE.X - 24
local TALL = 168 -- of the display
local COUNTER_Y = 138

-- The thing itself, on the counter under the cloth roof.
function Offer.display(parent: Instance, item: any)
	local tone = Goods.tone(item)
	local stage = Kit.group(parent, {
		Name = "Display",
		BackgroundColor3 = Theme.tone(tone).deep,
		BackgroundTransparency = 0,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.fromOffset(Offer.SIZE.X - 12, TALL),
	})
	local wide = Offer.SIZE.X - 12
	-- Light falling on it.
	for i, share in { 0.62, 0.42, 0.24 } do
		Kit.group(stage, {
			Name = "Light" .. i,
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Theme.tone(tone).light,
			BackgroundTransparency = 0.86,
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromScale(share, 1),
		})
	end
	Stall.counter(stage, wide, { Position = UDim2.fromOffset(0, COUNTER_Y), ZIndex = 2 })
	if item.kind == "COPY" then
		local figure = Kit.figure(stage, {
			unitId = item.id,
			scale = 1,
			Position = UDim2.fromOffset(wide / 2, COUNTER_Y + 6),
			ZIndex = 6, -- in front of the roof
		})
		figure:play("ATTACK")
	else
		local art = Goods.picture(stage, item, 96, { Position = UDim2.fromOffset(wide / 2, 88), ZIndex = 3 })
		Kit.Motion.loop(art, function(t)
			art.Position = UDim2.fromOffset(wide / 2, 88 + math.round(math.sin(t * 2.4) * 2) * 2)
		end)
	end
	Stall.roof(stage, wide, "teal", { ZIndex = 5 })
end

-- A stall with nothing on it, for when there is nothing to show.
function Offer.blank(parent: Instance)
	local stage = Kit.group(parent, {
		Name = "Blank",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.fromOffset(Offer.SIZE.X - 12, TALL),
	})
	Kit.icon(stage, "AUCTION", {
		AnchorPoint = Vector2.new(0.5, 1),
		ImageTransparency = 0.6,
		Position = UDim2.new(0.5, 0, 0, COUNTER_Y - 6),
		Size = UDim2.fromOffset(64, 64),
	})
	Stall.counter(stage, Offer.SIZE.X - 12, { Position = UDim2.fromOffset(0, COUNTER_Y), ZIndex = 2 })
	Stall.roof(stage, Offer.SIZE.X - 12, "quiet", { ZIndex = 5 })
end

local function drawGearStats(parent: Instance, y: number, item: any)
	for i, line in Goods.stats(item) do
		local x = (i - 1) * (WIDE / 2)
		Kit.heading(parent, line.name, {
			Name = "Stat" .. i,
			Position = UDim2.fromOffset(12 + x, y),
			Size = UDim2.fromOffset(74, 20),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		Kit.heading(parent, line.now, {
			Name = "Value" .. i,
			Position = UDim2.fromOffset(12 + x + 74, y),
			Size = UDim2.fromOffset(62, 20),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.GOOD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
	end
end

local function drawMeaning(parent: Instance, y: number, meaning: Goods.Meaning)
	local box = Kit.panel(parent, {
		Name = "Meaning",
		tone = "raised",
		Position = UDim2.fromOffset(8, y),
		Size = UDim2.fromOffset(Offer.SIZE.X - 16, 70),
	})
	Kit.icon(box, meaning.icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0) })
	Kit.heading(box, meaning.title, {
		Name = "Title",
		Position = UDim2.fromOffset(52, 5),
		Size = UDim2.new(1, -62, 0, 20),
		TextSize = Theme.SMALL,
		TextColor3 = if meaning.good then Theme.GOOD else Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.explained(box, meaning.text, {
		Name = "Text",
		Position = UDim2.fromOffset(52, 25),
		Size = UDim2.new(1, -62, 1, -29),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
end

local function celebrate(data: any)
	local granted = {
		resources = {},
		gear = if data.item.kind == "GEAR" then { data.item.uid } else {},
		units = if data.added then { data.added } else {},
		pets = {},
		cosmetics = {},
		eventTokens = 0,
		seasonXp = 0,
	}
	local entries = Kit.grantedEntries(granted :: any, Store.profile.gear)
	if entries[1] and data.item.kind == "GEAR" then
		entries[1].name = Goods.name(data.item)
	end
	Kit.rewards(entries, {
		title = "IT'S YOURS!",
		note = `You paid {Text.number(data.price)} Gold.`,
	})
end

local function buy(button: Kit.Button, card: Card, onDone: () -> ())
	local p = Store.profile
	local meaning = Goods.meaning(p, card.item)
	if Auction.isBig(p, card.price) or not meaning.good then
		local left = Text.number(p.wallet.GOLD - card.price)
		local sure = Kit.confirm({
			title = "BUY THIS?",
			text = `{Goods.name(card.item)} for {Text.number(card.price)} Gold. {meaning.text} You keep {left} Gold.`,
			yes = "BUY IT",
			icon = "GOLD",
		})
		if not sure then
			return
		end
	end
	local result = Act.run(button, "Auction.buy", { listingId = card.id })
	if result.ok and result.data.pending then
		Kit.toast("Almost there! My Stalls shows when it is yours.", "info")
	elseif result.ok then
		celebrate(result.data)
	end
	onDone()
end

-- `onDone` runs after a purchase was tried: the list may have changed.
function Offer.draw(parent: Instance, card: Card, userId: number, onDone: () -> ())
	local p, item = Store.profile, card.item
	Offer.display(parent, item)
	Kit.plate(parent, {
		Name = "ItemName",
		Position = UDim2.fromOffset(-4, 160),
		text = string.upper(Goods.name(item)),
		tone = Goods.tone(item),
		width = Offer.SIZE.X - 20,
		height = 36,
		ZIndex = 6,
	})
	Kit.body(parent, Goods.kind(item), {
		Name = "Kind",
		Position = UDim2.fromOffset(12, 197),
		Size = UDim2.fromOffset(WIDE, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
	})
	if item.kind == "GEAR" then
		drawGearStats(parent, 218, item)
	else
		Kit.grades(parent, item.id, {
			Position = UDim2.fromOffset(12, 216),
			size = 24,
			labels = false,
		})
		Kit.chase(parent, item.id, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(Offer.SIZE.X - 12, 216),
			explain = true,
		})
	end
	drawMeaning(parent, 243, Goods.meaning(p, item))
	Kit.body(parent, `From {card.sellerName}`, {
		Name = "Seller",
		Position = UDim2.fromOffset(12, 316),
		Size = UDim2.fromOffset(150, 20),
		TextSize = Theme.NOTE,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
	})
	Kit.countdown(parent, {
		Name = "Left",
		endsAt = card.expiresAt,
		now = Store.now,
		doneText = "OVER",
		Position = UDim2.fromOffset(166, 316),
		Size = UDim2.fromOffset(Offer.SIZE.X - 178, 20),
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local why = Auction.canBuy(p, Store.ctx(), userId, card.sellerId, item, card.price)
	local poor = why == "NOT_ENOUGH_GOLD"
	local new = why == "TRADER_TOO_NEW"
	Kit.hero(parent, {
		Name = "Buy",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(Offer.SIZE.X - 16, 66),
		kind = if poor then "secondary" else "primary",
		icon = if why and not poor then nil else "GOLD",
		text = if why == "OWN_LISTING"
			then "YOURS"
			elseif new then "NOT YET"
			elseif why and not poor then "NOT NOW"
			else Text.number(card.price),
		textSize = Theme.HEADING,
		note = if poor
			then "Get more Gold"
			elseif new then `Play on {Text.plural(Auction.daysLeft(p), "more day")}`
			elseif why then nil
			else "Tap to buy",
		enabled = why == nil or poor,
		onDenied = function()
			Kit.toast(Text.error(why), "info")
		end,
		onPress = function(button)
			if poor then
				EarnGuide.open("GOLD")
			else
				buy(button, card, onDone)
			end
		end,
	})
end

return Offer
