--!strict
-- One product on the shelf: a live preview, its name and its price. Tapping it
-- opens the full story; nothing is bought from here.

local Kit = require("../../UI")
local Preview = require("./Preview")
local Prices = require("../../App/Prices")
local Shelf = require("./Shelf")
local Text = require("../../App/Text")

local Theme = Kit.Theme

local Card = {}

-- The price, or why there isn't one. `big` looks like the button it leads to.
local function tag(parent: Instance, card: Shelf.Card, big: boolean, props: { [string]: any })
	local text, icon, tone = "NO PRICE", nil :: string?, "raised"
	if card.owned then
		text, icon, tone = "OWNED", "CHECK", if big then "raised" else "green"
	elseif card.price then
		text, icon, tone = `{Text.number(card.price)} ROBUX`, "PRICE", if big then "green" else "raised"
	elseif Prices.state(card.skuId) == "LOADING" then
		text = "..."
	end
	props.Name = "Price"
	if not big then
		props.text, props.icon, props.tone = text, icon, tone
		Kit.pill(parent, props)
		return
	end
	props.tone = tone
	local plate = Kit.panel(parent, props)
	local row = Kit.stack(plate, {
		Size = UDim2.fromScale(1, 1),
		across = true,
		alignX = "Center",
		alignY = "Center",
		gap = 8,
	})
	local narrow = props.Size.X.Offset < 180
	if icon then
		local side = if narrow then 24 else 32
		Kit.icon(row, icon, { LayoutOrder = 1, Size = UDim2.fromOffset(side, side) })
	end
	Kit.heading(row, text, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 26),
		TextSize = if narrow then Theme.SMALL else Theme.LABEL,
		LayoutOrder = 2,
	})
end

local function extras(parent: Instance, card: Shelf.Card, y: number)
	if card.wished then
		Kit.icon(parent, "HEART", { Name = "Wished", Position = UDim2.fromOffset(12, y), ZIndex = 6 })
	end
	local word, tone = nil :: string?, "raised"
	if card.voucher then
		word, tone = "VOUCHER", "violet"
	elseif card.doubled then
		word, tone = "FIRST TIME: 2X", "green"
	elseif (card.saving or 0) > 0 then
		word, tone = `SAVE {card.saving}`, "green"
	elseif #card.needsUnits > 0 then
		word = "NEEDS UNIT"
	elseif Prices.isTest(card.skuId) then
		word = "TEST"
	end
	if word then
		Kit.pill(parent, {
			Name = "Tag",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, y),
			text = word,
			tone = tone,
			ZIndex = 6,
		})
	end
end

-- `size` decides the layout: wide cards put the picture beside the words, tall
-- ones have room for the full text.
function Card.new(
	parent: Instance,
	card: Shelf.Card,
	size: Vector2,
	onPress: () -> (),
	props: { [string]: any }?
): GuiObject
	local all: { [string]: any } = {
		Name = card.skuId,
		Size = UDim2.fromOffset(size.X, size.Y),
		kind = "quiet",
		onPress = onPress,
	}
	for key, value in props or {} do
		all[key] = value
	end
	local button = Kit.button(parent, all)
	local face = button.face
	local wide = size.X > size.Y * 1.6
	local tall = not wide and size.Y >= 300
	local inner = size.X - 16
	local view = if wide
		then Vector2.new(size.X * (if size.X < 400 then 0.38 else 0.46) // 2 * 2, size.Y - 22)
		elseif tall then Vector2.new(inner, size.Y - 206)
		else Vector2.new(inner, size.Y - 72)
	Preview.new(face, card.skuId, view, false, { Position = UDim2.fromOffset(8, 6) })
	extras(face, card, 12)

	if wide then
		local x = view.X + 22
		local room = size.X - x - 14
		Kit.heading(face, string.upper(card.name), {
			Name = "ItemName",
			Position = UDim2.fromOffset(x, 38),
			Size = UDim2.fromOffset(room, 30),
			TextSize = if #card.name > 13 then Theme.SMALL else Theme.LABEL, -- "SCARLET THUNDER"
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		Kit.body(face, card.text, {
			Position = UDim2.fromOffset(x, 70),
			Size = UDim2.fromOffset(room, size.Y - 146),
			TextSize = Theme.NOTE,
			TextYAlignment = Enum.TextYAlignment.Top,
			fit = true,
		})
		tag(face, card, true, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, x, 1, -10),
			Size = UDim2.fromOffset(room, 44),
		})
		return button.root
	end

	local y = view.Y + (if tall then 12 else 8)
	Kit.heading(face, string.upper(card.name), {
		Name = "ItemName",
		Position = UDim2.fromOffset(12, y),
		Size = UDim2.fromOffset(size.X - 24, if tall then 34 else 22),
		TextSize = if tall then Theme.HEADING else Theme.LABEL,
		fit = true,
	})
	if tall then
		local freeWay = Shelf.freeWay(card)
		Kit.body(face, if freeWay then `{card.text} {freeWay}` else card.text, {
			Position = UDim2.fromOffset(18, y + 40),
			Size = UDim2.fromOffset(size.X - 36, 86),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			fit = true,
		})
	end
	tag(face, card, tall, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if tall then -10 else -2),
		Size = if tall then UDim2.fromOffset(260, 48) else nil,
	})
	return button.root
end

return Card
