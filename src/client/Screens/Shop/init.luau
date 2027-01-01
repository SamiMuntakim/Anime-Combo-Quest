--!strict
-- The shop. Everything on it comes from Store.shelf. A handful of products get a
-- showroom of big cards; more than that get five groups of sections down the side.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../UI")
local Prices = require("../App/Prices")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Card = require("@self/Card")
local Detail = require("@self/Detail")
local Gift = require("@self/Gift")
local Shelf = require("@self/Shelf")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)

local Theme = Kit.Theme

local SHOWROOM = 4 -- up to this many products need no sections
local TOP, TALL = 8, 432 -- of the cards and the side rail
local GAP = 12
local RAIL = 190

-- Down the side. A group of several sections has a button to go between them.
type Group = { id: string, icon: string, sections: { string } }
local GROUPS: { Group } = {
	{ id = "FEATURED", icon = "STAR", sections = { "FEATURED", "BUNDLES" } },
	{ id = "GEMS", icon = "PAID_GEMS", sections = { "GEMS" } },
	{ id = "SKINS", icon = "BOLT", sections = { "SKINS" } },
	{ id = "UNITS", icon = "TEAM", sections = { "UNITS" } },
	{ id = "MORE", icon = "GIFT", sections = { "VOUCHERS", "WISHLIST", "PASSES", "STYLE", "HELPERS", "SEASON" } },
}

-- Short enough for the button; the rest are called by their title.
local SHORT: { [string]: string } = {
	FEATURED = "TODAY'S SKINS",
	STYLE = "STYLE",
	VOUCHERS = "VOUCHERS",
	WISHLIST = "WISHLIST",
}

type Section = Shelf.Section

-- The shelf's sections, plus the player's own two lists.
local function withLists(sections: { Section }): { Section }
	local wished: { Shelf.Card }, payable: { Shelf.Card } = {}, {}
	for _, card in Shelf.cards(sections) do
		if card.wished then
			table.insert(wished, card)
		end
		if card.voucher then
			table.insert(payable, card)
		end
	end
	local out = table.clone(sections)
	if #payable > 0 then
		table.insert(out, { id = "VOUCHERS", title = "Pick one with a voucher", cards = payable })
	end
	if #wished > 0 then
		table.insert(out, { id = "WISHLIST", title = "Your wishlist", cards = wished })
	end
	return out
end

local function showroom(root: Frame, cards: { Shelf.Card }, open: (string) -> ())
	local rest = #cards - 1
	local wide = 462
	Card.new(root, cards[1], Vector2.new(wide, TALL), function()
		open(cards[1].skuId)
	end, {
		Position = UDim2.fromOffset(if rest == 0 then (960 - wide) / 2 else GAP, TOP),
	})
	local height = (TALL - GAP * (rest - 1)) / math.max(rest, 1) // 2 * 2
	for i = 1, rest do
		Card.new(root, cards[i + 1], Vector2.new(wide, height), function()
			open(cards[i + 1].skuId)
		end, {
			Position = UDim2.fromOffset(960 - GAP - wide, TOP + (i - 1) * (height + GAP)),
		})
	end
end

local function groupOf(sectionId: string): Group
	for _, group in GROUPS do
		if table.find(group.sections, sectionId) then
			return group
		end
	end
	error(`the shop has no group for {sectionId}`)
end

-- The sections of a group that have something in them.
local function within(group: Group, sections: { Section }): { Section }
	local out = {}
	for _, id in group.sections do
		for _, section in sections do
			if section.id == id then
				table.insert(out, section)
			end
		end
	end
	return out
end

local function rail(root: Frame, sections: { Section }, selected: Group, onSelect: (string) -> ())
	local y = TOP
	for _, group in GROUPS do
		local inside = within(group, sections)
		if #inside == 0 then
			continue
		end
		local on = group == selected
		local tab = Kit.button(root, {
			Name = "Tab" .. group.id,
			Position = UDim2.fromOffset(GAP, y),
			Size = UDim2.fromOffset(RAIL, 60),
			kind = if on then "picked" else "quiet",
			onPress = function()
				if not on then
					onSelect(inside[1].id)
				end
			end,
		})
		y += 68
		Kit.icon(tab.face, group.icon, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(32, 32),
		})
		Kit.heading(tab.face, group.id, {
			TextColor3 = Theme.inkOn(if on then "snow" else "quiet"),
			Position = UDim2.fromOffset(54, 0),
			Size = UDim2.new(1, -62, 1, 0),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
	end
end

-- `others`: every section of its group.
local function shelf(root: Frame, section: Section, others: { Section }, open: (string) -> (), onSelect: (string) -> ())
	local x = GAP + RAIL + 14
	local width = 960 - x - GAP
	if #others > 1 then
		local options = {}
		for _, other in others do
			table.insert(options, { id = other.id, text = SHORT[other.id] or string.upper(other.title) })
		end
		Kit.picker(root, {
			Name = "Section",
			Position = UDim2.fromOffset(x, TOP),
			Size = UDim2.fromOffset(if section.endsAt then 290 else 380, 42),
			title = "SHOW",
			options = options,
			selected = section.id,
			onPick = onSelect,
		})
	else
		Kit.heading(root, string.upper(section.title), {
			Name = "SectionTitle",
			Position = UDim2.fromOffset(x, TOP),
			Size = UDim2.fromOffset(380, 42),
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
	end
	if section.endsAt then
		Kit.countdown(root, {
			Name = "NextChange",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(960 - GAP, TOP + 8),
			Size = UDim2.fromOffset(420, 24),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextSize = Theme.NOTE,
			endsAt = section.endsAt,
			now = Store.now,
			prefix = "Every skin stays in Skins. New picks in ",
			doneText = "New picks are here!",
		})
	elseif section.id == "GEMS" then
		Kit.body(root, `Only for the paid summon: {Economy.PAID_PULL_COST * 10} for 10 units.`, {
			Name = "What",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(960 - GAP, TOP + 8),
			Size = UDim2.fromOffset(330, 24),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextSize = Theme.NOTE,
			fit = true,
		})
	end
	-- One or two products get room to show off, and four make a neat square.
	local columns = if #section.cards == 4 then 2 else math.min(#section.cards, 3)
	local height = if #section.cards == 4 then 200 else ({ 280, 398, 202 })[columns]
	local cell = Vector2.new((width - 14 - GAP * (columns - 1)) / columns // 2 * 2, height)
	return Kit.grid(root, {
		Name = "Cards",
		Position = UDim2.fromOffset(x, TOP + 50),
		Size = UDim2.fromOffset(width, 476 - TOP - 50),
		cell = cell,
		gap = GAP,
		columns = columns,
		items = section.cards,
		render = function(parent, card)
			return Card.new(parent, card, cell, function()
				open(card.skuId)
			end)
		end,
	})
end

return {
	title = "SHOP",
	backdrop = "MARKET",
	wallet = {},
	build = function(ctx: Screens.Ctx): Screens.Built
		local params = ctx.params
		local root = Kit.group(nil :: any, { Name = "Shop", Size = UDim2.fromScale(1, 1) })
		local content = Kit.group(root, { Name = "Content", Size = UDim2.fromScale(1, 1) })
		local grid: Kit.Grid? = nil
		local shown = "" -- the section `grid` shows
		Gift.friend = params.friend

		local function open(skuId: string)
			Detail.open(skuId, params.placement or "shop")
		end

		local draw: () -> ()
		function draw()
			local sections = Shelf.sections()
			local cards = Shelf.cards(sections)
			if #cards == 0 then
				content:ClearAllChildren()
				grid = nil
				Kit.empty(
					Kit.panel(content, {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.45),
						Size = UDim2.fromOffset(600, 260),
					}),
					{
						icon = "SHOP",
						title = "NOTHING ON THE SHELF",
						text = "The shop is empty right now. You can play the whole game without it!",
					}
				)
				return
			end
			local all = withLists(sections)
			local rich = #cards > SHOWROOM
			local current = all[1]
			for _, section in all do
				if section.id == params.tab then
					current = section
				end
			end
			-- Same cards in the same place: only their state changed.
			local old = grid
			local names = {}
			for _, section in all do
				table.insert(names, section.id)
			end
			local key = `{table.concat(names, " ")}:{current.id}:{math.min(#current.cards, 5)}`
			if rich and old and shown == key then
				old.set(current.cards, true)
				return
			end
			content:ClearAllChildren()
			grid, shown = nil, key
			if rich then
				local function go(id: string)
					params.tab = id
					draw()
				end
				local group = groupOf(current.id)
				rail(content, all, group, go)
				grid = shelf(content, current, within(group, all), open, go)
				return
			end
			showroom(content, cards, open)
			local held = Shelf.vouchers()
			Kit.body(
				content,
				if held > 0
					then `Your {Text.plural(held, "voucher")} will be waiting when there is something to pick.`
					else "You can play the whole game without buying anything.",
				{
					Name = "Promise",
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -4),
					Size = UDim2.fromOffset(700, 24),
					TextSize = Theme.NOTE,
					TextXAlignment = Enum.TextXAlignment.Center,
				}
			)
		end

		-- Something else in the game pointed here. Sets only show up once prices
		-- are known, so it may take a moment.
		local function follow()
			local skuId = params.skuId
			if not skuId then
				return
			elseif Shelf.card(skuId) then
				params.skuId = nil
				open(skuId)
			elseif not Shelf.priced(skuId) or Prices.state(skuId) ~= "LOADING" then
				params.skuId = nil
				Kit.toast(Text.error("NOT_AVAILABLE"), "info")
			end
		end

		draw()
		ctx.scope:add(Prices.changed:connect(function()
			draw()
			follow()
		end))
		ctx.scope:add(Store.on({ "commerce", "session", "cosmetics", "roster", "equipped" }, draw))
		return {
			root = root,
			onOpen = function()
				Shelf.load()
				follow()
				if Gift.friend then
					Kit.toast(`Pick something for {Gift.friend.name}, then tap its gift button.`, "info")
				end
			end,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
