--!strict
-- Other players' stalls for the preview's auction house. Pages come from the
-- server's own Lib/AuctionIndex; buying and selling run the real actions, as if
-- every save and claim went well.

local AuctionData = require("../../../src/shared/Data/Auction")
local Crowd = require("./Crowd")
local FakeServer = require("../../../tests/lib/FakeServer")
local Gear = require("../../../src/shared/Data/Gear")
local Types = require("../../../src/shared/Meta/Types")

local host = FakeServer.new(FakeServer.cloud())
local Index = host.require("Lib/AuctionIndex")
host.crash() -- its heartbeat would keep every tool that draws a page from ending

local Market = {}

local COPIES = { "yellow_flash", "lightning_avenger", "limitless_frost", "shrine_tyrant", "jade_empress" }

local PLAIN = 12 -- items without a set, first in Gear.order

-- 45 stalls, always the same ones.
function Market.cards(now: number): { any }
	local out = {}
	for i = 1, 45 do
		local item: any
		if i % 3 == 0 then
			item = { kind = "COPY", id = COPIES[i // 3 % #COPIES + 1], paid = i % 2 == 0 }
		else
			-- The last few are pieces of sets.
			local id = if i > 40
				then Gear.order[PLAIN + i * 5 % (#Gear.order - PLAIN) + 1]
				else Gear.order[(i * 7 + i // 9) % PLAIN + 1]
			local secondaries = Gear.legalSecondaries(id)
			item = {
				kind = "GEAR",
				id = id,
				paid = false,
				level = i * 5 % 7,
				secondary = secondaries[i % #secondaries + 1],
			}
		end
		local low, high = AuctionData.range(item)
		out[i] = {
			id = `stall-{i}`,
			sellerId = 500 + i,
			sellerName = Crowd.NAMES[i % #Crowd.NAMES + 1],
			price = low + (high - low) * (10 + i * 13 % 45) // 100,
			expiresAt = now + 3600 + i * 1777,
			item = item,
		}
	end
	return out
end

-- Answers an Auction.* request. `run` runs a Meta action and syncs the client.
function Market.answer(
	cards: { any },
	name: string,
	args: any,
	ctx: Types.Ctx,
	run: (action: string, args: any) -> Types.Result
): Types.Result
	if name == "Auction.browse" then
		local shelves = {}
		for _, shelf in Index.shelves(args) do
			local on = {}
			for _, card in cards do
				if AuctionData.shelf(card.item) == shelf then
					table.insert(on, card)
				end
			end
			table.insert(shelves, on)
		end
		return {
			ok = true,
			data = Index.page(shelves, args.sort == "DEAR", args.page, ctx.now, function()
				return true
			end),
		}
	elseif name == "Auction.price" then
		return { ok = true, data = { percent = if args.kind == "GEAR" then 120 else nil } }
	elseif name == "Auction.sell" then
		local listed: any = run("Auction.list", { uid = args.uid, price = args.price })
		if listed.ok then
			run("Auction.mark", { listingId = listed.data.listingId, state = "LIVE" })
			listed.data.live = true
		end
		return listed
	elseif name == "Auction.takeBack" then
		run("Auction.mark", { listingId = args.listingId, state = "CANCELLED" })
		return run("Auction.collect", args)
	elseif name == "Auction.collect" then
		return run("Auction.collect", args)
	elseif name == "Auction.buy" then
		for i, card in cards do
			if card.id == args.listingId then
				local item = table.clone(card.item)
				item.uid, item.origin, item.createdAt = card.id, "waves", ctx.now
				local order: any = run("Auction.reserve", {
					userId = 1,
					listingId = card.id,
					sellerId = card.sellerId,
					item = item,
					price = card.price,
				})
				if not order.ok then
					return order
				end
				table.remove(cards, i)
				return run("Auction.deliver", { orderId = order.data.orderId })
			end
		end
		return { ok = false, err = "LISTING_GONE" }
	end
	return { ok = true, data = {} }
end

return Market
