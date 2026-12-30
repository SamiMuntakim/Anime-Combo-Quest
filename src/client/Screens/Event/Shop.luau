--!strict
-- An event's shop: everything it ever sells, at fixed token prices, with the
-- chosen thing shown for real on the left.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local CosmeticView = require("../../UI/CosmeticView")
local Kit = require("../../UI")
local Lead = require("../../App/Lead")
local PetText = require("../../Battle/PetText")
local Text = require("../../App/Text")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Events = require(ReplicatedStorage.Shared.Meta.Domains.Events)

local Theme = Kit.Theme

local EventShop = {}

local VIEW = Vector2.new(340, 396)
local CARD = Vector2.new(134, 192)

local function price(parent: Instance, cost: number, bright: boolean, at: UDim2)
	local row = Kit.stack(parent, {
		Name = "Price",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = at,
		Size = UDim2.new(1, 0, 0, 26),
		across = true,
		alignX = "Center",
		alignY = "Center",
		gap = 4,
	})
	Kit.icon(row, "EVENT_TOKENS", { Size = UDim2.fromOffset(24, 24), LayoutOrder = 1 })
	Kit.heading(row, Text.number(cost), {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 26),
		TextColor3 = if bright then Theme.TEXT else Theme.MUTED,
		LayoutOrder = 2,
	})
end

local function drawCard(parent: Frame, entry: Events.ShopView, on: boolean, headliner: boolean, onChoose: () -> ())
	local item = entry.item
	local card = Kit.button(parent, {
		Name = "Item_" .. item.id,
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		tone = if on then "teal" elseif headliner then "violet" else "quiet",
		onPress = onChoose,
	})
	local reward = Kit.rewardEntries(item.reward)[1]
	Kit.rewardTile(card.face, {
		entry = reward,
		done = entry.left == 0 or nil,
		dim = entry.left == 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
	})
	Kit.body(card.face, item.name, {
		Name = "ItemName",
		Position = UDim2.fromOffset(6, 104),
		Size = UDim2.new(1, -12, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if entry.left > 0 then
		price(card.face, item.cost, on or entry.affordable, UDim2.new(0.5, 0, 0, 130))
	end
	Kit.heading(
		card.face,
		if entry.left > 0 then `{entry.left} LEFT` elseif item.stock == 1 then "YOURS" else "GOT ALL",
		{
			Name = "Left",
			Position = UDim2.fromOffset(6, if entry.left > 0 then 158 else 142),
			Size = UDim2.new(1, -12, 0, 20),
			TextSize = Theme.SMALL,
			TextColor3 = if entry.left > 0 then Theme.tone("quiet").shine else Theme.GOOD,
		}
	)
end

local function drawView(parent: Frame, view: Events.View, entry: Events.ShopView)
	local item = entry.item
	local cosmeticId = (item.reward.cosmetics or {})[1]
	local def = if cosmeticId then Cosmetics.byId[cosmeticId] else nil
	local petId = (item.reward.pets or {})[1]
	-- Something to look at stands right in the festival; the words sit below.
	if def then
		local unitId, skin = Lead.get()
		if def.kind ~= "SKIN" then
			-- Glows and ribbons need something dark behind them.
			Kit.panel(parent, {
				Name = "Backing",
				Position = UDim2.fromOffset(24, 0),
				Size = UDim2.fromOffset(VIEW.X, 230),
			})
		end
		CosmeticView.new(parent, {
			cosmeticId = def.id,
			unitId = unitId,
			skin = skin,
			Position = UDim2.fromOffset(24, 0),
			Size = UDim2.fromOffset(VIEW.X, 232),
		})
	elseif petId then
		Kit.pet(parent, { petId = petId, scale = 2.5, Position = UDim2.fromOffset(24 + VIEW.X / 2, 212) })
	else
		local reward = Kit.rewardEntries(item.reward)[1]
		local pile = Kit.icon(parent, reward.id, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(24 + VIEW.X / 2, 110),
			Size = UDim2.fromOffset(128, 128),
		})
		Kit.Motion.pop(pile, 0.7)
		Kit.heading(parent, `x{Text.number(reward.amount)}`, {
			Name = "Each",
			Position = UDim2.fromOffset(24, 180),
			Size = UDim2.fromOffset(VIEW.X, 36),
			TextSize = Theme.HEADING,
			outline = 3,
		})
	end
	local card = Kit.panel(parent, {
		Name = "Buying",
		Position = UDim2.fromOffset(24, 236),
		Size = UDim2.fromOffset(VIEW.X, VIEW.Y - 236),
		ZIndex = 5,
	})
	Kit.heading(card, item.name, {
		Name = "Title",
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -32, 0, 26),
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local text = if def
		then def.text
		elseif petId then `A pet for your whole team: {table.concat(PetText.team(petId, 1), ", ")}.`
		else `{Text.number(Kit.rewardEntries(item.reward)[1].amount)} {Kit.rewardEntries(item.reward)[1].name} in each pack.`
	Kit.explained(card, text, {
		Name = "Text",
		Position = UDim2.fromOffset(16, 38),
		Size = UDim2.new(1, -32, 0, 44),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
	if entry.left == 0 then
		Kit.icon(card, "CHECK", { Position = UDim2.new(0, 16, 1, -60), Size = UDim2.fromOffset(48, 48) })
		Kit.heading(card, if def then "IT'S YOURS!" else "YOU GOT THEM ALL!", {
			Name = "Owned",
			Position = UDim2.new(0, 72, 1, -60),
			Size = UDim2.new(1, -88, 0, 48),
			TextColor3 = Theme.GOOD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		return
	end

	local most = math.clamp(view.tokens // item.cost, 1, entry.left)
	local count = 1
	local many = entry.left > 1
	local buy: Kit.Button
	local label: TextLabel? = nil
	local function set(to: number)
		count = math.clamp(to, 1, most)
		if label then
			label.Text = tostring(count)
		end
		buy:setText(Text.number(item.cost * count))
	end
	if many then
		Kit.iconButton(card, "MINUS", {
			Name = "Less",
			Position = UDim2.new(0, 14, 1, -62),
			Size = UDim2.fromOffset(44, 48),
			iconSize = 24,
			onPress = function()
				set(count - 1)
			end,
		})
		label = Kit.heading(card, "1", {
			Name = "Count",
			Position = UDim2.new(0, 58, 1, -62),
			Size = UDim2.fromOffset(46, 44),
		})
		Kit.iconButton(card, "PLUS", {
			Name = "More",
			Position = UDim2.new(0, 104, 1, -62),
			Size = UDim2.fromOffset(44, 48),
			iconSize = 24,
			onPress = function()
				set(count + 1)
			end,
		})
	end
	local short = item.cost - view.tokens
	buy = Kit.button(card, {
		Name = "Buy",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 1, -64),
		Size = UDim2.fromOffset(if many then 164 else VIEW.X - 28, 52),
		text = if entry.affordable then Text.number(item.cost) else `{Text.number(short)} MORE`,
		icon = "EVENT_TOKENS",
		kind = "primary",
		enabled = entry.affordable,
		onPress = function(button)
			Act.claim(button, "Events.buy", { itemId = item.id, count = count }, "ENJOY!")
		end,
		onDenied = function()
			Kit.toast(`{Text.number(short)} more tokens and it's yours!`, "info")
		end,
	})
	buy.root:SetAttribute("Item", item.id)
end

-- The shop entry with this id, else the headliner.
function EventShop.find(view: Events.View, itemId: string?): Events.ShopView
	local headliner = view.shop[1]
	for _, entry in view.shop do
		if entry.item.id == itemId then
			return entry
		elseif entry.item.id == view.headliner then
			headliner = entry
		end
	end
	return headliner
end

function EventShop.draw(parent: Frame, view: Events.View, itemId: string?, onChoose: (string) -> ())
	local chosen = EventShop.find(view, itemId)
	drawView(parent, view, chosen)
	for i, entry in view.shop do
		local spot = Kit.group(parent, {
			Name = "Spot" .. i,
			Position = UDim2.fromOffset(382 + (i - 1) % 4 * (CARD.X + 6), (i - 1) // 4 * (CARD.Y + 8)),
			Size = UDim2.fromOffset(CARD.X, CARD.Y),
		})
		drawCard(spot, entry, entry == chosen, entry.item.id == view.headliner, function()
			onChoose(entry.item.id)
		end)
	end
end

return EventShop
