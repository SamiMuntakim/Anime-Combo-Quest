--!strict
-- The market: everything other players sell, twelve at a time.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Filters = require("./Filters")
local Goods = require("./Goods")
local Kit = require("../../UI")
local Net = require("../../App/Net")
local Offer = require("./Offer")
local Stall = require("./Stall")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Auction = require(ReplicatedStorage.Shared.Meta.Domains.Auction)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

type Card = Protocol.MarketCard

local Theme = Kit.Theme

local Browse = {}

export type View = { draw: () -> () } -- again, after something the player has changed

local LEFT, WIDE = 20, 620
local TOP = 102
local CARD = Vector2.new(146, 86)
local GAP = 7
local COLUMNS = 4

-- One thing on the counter: its picture, what matters about it, its price.
local function drawCard(parent: Instance, card: Card, index: number, selected: boolean, onPress: () -> ())
	local item, p = card.item, Store.profile
	local mine = card.sellerId == (Players.LocalPlayer :: Player).UserId
	local column, row = (index - 1) % COLUMNS, (index - 1) // COLUMNS
	local root = Goods.box(parent, Goods.tone(item), {
		Name = "Card" .. index,
		Position = UDim2.fromOffset(column * (CARD.X + GAP), row * (CARD.Y + GAP)),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		selected = selected,
		onPress = onPress,
	})
	Goods.picture(root, item, if item.kind == "COPY" then 54 else 48, { Position = UDim2.fromOffset(36, 31) })
	local first, second, good = "", "", false
	if item.kind == "COPY" then
		local outcome = Auction.outcome(p, item)
		first = if outcome.kind == "NEW" then "NEW!" elseif outcome.grade then "GRADE" else "SPARE"
		second = if outcome.grade then tostring(outcome.grade) else ""
		good = outcome.kind ~= "COPY"
	else
		local lines = Goods.stats(item)
		first, second = lines[1].name, `+{item.level or 0}`
	end
	if mine then
		first, second, good = "YOURS", "", false
	end
	Kit.heading(root, first, {
		Name = "First",
		Position = UDim2.fromOffset(68, if second == "" then 20 else 9),
		Size = UDim2.fromOffset(70, 20),
		TextSize = Theme.SMALL,
		TextColor3 = if good then Theme.GOOD else Theme.TEXT,
		fit = true,
	})
	if second ~= "" then
		Kit.heading(root, second, {
			Name = "Second",
			Position = UDim2.fromOffset(68, 29),
			Size = UDim2.fromOffset(70, 24),
			TextColor3 = if good then Theme.GOOD else Theme.TEXT,
		})
	end
	Goods.price(root, card.price, {
		Position = UDim2.new(0, 4, 1, -30),
		Size = UDim2.new(1, -8, 0, 26),
		color = if p.wallet.GOLD < card.price and not mine then Theme.BAD else nil,
	})
end

function Browse.new(root: Frame, scope: Kit.Scope, params: { [string]: any }): View
	local userId = (Players.LocalPlayer :: Player).UserId
	local filters = Kit.group(root, {
		Name = "Filters",
		Position = UDim2.fromOffset(LEFT, 52),
		Size = UDim2.fromOffset(WIDE, 46),
	})
	local sort = Kit.group(root, {
		Name = "SortBy",
		Position = UDim2.fromOffset(960 - 12 - Offer.SIZE.X, 2),
		Size = UDim2.fromOffset(Offer.SIZE.X, 46),
	})
	local shelf = Kit.panel(root, {
		Name = "Shelf",
		Position = UDim2.fromOffset(LEFT - 8, TOP),
		Size = UDim2.fromOffset(WIDE + 8, 366),
	})
	Stall.roof(shelf, WIDE + 16, "teal", { Position = UDim2.fromOffset(-4, -2), ZIndex = 4 })
	local cards = Kit.group(shelf, {
		Name = "Cards",
		Position = UDim2.fromOffset(9, 36),
		Size = UDim2.fromOffset(WIDE - 8, 3 * (CARD.Y + GAP)),
	})
	local pager = Kit.group(shelf, {
		Name = "Pager",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 9, 1, -4),
		Size = UDim2.fromOffset(WIDE - 8, 0),
		ZIndex = 5,
	})
	local offerCard = Kit.panel(root, {
		Name = "OfferCard",
		Position = UDim2.fromOffset(960 - 12 - Offer.SIZE.X, TOP - 48),
		Size = UDim2.fromOffset(Offer.SIZE.X, Offer.SIZE.Y),
	})
	local offer = Kit.group(offerCard, { Name = "Offer", Size = UDim2.fromScale(1, 1) })
	local page: Protocol.MarketPage? = nil
	local chosen: string? = nil
	local asked = 0
	local load: () -> ()

	local function drawPager(shown: Protocol.MarketPage)
		pager:ClearAllChildren()
		if shown.pages <= 1 then
			return
		end
		local function step(name: string, icon: string, x: number, to: number)
			Kit.iconButton(pager, icon, {
				Name = name,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, x, 1, 0),
				Size = UDim2.fromOffset(64, 40),
				iconSize = 24,
				enabled = to >= 1 and to <= shown.pages,
				onPress = function()
					params.page = to
					load()
				end,
			})
		end
		step("Before", "ARROW_LEFT", -90, shown.page - 1)
		step("After", "ARROW_RIGHT", 90, shown.page + 1)
		Kit.heading(pager, `{shown.page}/{shown.pages}`, {
			Name = "Page",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(100, 40),
			TextSize = Theme.SMALL,
		})
	end

	local function draw()
		local function change()
			params.page = nil
			load()
		end
		Filters.draw(filters, params, change)
		Filters.drawSort(sort, params, change)
		cards:ClearAllChildren()
		offer:ClearAllChildren()
		local shown = page
		if not shown then
			Kit.loading(cards, { text = "OPENING STALLS" })
			return
		end
		drawPager(shown)
		if #shown.cards == 0 then
			local narrow = Filters.isSet(params)
			Offer.blank(offer)
			Kit.empty(cards, {
				icon = "AUCTION",
				title = if narrow then "NOTHING LIKE THAT" else "THE STALLS ARE EMPTY",
				text = if narrow
					then "Nobody sells one right now. Try something else."
					else "Be the first to sell something!",
				button = if narrow then "SHOW ALL" else nil,
				onPress = function()
					Filters.clear(params)
					params.page = nil
					load()
				end,
			})
			return
		end
		local open = shown.cards[1]
		for _, card in shown.cards do
			if card.id == chosen then
				open = card
			end
		end
		for i, card in shown.cards do
			drawCard(cards, card, i, card == open, function()
				chosen = card.id
				draw()
			end)
		end
		Offer.draw(offer, open, userId, load)
	end

	function load()
		asked += 1
		local mine = asked
		page = nil
		draw()
		local args: any = Filters.read(params)
		args.page = params.page or 1
		task.spawn(function()
			local result = Net.request("Auction.browse", args)
			if asked ~= mine or not root.Parent then
				return -- something newer was asked for, or the screen is gone
			elseif result.ok then
				local fresh: Protocol.MarketPage = result.data
				page = fresh
				params.page = fresh.page
				draw()
			else
				cards:ClearAllChildren()
				Offer.blank(offer)
				Kit.empty(cards, {
					icon = "AUCTION",
					title = "ONE MOMENT",
					text = Text.error(result.err),
					button = "TRY AGAIN",
					onPress = load,
				})
			end
		end)
	end

	scope:add(function()
		asked += 1
	end)
	load()
	return { draw = draw }
end

return Browse
