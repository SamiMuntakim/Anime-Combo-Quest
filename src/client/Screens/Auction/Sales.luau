--!strict
-- The player's own five stalls: what is up for sale, what sold, and what has to
-- come home.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Goods = require("./Goods")
local Kit = require("../../UI")
local Stall = require("./Stall")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Auction = require(ReplicatedStorage.Shared.Meta.Domains.Auction)
local Data = require(ReplicatedStorage.Shared.Data.Auction)
local State = require(ReplicatedStorage.Shared.Meta.State.Auction)

local Theme = Kit.Theme

local Sales = {}

export type View = { draw: () -> () }

local WIDE, TALL, GAP = 176, 344, 8
local COUNTER_Y = 176

local function takeBack(button: Kit.Button, listingId: string, listing: State.Listing, asks: boolean)
	if asks then
		local sure = Kit.confirm({
			title = "TAKE IT BACK?",
			text = `{Goods.name(listing.item)} goes back in your bag. The listing fee stays with the market.`,
			yes = "TAKE BACK",
			icon = "AUCTION",
		})
		if not sure then
			return
		end
	end
	Act.run(button, "Auction.takeBack", { listingId = listingId }, {
		good = `{Goods.name(listing.item)} is back in your bag.`,
	})
end

local function collect(button: Kit.Button, listingId: string)
	local result = Act.run(button, "Auction.collect", { listingId = listingId })
	if result.ok then
		Kit.rewards(Kit.rewardEntries({ resources = { GOLD = result.data.gold } }), {
			title = "SOLD!",
			note = `Someone bought your {Goods.name(result.data.item)}.`,
		})
	end
end

local function drawStall(parent: Instance, index: number, listingId: string?, openSell: () -> ())
	local p = Store.profile
	local listing: State.Listing? = if listingId then p.auction.escrow[listingId] else nil
	local status = if listing then Auction.status(listing, Store.now()) else "FREE"
	local tone = if status == "SOLD" then "gold" elseif status == "SELLING" then "teal" else "violet"
	local stall = Kit.panel(parent, {
		Name = "Stall" .. index,
		tone = if listing then "raised" else "panel",
		Position = UDim2.fromOffset((index - 1) * (WIDE + GAP), 0),
		Size = UDim2.fromOffset(WIDE, TALL),
	})
	Stall.counter(stall, WIDE - 8, { Position = UDim2.fromOffset(4, COUNTER_Y), ZIndex = 2 })
	Stall.roof(stall, WIDE + 8, if listing then tone else "quiet", { Position = UDim2.fromOffset(-4, -2), ZIndex = 4 })
	local button = {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -16, 0, 50),
		textSize = Theme.SMALL,
	} :: { [string]: any }
	if not listing or not listingId then
		Kit.icon(stall, "AUCTION", {
			AnchorPoint = Vector2.new(0.5, 1),
			ImageTransparency = 0.6,
			Position = UDim2.new(0.5, 0, 0, COUNTER_Y - 8),
			Size = UDim2.fromOffset(64, 64),
		})
		Kit.heading(stall, "FREE STALL", {
			Name = "Free",
			Position = UDim2.fromOffset(8, COUNTER_Y + 52),
			Size = UDim2.new(1, -16, 0, 22),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.MUTED,
		})
		button.Name, button.kind, button.text, button.onPress = "Fill", "quiet", "SELL HERE", openSell
		Kit.button(stall, button)
		return
	end

	local item = listing.item
	Goods.tile(stall, item, {
		Name = "Item",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, COUNTER_Y + 4),
		ZIndex = 3,
	})
	Kit.heading(stall, string.upper(Goods.name(item)), {
		Name = "ItemName",
		Position = UDim2.fromOffset(8, 46),
		Size = UDim2.new(1, -16, 0, 22),
		TextSize = Theme.SMALL,
		fit = true,
	})
	Goods.price(stall, listing.price, {
		Position = UDim2.fromOffset(12, COUNTER_Y + 44),
		Size = UDim2.new(1, -24, 0, 28),
	})
	local line = {
		Name = "Status",
		Position = UDim2.fromOffset(8, COUNTER_Y + 78),
		Size = UDim2.new(1, -16, 0, 20),
		TextSize = Theme.SMALL,
	} :: { [string]: any }
	if status == "SOLD" then
		line.TextColor3 = Theme.GOOD
		Kit.heading(stall, "SOLD!", line)
		button.Name, button.kind, button.icon, button.iconSize = "Collect", "primary", "GOLD", 26
		button.text, button.ready = `+{Text.number(listing.payout)}`, true
		button.onPress = function(pressed: Kit.Button)
			collect(pressed, listingId)
		end
	elseif status == "BACK" then
		line.TextColor3 = Theme.GOLD
		Kit.heading(stall, "TIME'S UP", line)
		button.Name, button.kind, button.text, button.ready = "TakeBack", "secondary", "TAKE BACK", true
		button.onPress = function(pressed: Kit.Button)
			takeBack(pressed, listingId, listing, false)
		end
	else
		line.TextColor3 = Theme.MUTED
		if listing.state == "NEW" then
			Kit.heading(stall, "OPENING...", line)
		else
			line.endsAt, line.now = listing.expiresAt, Store.now
			Kit.countdown(stall, line)
		end
		button.Name, button.kind, button.text = "TakeBack", "quiet", "TAKE BACK"
		button.onPress = function(pressed: Kit.Button)
			takeBack(pressed, listingId, listing, true)
		end
	end
	Kit.button(stall, button)
end

function Sales.new(root: Frame, openSell: () -> ()): View
	local stalls = Kit.group(root, {
		Name = "Stalls",
		Position = UDim2.fromOffset(24, 60),
		Size = UDim2.fromOffset(5 * (WIDE + GAP) - GAP, TALL),
	})
	local below = Kit.panel(root, {
		Name = "Below",
		Position = UDim2.fromOffset(24, 416),
		Size = UDim2.fromOffset(5 * (WIDE + GAP) - GAP, 48),
	})
	local words = Kit.group(below, { Name = "Words", Size = UDim2.fromScale(1, 1) })
	local function draw()
		stalls:ClearAllChildren()
		local p = Store.profile
		local ids = Auction.listings(p, Store.now())
		for i = 1, Data.MAX_LISTINGS do
			drawStall(stalls, i, ids[i], openSell)
		end
		local order = p.auction.order
		words:ClearAllChildren()
		Kit.icon(words, if order then "CLOCK" else "INFO", { Position = UDim2.fromOffset(12, 8) })
		Kit.body(
			words,
			if order
				then `Your {Goods.name(order.item)} is on its way. If somebody was faster, your {Text.number(
					order.price
				)} Gold comes back.`
				else `A stall stays open for {Data.HOURS} hours. Sold while you were away? Your Gold waits here.`,
			{
				Name = "Note",
				Position = UDim2.fromOffset(54, 0),
				Size = UDim2.new(1, -66, 1, 0),
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			}
		)
	end
	draw()
	return { draw = draw }
end

return Sales
