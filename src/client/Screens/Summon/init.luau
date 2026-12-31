--!strict
-- The summon altar. Short of Gems it shows how to earn more, never the shop. The
-- paid summon has its own tab, and only that one leads to the shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local EarnGuide = require("../App/EarnGuide")
local Kit = require("../UI")
local Router = require("../App/Router")
local Screens = require("../Screens")
local ShopLink = require("../App/ShopLink")
local Sprites = require("../Battle/Sprites")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Altar = require("@self/Altar")
local Details = require("@self/Details")
local Exchange = require("@self/Exchange")
local Lost = require("@self/Lost")
local Reveal = require("@self/Reveal")

local Banners = require(ReplicatedStorage.Shared.Data.Banners)
local Summon = require(ReplicatedStorage.Shared.Meta.Domains.Summon)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local LEFT = 256 -- width of the column beside the altar

-- Paid Gems in the shop, smallest first.
local GEM_PACKS = { "PRODUCT_GEMS_79", "PRODUCT_GEMS_199", "PRODUCT_GEMS_399", "PRODUCT_GEMS_999" }

local function openBanners(): { Banners.Banner }
	local session = Store.session
	return Banners.open(
		math.floor(Store.now()),
		session.flags,
		session.previewUnits,
		session.policy.paidRandomRestricted
	)
end

local function price(banner: Banners.Banner, count: number): number
	return banner.pullCost * count
end

local function canAfford(banner: Banners.Banner, count: number): boolean
	return Store.profile.wallet[banner.currency] >= price(banner, count)
end

local function gemPack(): string?
	for _, skuId in GEM_PACKS do
		if ShopLink.can(skuId) then
			return skuId
		end
	end
	return nil
end

-- Where to get more of what this banner costs.
local function getMore(banner: Banners.Banner)
	local pack = if banner.currency == "PAID_GEMS" then gemPack() else nil
	if pack then
		ShopLink.open(pack, "summon")
	else
		EarnGuide.open(banner.currency)
	end
end

local function seeUnit(unitId: string)
	Router.open("Units", { unitId = unitId })
end

local function canSee(): boolean
	return Screens.canOpen("Units")
end

-- Going straight to the result every time comes with a pass. Skipping one
-- summon with a tap is free.
local function alwaysSkip(): boolean
	return Store.session.passes.PASS_SKIP_SUMMON == true and Store.profile.settings.skipSummonReveal
end

-- Pays, then shows what came out. `after` runs once the server said yes.
local function pull(button: Kit.Button?, banner: Banners.Banner, count: number, after: (() -> ())?)
	if not canAfford(banner, count) then
		getMore(banner)
		return
	end
	local lost = Lost.watch()
	local result = Act.run(button, "Summon.pull", { bannerId = banner.id, count = count }, { quiet = true })
	if not result.ok then
		if result.err ~= "TIMEOUT" then
			Kit.toast(Text.error(result.err), "bad")
			return
		end
		if button and button.root.Parent then
			button:setBusy(true)
		end
		if lost() and after then
			after()
		end
		if button and button.root.Parent then
			button:setBusy(false)
		end
		return
	end
	if after then
		after()
	end
	local handle: Reveal.Handle
	handle = Reveal.play(result.data.pulls, {
		skip = alwaysSkip(),
		again = "SUMMON AGAIN",
		againNote = `{Text.number(price(banner, count))} {Text.resource(banner.currency)}`,
		againIcon = banner.currency,
		canSee = canSee,
		onSee = seeUnit,
		onAgain = function(again)
			pull(again, banner, count, handle.close)
		end,
	})
end

-- The real chances of the next pull, and what is promised: one row per rarity,
-- with a bar for the ones that have a promise.
local function chances(parent: Frame, banner: Banners.Banner): number
	local pity = Summon.pity(Store.profile, banner)
	local odds = Summon.odds(banner, pity)
	local within: { [string]: number } = {}
	for _, promise in Summon.guarantees(banner, pity) do
		within[promise.rarity] = promise.within
	end
	local panel = Kit.panel(parent, { Name = "Chances", title = "YOUR NEXT PULL" })
	local y = 38
	for i = #Theme.RARITIES, 1, -1 do
		local rarity = Theme.RARITIES[i]
		local left = within[rarity]
		if (banner.weights :: any)[rarity] <= 0 then
			continue
		end
		local row = Kit.group(panel, {
			Name = rarity,
			Position = UDim2.fromOffset(16, y),
			Size = UDim2.new(1, -32, 0, 48),
		})
		Kit.body(row, Details.rarityName(rarity), {
			Size = UDim2.new(0.6, 0, 0, 20),
			TextColor3 = Theme.tone(rarity).light,
			TextSize = Theme.NOTE,
		})
		Kit.heading(row, Details.chance((odds.rarity :: any)[rarity]), {
			Name = "Chance",
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(0.5, 0, 0, 20),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		if left then
			local total = (banner.pity :: any)[rarity]
			local better = if rarity == "MYTHIC" then rarity else `{rarity}+`
			Kit.bar(row, {
				Position = UDim2.fromOffset(0, 21),
				Size = UDim2.new(1, 0, 0, 24),
				value = total - left,
				max = total,
				tone = rarity,
				text = if left <= 1 then `{better} NOW!` else `{better} WITHIN {left}`,
			})
		end
		y += if left then 50 else 24
	end
	panel.Size = UDim2.fromOffset(LEFT, y + 8)
	return y + 8
end

local function exchangeCard(parent: Frame, y: number, open: () -> ())
	local goal = Exchange.goal()
	local card = Kit.button(parent, {
		Name = "Exchange",
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(LEFT, 96),
		kind = "quiet",
		onPress = open,
	})
	Kit.heading(card.face, "POINT SHOP", {
		Position = UDim2.fromOffset(14, 4),
		Size = UDim2.new(1, -28, 0, 20),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.GOLD,
	})
	if not goal then
		Kit.body(card.face, `{Text.plural(Store.profile.wallet.SUMMON_POINTS, "point")} for copies and supplies`, {
			Position = UDim2.fromOffset(14, 34),
			Size = UDim2.new(1, -28, 0, 24),
			fit = true,
		})
		return
	end
	local have, cost = Store.profile.wallet.SUMMON_POINTS, Exchange.cost(goal)
	Kit.portrait(card.face, goal, { Position = UDim2.fromOffset(12, 28), Size = UDim2.fromOffset(52, 52) })
	Kit.body(card.face, Units.byId[goal].name, {
		Position = UDim2.fromOffset(74, 28),
		Size = UDim2.new(1, -88, 0, 22),
		TextSize = Theme.NOTE,
		fit = true,
	})
	Kit.bar(card.face, {
		Position = UDim2.fromOffset(74, 52),
		Size = UDim2.new(1, -88, 0, 24),
		value = have,
		max = cost,
		tone = "violet",
	})
	card:setReady(have >= cost)
end

-- The buttons at the bottom: one per way to pull. The last is the biggest, and
-- the paid summon has the way to Paid Gems beside it.
local PLACES = { { x = 392, width = 262 }, { x = 636, width = 312 } }

local function pullButtons(root: Frame, current: () -> Banners.Banner): () -> ()
	local spot = Kit.group(root, { Name = "Pull", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	return function()
		spot:ClearAllChildren()
		local banner = current()
		local have, name = Store.profile.wallet[banner.currency], Text.resource(banner.currency)
		local shift = #PLACES - #banner.counts
		local most = 0 -- the biggest summon they can pay for
		for i, count in banner.counts do
			most = if canAfford(banner, count) then i else most
		end
		for i, count in banner.counts do
			local cost, place = price(banner, count), PLACES[i + shift]
			local main = i == math.max(most, 1)
			local button = Kit.hero(spot, {
				Name = "Pull" .. count,
				Position = UDim2.fromOffset(place.x, 382),
				Size = UDim2.fromOffset(place.width, 86),
				text = `SUMMON {count}`,
				textSize = Theme.HEADING,
				icon = banner.currency,
				iconSize = 48,
				note = if have >= cost
					then `{Text.number(cost)} {name}`
					else `You have {Text.number(have)} of {Text.number(cost)} {name}`,
				tone = if have < cost then "quiet" elseif main then "gold" else "blue",
				onPress = function(pressed)
					pull(pressed, banner, count)
				end,
			})
			if main and have >= cost then
				Kit.focus(button.root)
			end
		end
		if banner.currency == "PAID_GEMS" and gemPack() then
			Kit.hero(spot, {
				Name = "GetPaidGems",
				Position = UDim2.fromOffset(PLACES[1].x, 382),
				Size = UDim2.fromOffset(PLACES[1].width, 86),
				text = "GET PAID GEMS",
				textSize = Theme.LABEL,
				icon = "SHOP",
				iconSize = 40,
				tone = if most > 0 then "blue" else "gold",
				onPress = function()
					getMore(banner)
				end,
			})
		end
	end
end

return {
	title = "SUMMON",
	tone = "pink",
	backdrop = "ALTAR",
	wallet = { "SUMMON_POINTS", "FREE_GEMS" },
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "Summon", Size = UDim2.fromScale(1, 1) })
		local banners = openBanners()
		local banner = banners[1]
		for _, candidate in banners do
			if candidate.id == ctx.params.banner then
				banner = candidate
			end
		end

		local column = Kit.group(root, {
			Name = "Side",
			Position = UDim2.fromOffset(12, if #banners > 1 then 60 else 8),
			Size = UDim2.fromOffset(LEFT, 400),
			ZIndex = 4,
		})
		local altar: Frame? = nil
		local corner = Kit.group(root, { Name = "Corner", Size = UDim2.fromScale(1, 1), ZIndex = 6 })

		local drawSide: () -> ()
		local function openExchange()
			Exchange.open(function(unitId)
				Reveal.play({ { unitId = unitId, rarity = Units.byId[unitId].rarity, new = true } }, {
					skip = alwaysSkip(),
					canSee = canSee,
					onSee = seeUnit,
				})
			end, drawSide)
		end
		function drawSide()
			column:ClearAllChildren()
			local y = chances(column, banner) + 8
			if banner.points > 0 then
				exchangeCard(column, y, openExchange)
				y += 96 + 8
			else
				local note = Kit.panel(column, {
					Name = "PaidNote",
					title = "EPIC OR BETTER",
					Position = UDim2.fromOffset(0, y),
					Size = UDim2.fromOffset(LEFT, 96),
				})
				Kit.body(note, "Always ten at once and no Rares. It gives no Summon Points.", {
					Position = UDim2.fromOffset(12, 36),
					Size = UDim2.new(1, -24, 0, 48),
					TextSize = Theme.NOTE,
				})
				y += 96 + 8
			end
			Kit.button(column, {
				Name = "Details",
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.fromOffset(LEFT, 48),
				text = "ODDS AND RULES",
				textSize = Theme.LABEL,
				icon = "INFO",
				kind = "secondary",
				onPress = function()
					Details.open(banner)
				end,
			})
		end

		-- Top right: when the banner changes, or how many Paid Gems you have.
		local function drawCorner()
			corner:ClearAllChildren()
			if banner.endsAt then
				Kit.countdown(corner, {
					Name = "Ends",
					Position = UDim2.fromOffset(700, 14),
					Size = UDim2.fromOffset(248, 24),
					TextXAlignment = Enum.TextXAlignment.Right,
					endsAt = banner.endsAt,
					now = Store.now,
					prefix = "Changes in ",
					doneText = "Changing now",
				})
			elseif banner.currency == "PAID_GEMS" then
				Kit.currencies(corner, {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.fromOffset(948, 6),
					resources = { banner.currency },
					onPlus = function()
						getMore(banner)
					end,
				}).set(Store.profile.wallet)
			end
		end

		local function showBanner()
			ctx.params.banner = banner.id
			if altar then
				altar:Destroy()
			end
			altar = Altar.new(root, banner, UDim2.fromOffset(274, 0))
			drawCorner()
		end
		showBanner()
		local drawPull = pullButtons(root, function()
			return banner
		end)
		if #banners > 1 then
			local tabs = {}
			for _, item in banners do
				local paid = item.currency == "PAID_GEMS"
				local name = if item.featured
					then Units.byId[item.featured].name
					elseif paid then "Paid 10x"
					else "All heroes"
				table.insert(tabs, {
					id = item.id,
					text = string.upper(name),
					icon = if paid then item.currency else nil,
				})
			end
			Kit.tabs(root, {
				Position = UDim2.fromOffset(12, 6),
				tabs = tabs,
				selected = banner.id,
				tabWidth = if #tabs > 2 then 200 else 216,
				ZIndex = 6,
				onSelect = function(id)
					for _, item in banners do
						if item.id == id then
							banner = item
						end
					end
					showBanner()
					drawSide()
					drawPull()
				end,
			})
		end
		ctx.scope:add(Store.watch({ "wallet", "pity", "roster" }, function()
			drawCorner()
			drawSide()
			drawPull()
		end))
		return {
			root = root,
			destroy = function()
				root:Destroy()
				Sprites.releaseExtras()
			end,
		}
	end,
} :: Screens.Screen
