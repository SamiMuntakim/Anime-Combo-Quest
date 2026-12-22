--!strict
-- Mail: gifts from friends, rewards that had to wait, and news about purchases.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local Bought = require("./Shop/Bought")
local Kit = require("../UI")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Products = require(ReplicatedStorage.Shared.Data.Products)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local Theme = Kit.Theme

local ROW = Vector2.new(896, 116)

local STYLE: { [string]: { icon: string, tone: string } } = {
	GIFT = { icon = "GIFT", tone = "pink" },
	SYSTEM = { icon = "INBOX", tone = "blue" },
	REFUND_NOTICE = { icon = "INFO", tone = "quiet" },
}

-- "today", "yesterday", "5 days ago"
local function when(at: number): string
	local days = Store.now() // 86400 - at // 86400
	return if days <= 0 then "today" elseif days == 1 then "yesterday" else `{Text.number(days)} days ago`
end

-- A gift of something the player got meanwhile turns into a voucher.
local function voucherNote(vouchers: { string })
	if #vouchers > 0 then
		Kit.toast("You already had this, so you got a voucher for the shop!", "good")
	end
end

local function claim(button: Kit.Button, item: Types.InboxItem)
	if item.kind == "GIFT" then
		local result = Act.run(button, "Store.claimInbox", { id = item.id })
		if not result.ok then
			return
		end
		local reward = item.reward
		if #result.data.vouchers > 0 then
			voucherNote(result.data.vouchers)
		elseif reward and reward.cosmetics then
			Bought.show(Products.byCosmetic[reward.cosmetics[1]].skuId, { title = string.upper(item.title) })
		end
	elseif item.reward then
		Act.claim(button, "Store.claimInbox", { id = item.id }, "FROM YOUR INBOX")
	else
		Act.run(button, "Store.claimInbox", { id = item.id })
	end
end

-- Opens everything that has something in it and shows it all at once. Stops at
-- the first thing that doesn't fit; that one stays for later.
local function claimAll(button: Kit.Button)
	local entries, vouchers = {}, {}
	local problem: string? = nil
	for _, item in table.clone(Store.profile.commerce.inbox) :: { Types.InboxItem } do
		if not item.reward then
			continue
		end
		local result = Act.run(button, "Store.claimInbox", { id = item.id }, { quiet = true })
		if result.ok then
			if result.data.granted then
				local granted = Kit.grantedEntries(result.data.granted, Store.profile.gear)
				table.move(granted, 1, #granted, #entries + 1, entries)
			end
			table.move(result.data.vouchers, 1, #result.data.vouchers, #vouchers + 1, vouchers)
		else
			problem = result.err
			if result.err ~= "GEAR_BAG_FULL" then
				break
			end
		end
	end
	if #entries > 0 then
		Kit.rewards(entries, {
			title = "FROM YOUR INBOX",
			note = if problem == "GEAR_BAG_FULL" then "Your gear bag is full, so some gear is still waiting." else nil,
		})
	elseif problem then
		Kit.toast(Text.error(problem), "bad")
	end
	voucherNote(vouchers)
end

local function row(parent: Instance, item: Types.InboxItem): GuiObject
	local style = STYLE[item.kind]
	local root = Kit.panel(parent, {
		Name = "Mail_" .. item.id,
		edge = Theme.tone(style.tone).light,
		Size = UDim2.fromOffset(ROW.X, ROW.Y),
	})
	local badge = Kit.panel(root, {
		Name = "Badge",
		tone = style.tone,
		Position = UDim2.fromOffset(14, 14),
		Size = UDim2.fromOffset(88, 88),
	})
	Kit.icon(badge, style.icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(64, 64),
	})
	local reward = if item.reward then Kit.rewardEntries(item.reward) else {}
	local shown = math.min(#reward, 3)
	local room = ROW.X - 118 - shown * 100 - 186
	Kit.heading(root, string.upper(item.title), {
		Name = "Title",
		Position = UDim2.fromOffset(118, 14),
		Size = UDim2.fromOffset(room, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.body(root, item.body, {
		Name = "Text",
		Position = UDim2.fromOffset(118, 42),
		Size = UDim2.fromOffset(room, 40),
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
	Kit.body(root, when(item.at), {
		Name = "When",
		Position = UDim2.fromOffset(118, 84),
		Size = UDim2.fromOffset(room, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
	})
	for i = 1, shown do
		Kit.rewardTile(root, {
			entry = reward[i],
			Position = UDim2.fromOffset(118 + room + 8 + (i - 1) * 100, 12),
		})
	end
	Kit.button(root, {
		Name = "Claim",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(150, 56),
		text = if item.kind == "GIFT" then "OPEN" elseif item.reward then "CLAIM" else "GOT IT",
		kind = if item.reward then "primary" else "quiet",
		onPress = function(button)
			claim(button, item)
		end,
	})
	return root
end

return {
	title = "INBOX",
	tone = "pink",
	backdrop = "PLAZA",
	wallet = {},
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "Inbox", Size = UDim2.fromScale(1, 1) })
		local content = Kit.group(root, { Name = "Content", Size = UDim2.fromScale(1, 1) })
		local grid: Kit.Grid? = nil
		local all: Kit.Button? = nil

		local draw: () -> ()
		function draw()
			-- Newest first.
			local mail = table.clone(Store.profile.commerce.inbox) :: { Types.InboxItem }
			table.sort(mail, function(a: Types.InboxItem, b: Types.InboxItem)
				return a.at > b.at
			end)
			local ready = 0
			for _, item in mail do
				ready += if item.reward then 1 else 0
			end
			if grid and #mail > 0 then
				grid.set(mail, true)
			else
				content:ClearAllChildren()
				grid, all = nil, nil
				if #mail == 0 then
					Kit.empty(
						Kit.panel(content, {
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromScale(0.5, 0.45),
							Size = UDim2.fromOffset(600, 260),
						}),
						{
							icon = "INBOX",
							title = "ALL CAUGHT UP!",
							text = "Gifts from friends and rewards that don't fit in your bag show up here.",
						}
					)
					return
				end
				grid = Kit.grid(content, {
					Name = "Mail",
					Position = UDim2.fromOffset(24, 68),
					Size = UDim2.fromOffset(924, 476 - 68),
					cell = ROW,
					gap = 10,
					columns = 1,
					items = mail,
					render = row,
				})
				all = Kit.button(content, {
					Name = "ClaimAll",
					Position = UDim2.fromOffset(920 - 240, 8),
					Size = UDim2.fromOffset(240, 50),
					text = "CLAIM ALL",
					icon = "CHEST",
					kind = "primary",
					onPress = function(button)
						claimAll(button)
						if content.Parent then
							draw()
						end
					end,
				})
			end
			-- One thing to open has its own button already.
			if all then
				all.root.Visible = ready > 1 or all.busy
			end
		end
		ctx.scope:add(Store.watch({ "commerce" }, draw))
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
