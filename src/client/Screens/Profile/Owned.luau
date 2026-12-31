--!strict
-- What the player has from the shop or from friends and might look for: passes,
-- helpers, revives and vouchers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Boosts = require(ReplicatedStorage.Shared.Meta.Boosts)
local Products = require(ReplicatedStorage.Shared.Data.Products)

local Theme = Kit.Theme

local ROW = 62

-- `label` is short, for the tile in the Bag.
export type Item = { id: string, icon: string, name: string, text: string, label: string }

local Owned = {}

local VOUCHERS = {
	{ id = "RECOLOR", name = "Recolor voucher", text = "Good for one recolor skin, sound or aura" },
	{ id = "EDITION", name = "Edition voucher", text = "Good for one edition skin" },
	{ id = "SHOWPIECE", name = "Showpiece voucher", text = "Good for one showpiece skin" },
}

function Owned.list(): { Item }
	local commerce, session = Store.profile.commerce, Store.session
	local out: { Item } = {}
	local function add(id: string, icon: string, name: string, text: string, label: string)
		table.insert(out, { id = id, icon = icon, name = name, text = text, label = label })
	end
	for _, skuId in Products.passes do
		if session.passes[skuId] then
			local perk = commerce.perks[skuId]
			local text = "Yours to keep"
			if session.trials[skuId] then
				text = "You're trying it out"
			elseif perk and perk.fromName then
				text = `A gift from {perk.fromName}`
			elseif perk then
				text = "From a bundle, yours to keep"
			end
			add(skuId, Products.byId[skuId].icon, `{Products.byId[skuId].name} pass`, text, "PASS")
		end
	end
	local wins = Boosts.helperWins(Store.profile)
	if wins > 0 then
		add("Helper", "XP", "Double Training XP", `For your next {Text.plural(wins, "win")}`, `x{wins}`)
	end
	if commerce.revives > 0 then
		add(
			"Revives",
			"HEART",
			Text.plural(commerce.revives, "Wave Revive"),
			"Used when you lose a wave and want to go on",
			`x{commerce.revives}`
		)
	end
	for _, tier in VOUCHERS do
		local count = commerce.vouchers[tier.id] or 0
		if count > 0 then
			add(tier.id, "GIFT", if count > 1 then `{count}x {tier.name}` else tier.name, tier.text, `x{count}`)
		end
	end
	for _, id in { "FREE_GEMS", "PAID_GEMS" } do
		local owed = commerce.gemDebt[id]
		if owed then
			local name = Text.resource(id)
			add(
				"Owed" .. id,
				"INFO",
				`Refunded {name}`,
				`The next {Text.number(owed)} {name} you get go toward a refund`,
				"OWED"
			)
		end
	end
	return out
end

function Owned.draw(parent: Frame)
	local items = Owned.list()
	local size = parent.Size
	if #items == 0 then
		Kit.empty(parent, {
			icon = "SHOP",
			title = "NOTHING HERE YET",
			text = "Passes, helpers and vouchers show up here. You can play the whole game without them.",
		})
		return
	end
	Kit.grid(parent, {
		Name = "Owned",
		Position = UDim2.fromOffset(-8, 0),
		Size = UDim2.fromOffset(size.X.Offset + 16, size.Y.Offset),
		cell = Vector2.new(size.X.Offset - 14, ROW),
		gap = 8,
		columns = 1,
		items = items,
		render = function(spot, item: Item)
			local row = Kit.panel(spot, {
				Name = item.id,
				tone = "raised",
				Size = UDim2.fromOffset(size.X.Offset - 14, ROW),
			})
			Kit.icon(row, item.icon, { Position = UDim2.fromOffset(16, 15) })
			Kit.body(row, item.name, {
				Name = "ItemName",
				Position = UDim2.fromOffset(64, 7),
				Size = UDim2.new(1, -80, 0, 26),
				TextSize = 20,
				fit = true,
			})
			Kit.body(row, item.text, {
				Name = "Text",
				Position = UDim2.fromOffset(64, 33),
				Size = UDim2.new(1, -80, 0, 22),
				TextSize = Theme.NOTE,
				TextColor3 = Theme.MUTED,
				fit = true,
			})
			return row
		end,
	})
end

return Owned
