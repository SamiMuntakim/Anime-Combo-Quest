--!strict
-- What things cost this player, in Robux. Prices differ by region and with
-- Roblox Plus, and only the player's own device can ask Roblox for theirs, so
-- the shop shows these and never the server's. In Studio, products without a
-- Roblox id cost what the server's test purchase says, and count as TEST.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require("./Net")
local Signal = require("./Signal")

local Products = require(ReplicatedStorage.Shared.Data.Products)

export type State =
	"LOADING"
	| "READY"
	| "OFF_SALE" -- Roblox says it can't be bought right now
	| "FAILED" -- no answer; retry can fix it

local ATTEMPTS = 3
local FRESH = 10 * 60 -- seconds until a price is asked for again

type Entry = { state: State, price: number?, at: number }

local Prices = {}

Prices.changed = Signal.new() -- fires after every batch of answers

local entries: { [string]: Entry } = {}

function Prices.state(skuId: string): State
	local entry = entries[skuId]
	return if entry then entry.state else "LOADING"
end

-- Known prices by SKU, for Store.shelf. A product without one can't be bought.
function Prices.all(): { [string]: number }
	local out = {}
	for skuId, entry in entries do
		if entry.state == "READY" then
			out[skuId] = entry.price :: number
		end
	end
	return out
end

-- Bought with a test purchase in Studio instead of Robux.
function Prices.isTest(skuId: string): boolean
	return Products.byId[skuId].robloxId == 0
end

local function answer(skuId: string, state: State, price: number?)
	entries[skuId] = { state = state, price = price, at = os.clock() }
end

local function ask(skuId: string)
	local product = Products.byId[skuId]
	local kind = if product.kind == "PASS" then Enum.InfoType.GamePass else Enum.InfoType.Product
	for i = 1, ATTEMPTS do
		local ok, info = pcall(function(): any
			return MarketplaceService:GetProductInfoAsync(product.robloxId, kind)
		end)
		if ok and type(info) == "table" then
			local price = info.PriceInRobux
			if type(price) == "number" and info.IsForSale ~= false then
				answer(skuId, "READY", price)
			else
				answer(skuId, "OFF_SALE")
			end
			return
		elseif i < ATTEMPTS then
			task.wait(2 ^ (i - 1))
		end
	end
	answer(skuId, "FAILED")
end

local function askServer(skuIds: { string })
	local result = Net.request("Shop.prices")
	for _, skuId in skuIds do
		local price = if result.ok then result.data[skuId] else nil
		if price then
			answer(skuId, "READY", price)
		else
			answer(skuId, if result.ok then "OFF_SALE" else "FAILED")
		end
	end
end

-- Asks for the prices that are missing or old. Doesn't yield; `changed` fires
-- as answers come in. Asking for all at once lets Roblox bundle the calls.
function Prices.load(skuIds: { string })
	local wanted, test = {}, {}
	for _, skuId in skuIds do
		local entry = entries[skuId]
		if entry and (entry.state == "LOADING" or (entry.state == "READY" and os.clock() - entry.at < FRESH)) then
			continue
		end
		if not entry or entry.state ~= "READY" then
			answer(skuId, "LOADING")
		else
			entry.at = os.clock() -- the known price stays up while we ask again
		end
		table.insert(if Prices.isTest(skuId) then test else wanted, skuId)
	end
	local left = #wanted
	for _, skuId in wanted do
		task.spawn(function()
			ask(skuId)
			left -= 1
			if left == 0 then
				Prices.changed:fire()
			end
		end)
	end
	if #test > 0 then
		task.spawn(function()
			askServer(test)
			Prices.changed:fire()
		end)
	end
end

return Prices
