--!strict
-- The auction house: other players' stalls, putting something up for sale, and
-- your own stalls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Browse = require("@self/Browse")
local Kit = require("../UI")
local Net = require("../App/Net")
local Ready = require("../App/Ready")
local Sales = require("@self/Sales")
local Screens = require("../Screens")
local Sell = require("@self/Sell")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Auction = require(ReplicatedStorage.Shared.Meta.Domains.Auction)

-- Why there is nothing to do on a tab; nil when it is open.
local function reason(tab: string): (string?, string?)
	local p = Store.profile
	local closed = Auction.closed(p, Store.ctx())
	if tab == "sales" or not closed or (tab == "browse" and closed == "TRADER_TOO_NEW") then
		return nil, nil
	elseif closed == "TRADER_TOO_NEW" then
		return "ALMOST THERE",
			`Play on {Text.plural(Auction.daysLeft(p), "more day")}, then you can trade here. You can look around until then!`
	end
	return "TAKING A BREAK", Text.error(closed)
end

return {
	title = "AUCTION",
	tone = "teal",
	backdrop = "MARKET",
	wallet = { "GOLD" },
	build = function(ctx: Screens.Ctx): Screens.Built
		local params = ctx.params
		local root = Kit.group(nil :: any, { Name = "Auction", Size = UDim2.fromScale(1, 1) })
		local page: Frame? = nil
		local view: { draw: () -> () }? = nil
		local shown = "" -- the tab, and whether it is open
		local show: (string) -> ()

		local tabs = Kit.tabs(root, {
			Name = "Tabs",
			Position = UDim2.fromOffset(12, 2),
			tabs = {
				{ id = "browse", text = "MARKET", icon = "AUCTION" },
				{ id = "sell", text = "SELL", icon = "GOLD" },
				{ id = "sales", text = "MY STALLS", icon = "CHEST" },
			},
			selected = params.tab or "browse",
			tabWidth = 206,
			onSelect = function(id: string)
				show(id)
			end,
		})

		local function key(tab: string): string
			return `{tab} {reason(tab) or "open"}`
		end

		function show(tab: string)
			tabs.select(tab)
			params.tab = tab
			shown = key(tab)
			if page then
				page:Destroy()
			end
			local fresh = Kit.group(root, { Name = "Page", Size = UDim2.fromScale(1, 1) })
			page, view = fresh, nil
			local title, text = reason(tab)
			if title then
				local panel = Kit.panel(fresh, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.55),
					Size = UDim2.fromOffset(560, 300),
				})
				Kit.empty(panel, {
					icon = "AUCTION",
					title = title,
					text = text,
					button = if tab == "sell" then "LOOK AROUND" else "MY STALLS",
					onPress = function()
						show(if tab == "sell" and not reason("browse") then "browse" else "sales")
					end,
				})
			elseif tab == "sell" then
				view = Sell.new(fresh, params, function()
					show("sales")
				end)
			elseif tab == "sales" then
				view = Sales.new(fresh, function()
					show("sell")
				end)
			else
				view = Browse.new(fresh, ctx.scope, params)
			end
		end

		show(params.tab or "browse")
		ctx.scope:add(Store.watch({ "auction", "wallet", "gear", "copies", "roster", "session" }, function()
			tabs.setReady("sales", Ready.check("Auction"))
			if key(params.tab) ~= shown then
				show(params.tab)
			elseif view then
				view.draw()
			end
		end))
		return {
			root = root,
			onOpen = function()
				local auction = Store.profile.auction
				if auction.order or next(auction.escrow) then
					Net.request("Auction.sync")
				end
			end,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
