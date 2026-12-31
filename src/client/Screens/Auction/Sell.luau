--!strict
-- Putting something up for sale: pick it, pick a price, and see all of the
-- maths before saying yes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Goods = require("./Goods")
local Kit = require("../../UI")
local Net = require("../../App/Net")
local Router = require("../../App/Router")
local Stall = require("./Stall")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Auction = require(ReplicatedStorage.Shared.Meta.Domains.Auction)
local Data = require(ReplicatedStorage.Shared.Data.Auction)
local State = require(ReplicatedStorage.Shared.Meta.State.Auction)

type Item = State.Item

local Theme = Kit.Theme

local Sell = {}

export type View = { draw: () -> () }

local TOP = 54
local LEFT, WIDE = 20, 516
local CARD = Vector2.new(400, 414)

local function count(t: { [string]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- "What it costs you" and "what you get", line by line.
local function drawSums(parent: Instance, y: number, price: number)
	local fee, payout = Data.fee(price), Data.payout(price)
	local rows = {
		{ name = "The buyer pays", gold = Text.number(price), color = Theme.TEXT },
		{ name = `Market tax, {Data.TAX}%`, gold = `-{Text.number(price - payout)}`, color = Theme.BAD },
	}
	for i, row in rows do
		Kit.body(parent, row.name, {
			Position = UDim2.fromOffset(16, y + (i - 1) * 22),
			Size = UDim2.fromOffset(210, 22),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
		})
		Kit.heading(parent, row.gold, {
			Name = "Row" .. i,
			Position = UDim2.fromOffset(226, y + (i - 1) * 22),
			Size = UDim2.fromOffset(CARD.X - 242, 22),
			TextSize = Theme.SMALL,
			TextColor3 = row.color,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end
	local total = Kit.panel(parent, {
		Name = "Total",
		tone = "raised",
		Position = UDim2.fromOffset(8, y + 48),
		Size = UDim2.fromOffset(CARD.X - 16, 42),
	})
	Kit.heading(total, "YOU GET", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.fromOffset(130, 40),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.heading(total, Text.number(payout), {
		Name = "Payout",
		Position = UDim2.fromOffset(142, 0),
		Size = UDim2.new(1, -190, 1, -2),
		TextColor3 = Theme.GOOD,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	Kit.icon(total, "GOLD", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0) })
	return fee
end

-- `openSales` shows the player's stalls.
function Sell.new(root: Frame, params: { [string]: any }, openSales: () -> ()): View
	local shelf = Kit.panel(root, {
		Name = "Shelf",
		Position = UDim2.fromOffset(LEFT - 8, TOP),
		Size = UDim2.fromOffset(WIDE + 8, CARD.Y),
	})
	Stall.roof(shelf, WIDE + 16, "pink", { Position = UDim2.fromOffset(-4, -2), ZIndex = 4 })
	local panel = Kit.panel(root, {
		Name = "Price",
		Position = UDim2.fromOffset(960 - 12 - CARD.X, TOP),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
	})
	local card = Kit.group(panel, { Name = "Card", Size = UDim2.fromScale(1, 1) })
	local empty = Kit.group(shelf, {
		Name = "Nothing",
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 1, -50),
	})
	local items: { Item } = {}
	local prices: { [string]: number } = {} -- what the player set, by uid
	local usual: { [string]: number | false } = {} -- by shelf; false: asked, not known
	local draw: () -> ()
	local grid = Kit.grid(shelf, {
		Name = "Mine",
		Position = UDim2.fromOffset(2, 36),
		Size = UDim2.new(1, -8, 1, -74),
		cell = Kit.TILE_SIZE,
		gap = 8,
		columns = 5,
		render = function(parent: Instance, item: Item)
			return Goods.tile(parent, item, {
				Name = "Item_" .. item.uid,
				selected = params.uid == item.uid,
				onPress = function()
					params.uid = item.uid
					draw()
				end,
			})
		end,
	})
	Kit.body(shelf, "Legendary and Mythic copies, and gear from Infinite Waves. Not what is worn or has a heart.", {
		Name = "What",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -8),
		Size = UDim2.new(1, -28, 0, 22),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		fit = true,
	})

	local function askPrice(item: Item)
		local key = Data.shelf(item)
		if usual[key] ~= nil then
			return
		end
		usual[key] = false
		task.spawn(function()
			local result = Net.request("Auction.price", { kind = item.kind, id = item.id })
			if result.ok and result.data.percent and root.Parent then
				usual[key] = result.data.percent
				draw()
			end
		end)
	end

	local function drawCard(item: Item)
		local p = Store.profile
		local low, high = Data.range(item)
		local known = usual[Data.shelf(item)]
		local suggested = Data.suggest(item, if known then known else nil)
		local price = prices[item.uid] or suggested
		Goods.tile(card, item, { Name = "Chosen", Position = UDim2.fromOffset(12, 12) })
		Kit.heading(card, string.upper(Goods.name(item)), {
			Name = "ItemName",
			Position = UDim2.fromOffset(116, 14),
			Size = UDim2.fromOffset(CARD.X - 128, 26),
			TextColor3 = Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		Kit.body(card, Goods.kind(item), {
			Name = "Kind",
			Position = UDim2.fromOffset(116, 40),
			Size = UDim2.fromOffset(CARD.X - 128, 20),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
		})
		Kit.button(card, {
			Name = "Suggested",
			Position = UDim2.fromOffset(114, 62),
			Size = UDim2.fromOffset(CARD.X - 126, 44),
			kind = "quiet",
			icon = if price == suggested then "CHECK" else nil,
			iconSize = 20,
			text = `{if known then "USUAL" else "FAIR"} PRICE {Text.number(suggested)}`,
			textSize = Theme.SMALL,
			onPress = function()
				prices[item.uid] = nil
				draw()
			end,
		})

		local function set(to: number)
			prices[item.uid] = math.clamp(to, low, high)
			draw()
		end
		local nudge = math.max(1, Data.worth(item) // 100)
		Kit.iconButton(card, "MINUS", {
			Name = "Less",
			Position = UDim2.fromOffset(12, 116),
			enabled = price > low,
			onPress = function()
				set(price - nudge)
			end,
		})
		Goods.price(card, price, {
			Name = "Asking",
			Position = UDim2.fromOffset(68, 118),
			Size = UDim2.fromOffset(CARD.X - 136, 42),
			textSize = Theme.HEADING,
		})
		Kit.iconButton(card, "PLUS", {
			Name = "More",
			Position = UDim2.fromOffset(CARD.X - 60, 116),
			enabled = price < high,
			onPress = function()
				set(price + nudge)
			end,
		})
		Kit.slider(card, {
			Name = "Slide",
			Position = UDim2.fromOffset(14, 172),
			Size = UDim2.fromOffset(CARD.X - 28, 40),
			value = (price - low) / (high - low),
			steps = 50,
			onDone = function(value: number)
				set(low + math.round((high - low) * value))
			end,
		})
		local fee = drawSums(card, 222, price)
		local full = count(p.auction.escrow) >= Data.MAX_LISTINGS
		local poor = p.wallet.GOLD < fee
		Kit.hero(card, {
			Name = "List",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.fromOffset(CARD.X - 16, 78),
			kind = if full then "secondary" else "primary",
			enabled = full or not poor,
			text = if full then "STALLS FULL" else "SELL IT",
			textSize = Theme.HEADING,
			note = if full
				then "See your stalls"
				else `Listing fee: {Text.number(fee)} Gold now, for {Data.HOURS} hours`,
			onDenied = function()
				Kit.toast(Text.error("NOT_ENOUGH_GOLD"), "info")
			end,
			onPress = function(button)
				if full then
					openSales()
					return
				end
				local result = Act.run(button, "Auction.sell", { uid = item.uid, price = price })
				if result.ok then
					Kit.Sound.confirm()
					Kit.toast(
						if result.data.live
							then `{Goods.name(item)} is in the market!`
							else "Your stall is being set up. It opens in a moment.",
						"good"
					)
					openSales()
				end
			end,
		})
	end

	function draw()
		local p, ctx = Store.profile, Store.ctx()
		items = Auction.sellable(p, ctx)
		local item: Item? = nil
		for _, other in items do
			if other.uid == params.uid then
				item = other
			end
		end
		item = item or items[1]
		params.uid = if item then item.uid else nil
		grid.set(items, true)
		empty:ClearAllChildren()
		card:ClearAllChildren()
		if item then
			askPrice(item)
			drawCard(item)
			return
		end
		Kit.empty(empty, {
			icon = "CHEST",
			title = "NOTHING TO SELL YET",
			text = "Boss waves drop gear you can sell. So do extra Legendary and Mythic units after grade 5.",
			button = "GO TO WAVES",
			onPress = function()
				Router.open("Stages", { tab = "waves" })
			end,
		})
		Kit.body(card, "Pick something from your bag, set a price, and other players can buy it with Gold.", {
			Position = UDim2.fromOffset(30, 0),
			Size = UDim2.new(1, -60, 1, 0),
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	draw()
	return { draw = draw }
end

return Sell
