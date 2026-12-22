--!strict
-- The shop's data: Store.shelf fed with this player's session and live prices.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AppStore = require("../../App/Store")
local Prices = require("../../App/Prices")
local ShopLink = require("../../App/ShopLink")

local Products = require(ReplicatedStorage.Shared.Data.Products)
local Store = require(ReplicatedStorage.Shared.Meta.Domains.Store)

local Shelf = {}

export type Card = Store.Card
export type Section = Store.Section

-- Could this be on the shelf at all? Then its price gets asked for.
function Shelf.priced(skuId: string): boolean
	return Store.sells(ShopLink.ctx(), skuId)
end

-- Asks for every price on the shelf. Safe to call often. Gift versions cost the
-- same, so Gift asks for one when somebody wants it.
function Shelf.load()
	local wanted = {}
	for _, skuId in Products.order do
		if not Products.byId[skuId].giftOf and Shelf.priced(skuId) then
			table.insert(wanted, skuId)
		end
	end
	Prices.load(wanted)
end

function Shelf.sections(): { Section }
	return Store.shelf(AppStore.profile, ShopLink.ctx(), Prices.all())
end

-- Every card once, in shop order.
function Shelf.cards(sections: { Section }): { Card }
	local out, seen = {}, {}
	for _, section in sections do
		for _, card in section.cards do
			if not seen[card.skuId] then
				seen[card.skuId] = true
				table.insert(out, card)
			end
		end
	end
	return out
end

function Shelf.card(skuId: string): Card?
	for _, card in Shelf.cards(Shelf.sections()) do
		if card.skuId == skuId then
			return card
		end
	end
	return nil
end

-- "Free way: 90 Summon Points.", if there is one.
function Shelf.freeWay(card: Card): string?
	return if card.freeRoute then `Free way: {(string.gsub(card.freeRoute, "^or ", ""))}.` else nil
end

-- How many vouchers the player holds, all kinds together.
function Shelf.vouchers(): number
	local count = 0
	for _, held in AppStore.profile.commerce.vouchers do
		count += held
	end
	return count
end

return Shelf
