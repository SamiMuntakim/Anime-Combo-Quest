--!strict
-- Everything about one product, before Roblox's own prompt: a big preview to
-- play with, exactly what you get, any free way to get it, and the price.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Bought = require("./Bought")
local Buy = require("./Buy")
local Contents = require("./Contents")
local Equip = require("./Equip")
local Gift = require("./Gift")
local Kit = require("../../UI")
local Preview = require("./Preview")
local Prices = require("../../App/Prices")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Shelf = require("./Shelf")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Products = require(ReplicatedStorage.Shared.Data.Products)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Detail = {}

local VIEW = Vector2.new(384, 400)
local LEFT = VIEW.X + 22

local VOUCHER: { [string]: string } =
	{ RECOLOR = "recolour voucher", EDITION = "edition voucher", SHOWPIECE = "showpiece voucher" }

local function helperWins(): number
	local left = 0
	for _, helper in Store.profile.commerce.xpHelper do
		left += helper.winsLeft
	end
	return left
end

type Note = { icon: string, text: string }

local function unitNames(unitIds: { string }): string
	local names = {}
	for _, unitId in unitIds do
		table.insert(names, Units.byId[unitId].name)
	end
	return table.concat(names, " and ")
end

-- What Paid Gems are good for, in 10x summons.
local function paidSummons(amount: number): string
	local ten = Economy.PAID_PULL_COST * 10
	local times, left = amount // ten, amount % ten
	local only = `Paid Gems can only be used for the paid summon: {ten} for 10 units.`
	if times == 0 then
		return only
	end
	return `{only} Enough for {Text.plural(times, "paid summon")}{if left > 0 then `, with {left} left over` else ""}.`
end

-- Honest small print, most important first.
local function notes(card: Shelf.Card): { Note }
	local out: { Note } = {}
	local function add(icon: string, text: string)
		table.insert(out, { icon = icon, text = text })
	end
	if #card.needsUnits > 0 then
		add("LOCK", `You need {unitNames(card.needsUnits)} first.`)
	elseif card.err and not card.owned then
		add("INFO", Text.error(card.err))
	end
	if #card.waits > 0 then
		add("TEAM", `The skin is for {unitNames(card.waits)}. It waits until that unit joins you.`)
	end
	if card.owned then
		return out
	end
	local resources: { [string]: number } = card.grants.resources or {}
	if card.doubled then
		local later = Products.byId[card.skuId].grants.resources :: { [string]: number }
		add("PLUS", `Twice as many, only this first time. After that this pack gives {Text.number(later.PAID_GEMS)}.`)
	end
	if resources.PAID_GEMS then
		add("SUMMON", paidSummons(resources.PAID_GEMS))
	end
	for id, amount in card.owed or {} do
		add(
			"INFO",
			`{Text.number(math.min(amount, resources[id]))} of the {Text.resource(id)} go toward a purchase that was refunded.`
		)
	end
	local freeWay = Shelf.freeWay(card)
	if freeWay then
		add("POINTS", `{freeWay} You have {Text.number(Store.profile.wallet.SUMMON_POINTS)}.`)
	end
	if card.saving and card.price then
		add(
			"PRICE",
			`One by one these cost {Text.number(card.price + card.saving)} Robux. The set saves you {card.saving}.`
		)
	end
	if card.grants.revives then
		add(
			"HEART",
			`You have {Store.profile.commerce.revives} right now. Starting again from a checkpoint is always free.`
		)
	elseif card.grants.helperWins and card.category == "HELPER" then
		local left = helperWins()
		add(
			"XP",
			if left > 0 then `You have {Text.plural(left, "win")} with double XP left.` else "Losing never uses one up."
		)
	end
	if not card.price then
		local state = Prices.state(card.skuId)
		if state == "FAILED" then
			add("INFO", "We couldn't get the price, so you can't buy this right now.")
		elseif state == "OFF_SALE" then
			add("INFO", "This isn't for sale right now.")
		end
	end
	return out
end

local function heart(parent: Instance, card: Shelf.Card)
	local cosmeticId = card.cosmeticId
	if card.owned or not cosmeticId or Products.byCosmetic[cosmeticId] == nil then
		return
	elseif Products.byCosmetic[cosmeticId].skuId ~= card.skuId then
		return
	end
	Kit.iconButton(parent, "HEART", {
		Name = "Wish",
		Position = UDim2.fromOffset(8, 8),
		tone = if card.wished then "pink" else "quiet",
		ZIndex = 8,
		onPress = function(button)
			Act.run(button, "Store.wishlist", { cosmeticId = cosmeticId, on = not card.wished }, {
				good = if card.wished then "Off your wishlist." else "On your wishlist!",
			})
		end,
	})
end

local function useVoucher(button: Kit.Button, card: Shelf.Card, close: () -> ())
	local sure = Kit.confirm({
		title = "USE A VOUCHER?",
		text = `Trade one {VOUCHER[card.voucher :: string]} for {card.name}. It costs no Robux.`,
		yes = "TRADE IT",
		icon = "STAR",
	})
	if sure and Act.run(button, "Store.useVoucher", { cosmeticId = card.cosmeticId }).ok then
		close()
		Bought.show(card.skuId)
	end
end

-- The row at the bottom: always one main button, and it is always true.
local function actions(parent: Frame, card: Shelf.Card, placement: string, close: () -> ())
	local width = parent.Size.X.Offset
	local cosmetics = Products.byId[card.skuId].grants.cosmetics
	local gift = if card.giftSkuId then 118 else 0
	local main = {
		Name = "Buy",
		Position = UDim2.fromOffset(0, 60),
		Size = UDim2.fromOffset(width - gift, 60),
		textSize = Theme.HEADING,
	} :: { [string]: any }

	if card.giftSkuId then
		Kit.button(parent, {
			Name = "Gift",
			Position = UDim2.fromOffset(width - gift + 10, 60),
			Size = UDim2.fromOffset(gift - 10, 60),
			text = "GIFT",
			icon = "GIFT",
			textSize = Theme.SMALL,
			onPress = function()
				Gift.open(card)
			end,
		})
	end
	if card.owned then
		local state = if cosmetics then Equip.state(cosmetics) else "NONE"
		if state == "NONE" then
			main.owned = true
			Kit.priceButton(parent, main)
			return
		end
		main.Name = "Equip"
		main.text = if state == "ON" then "TAKE IT OFF" else "PUT IT ON"
		main.kind = if state == "ON" then "quiet" else "primary"
		main.onPress = function(button)
			Equip.set(button, cosmetics :: { string }, state == "OFF")
		end
		Kit.focus(Kit.button(parent, main).root)
		return
	end
	if card.voucher then
		Kit.button(parent, {
			Name = "Voucher",
			Size = UDim2.fromOffset(width, 50),
			text = "USE A VOUCHER",
			icon = "STAR",
			tone = "violet",
			onPress = function(button)
				useVoucher(button, card, close)
			end,
		})
	end
	if #card.needsUnits > 0 and Screens.canOpen("Summon") then
		main.Name = "GoSummon"
		main.text = "GO TO SUMMON"
		main.kind = "primary"
		main.onPress = function()
			Router.open("Summon")
		end
		Kit.button(parent, main)
		return
	end
	local state = Prices.state(card.skuId)
	if not card.price and state ~= "LOADING" then
		main.Name = "Retry"
		main.text = "TRY AGAIN"
		main.kind = "secondary"
		main.onPress = function()
			Prices.load({ card.skuId })
			Kit.toast("Asking for the price again...", "info")
		end
		Kit.button(parent, main)
		return
	end
	main.price = card.price
	main.onPress = function(button)
		Buy.start(button, card.skuId, placement)
	end
	local buy = Kit.priceButton(parent, main)
	if card.err then
		buy:setEnabled(false)
	else
		Kit.focus(buy.root)
	end
end

local function draw(side: Frame, card: Shelf.Card, placement: string, close: () -> ())
	local width = side.Size.X.Offset
	local lines = Contents.list(card.grants)
	-- A bundle's text is only its list as a sentence, so the list replaces it.
	local listed = Products.byId[card.skuId].once
	local tall = if listed then 28 elseif #lines > 1 then 64 else 92
	Kit.body(side, if listed then "One for each player. Everything in it is yours to keep:" else card.text, {
		Name = "Text",
		Size = UDim2.fromOffset(width, tall),
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
	local y = tall + 6
	if #lines > 1 then
		y += Contents.draw(side, lines, y, width) + 6
	end
	for i, note in notes(card) do
		local row = Kit.panel(side, {
			Name = "Note" .. i,
			tone = "raised",
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(width, 46),
		})
		Kit.icon(row, note.icon, { Position = UDim2.fromOffset(8, 7) })
		Kit.body(row, note.text, {
			Position = UDim2.fromOffset(48, 2),
			Size = UDim2.new(1, -58, 1, -4),
			TextSize = Theme.NOTE,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		y += 52
	end
	local foot = Kit.group(side, {
		Name = "Actions",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(width, 120),
	})
	actions(foot, card, placement, close)
end

-- `placement` is where the player came from, for analytics.
function Detail.open(skuId: string, placement: string)
	local first = Shelf.card(skuId)
	if not first then
		return
	end
	local tone = Preview.tone(Products.byId[skuId])
	local window = Kit.window({ title = string.upper(first.name), tone = tone, size = Vector2.new(864, 484) })
	local body = window.body
	local view = Preview.new(body, skuId, VIEW, true, { Position = UDim2.fromOffset(0, 0) })
	if Prices.isTest(skuId) then
		Kit.pill(view, {
			Name = "Test",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 10),
			text = "TEST: NO ROBUX",
			ZIndex = 8,
		})
	end
	local side: Frame? = nil
	local top: Frame? = nil
	local function refresh()
		local card = Shelf.card(skuId)
		if not card then
			window.close() -- a set that was just bought, or a season that ended
			return
		end
		for _, old in { side, top } do
			old:Destroy()
		end
		local room = Vector2.new(window.size.X - LEFT, window.size.Y)
		local made = Kit.group(body, {
			Name = "Side",
			Position = UDim2.fromOffset(LEFT, 0),
			Size = UDim2.fromOffset(room.X, room.Y),
		})
		local over = Kit.group(view, { Name = "Over", Size = UDim2.fromScale(1, 1), ZIndex = 8 })
		side, top = made, over
		draw(made, card, placement, window.close)
		heart(over, card)
	end
	refresh()
	window.scope:add(Prices.changed:connect(refresh))
	window.scope:add(Store.on({ "commerce", "session", "cosmetics", "roster", "equipped", "wallet" }, refresh))
end

return Detail
