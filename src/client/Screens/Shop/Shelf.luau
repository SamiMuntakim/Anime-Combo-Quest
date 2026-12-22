--!strict
-- The shop's data: Store.shelf fed with this player's session and live prices.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AppStore = require("../../App/Store")
local Prices = require("../../App/Prices")

local Products = require(ReplicatedStorage.Shared.Data.Products)
local Store = require(ReplicatedStorage.Shared.Meta.Domains.Store)

local Shelf = {}

export type Card = Store.Card
export type Section = Store.Section

-- Could this be on the shelf at all? Then its price gets asked for.
function Shelf.priced(skuId: string): boolean
	local product, session = Products.byId[skuId], AppStore.session
	return product ~= nil and session.flags[product.flag] == true and (product.robloxId ~= 0 or session.isStudio)
end

-- Asks for every price the shop may need. Safe to call often.
function Shelf.load()
	local wanted = {}
	for _, skuId in Products.order do
		if Shelf.priced(skuId) then
			table.insert(wanted, skuId)
		end
	end
	Prices.load(wanted)
end

function Shelf.sections(): { Section }
	local session = AppStore.session
	return Store.shelf(AppStore.profile, {
		now = math.floor(AppStore.now()),
		flags = session.flags,
		passes = session.passes,
		trials = session.trials,
		isStudio = session.isStudio,
		celebration = session.celebration,
	}, Prices.all())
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

-- "Free way: 90 Awakening Shards.", if there is one.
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
