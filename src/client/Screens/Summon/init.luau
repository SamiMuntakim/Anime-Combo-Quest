--!strict
-- The summon altar. Gems only, and gems are only earned: when there aren't
-- enough, this leads to the earn guide and never to the shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local EarnGuide = require("../App/EarnGuide")
local Kit = require("../UI")
local Router = require("../App/Router")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Altar = require("@self/Altar")
local Details = require("@self/Details")
local Exchange = require("@self/Exchange")
local Reveal = require("@self/Reveal")

local Banners = require(ReplicatedStorage.Shared.Data.Banners)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Summon = require(ReplicatedStorage.Shared.Meta.Domains.Summon)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local LEFT = 256 -- width of the column beside the altar

local function openBanners(): { Banners.Banner }
	return Banners.open(math.floor(Store.now()), Store.session.flags, Store.session.previewUnits)
end

local function canAfford(count: number): boolean
	return Store.profile.wallet.FREE_GEMS >= Economy.PULL_COST * count
end

local function seeUnit(unitId: string)
	Router.open("Units", { unitId = unitId })
end

local function canSee(): boolean
	return Screens.canOpen("Units")
end

-- Pays, then shows what came out. `after` runs once the server said yes.
local function pull(button: Kit.Button?, bannerId: string, count: number, after: (() -> ())?)
	if not canAfford(count) then
		EarnGuide.open("FREE_GEMS")
		return
	end
	local result = Act.run(button, "Summon.pull", { bannerId = bannerId, count = count })
	if not result.ok then
		return
	end
	if after then
		after()
	end
	local handle: Reveal.Handle
	handle = Reveal.play(result.data.pulls, {
		skip = Store.profile.settings.skipSummonReveal,
		again = "SUMMON AGAIN",
		againNote = `{Text.number(Economy.PULL_COST * count)} Gems`,
		canSee = canSee,
		onSee = seeUnit,
		onAgain = function(again)
			pull(again, bannerId, count, handle.close)
		end,
	})
end

-- "Legendary or better within 12 pulls", one line and bar per promise.
local function promises(parent: Frame, banner: Banners.Banner): number
	local pity = Summon.pity(Store.profile, banner)
	local list = Summon.guarantees(banner, pity)
	local height = 38 + #list * 60
	local panel = Kit.panel(parent, {
		Name = "Promises",
		title = "PROMISED",
		Size = UDim2.fromOffset(LEFT, height),
	})
	for i, promise in list do
		local row = Kit.group(panel, {
			Name = promise.rarity,
			Position = UDim2.fromOffset(16, 40 + (i - 1) * 60),
			Size = UDim2.new(1, -32, 0, 56),
		})
		local total = (Economy.PITY :: any)[promise.rarity]
		Kit.body(row, Details.promise(promise.rarity), {
			Size = UDim2.new(1, 0, 0, 20),
			TextColor3 = Theme.tone(promise.rarity).light,
			TextSize = Theme.NOTE,
			fit = true,
		})
		Kit.bar(row, {
			Position = UDim2.fromOffset(0, 22),
			Size = UDim2.new(1, 0, 0, 26),
			value = total - promise.within,
			max = total,
			tone = promise.rarity,
			text = if promise.within <= 1 then "NEXT PULL!" else `WITHIN {promise.within} PULLS`,
		})
	end
	return height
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
	Kit.heading(card.face, "SHARD EXCHANGE", {
		Position = UDim2.fromOffset(14, 4),
		Size = UDim2.new(1, -28, 0, 20),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.GOLD,
	})
	if not goal then
		Kit.body(card.face, "You have every unit!", {
			Position = UDim2.fromOffset(14, 34),
			Size = UDim2.new(1, -28, 0, 24),
		})
		return
	end
	local have, cost = Store.profile.wallet.AWAKEN_MAT, Exchange.cost(goal)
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

local function pullButtons(root: Frame, bannerId: () -> string): () -> ()
	local spot = Kit.group(root, { Name = "Pull", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	return function()
		spot:ClearAllChildren()
		local gems = Store.profile.wallet.FREE_GEMS
		local ten = canAfford(10)
		for _, item in
			{
				{ count = 1, x = 392, width = 262, main = not ten },
				{ count = 10, x = 636, width = 312, main = ten },
			}
		do
			local cost = Economy.PULL_COST * item.count
			local button = Kit.hero(spot, {
				Name = "Pull" .. item.count,
				Position = UDim2.fromOffset(item.x, 382),
				Size = UDim2.fromOffset(item.width, 86),
				text = `SUMMON {item.count}`,
				textSize = Theme.HEADING,
				icon = "GEMS",
				iconSize = 48,
				note = if gems >= cost
					then `{Text.number(cost)} Gems`
					else `You have {Text.number(gems)} of {Text.number(cost)} Gems`,
				tone = if gems < cost then "quiet" elseif item.main then "gold" else "blue",
				onPress = function(pressed)
					pull(pressed, bannerId(), item.count)
				end,
			})
			if item.main and gems >= cost then
				Kit.focus(button.root)
			end
		end
	end
end

return {
	title = "SUMMON",
	tone = "pink",
	backdrop = "ALTAR",
	wallet = { "AWAKEN_MAT", "FREE_GEMS" },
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
		local ends: TextLabel? = nil

		local drawSide: () -> ()
		local function openExchange()
			Exchange.open(function(unitId)
				Reveal.play({ { unitId = unitId, rarity = Units.byId[unitId].rarity, new = true, shards = 0 } }, {
					skip = Store.profile.settings.skipSummonReveal,
					canSee = canSee,
					onSee = seeUnit,
				})
			end, drawSide)
		end
		function drawSide()
			column:ClearAllChildren()
			local y = promises(column, banner) + 10
			exchangeCard(column, y, openExchange)
			Kit.button(column, {
				Name = "Details",
				Position = UDim2.fromOffset(0, y + 106),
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

		local function showBanner()
			ctx.params.banner = banner.id
			if altar then
				altar:Destroy()
			end
			altar = Altar.new(root, banner, UDim2.fromOffset(274, 0))
			if ends then
				ends:Destroy()
				ends = nil
			end
			if banner.endsAt then
				ends = Kit.countdown(root, {
					Name = "Ends",
					Position = UDim2.fromOffset(700, 14),
					Size = UDim2.fromOffset(248, 24),
					TextXAlignment = Enum.TextXAlignment.Right,
					endsAt = banner.endsAt,
					now = Store.now,
					prefix = "Changes in ",
					doneText = "Changing now",
					ZIndex = 6,
				})
			end
		end
		showBanner()
		if #banners > 1 then
			local tabs = {}
			for _, item in banners do
				local star = if item.featured then Units.byId[item.featured].name else "All heroes"
				table.insert(tabs, { id = item.id, text = string.upper(star) })
			end
			Kit.tabs(root, {
				Position = UDim2.fromOffset(12, 6),
				tabs = tabs,
				selected = banner.id,
				tabWidth = 216,
				ZIndex = 6,
				onSelect = function(id)
					for _, item in banners do
						if item.id == id then
							banner = item
						end
					end
					showBanner()
					drawSide()
				end,
			})
		end
		local drawPull = pullButtons(root, function()
			return banner.id
		end)
		ctx.scope:add(Store.watch({ "wallet", "pity", "roster" }, function()
			drawSide()
			drawPull()
		end))
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
