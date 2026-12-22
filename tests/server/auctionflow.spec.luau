--!strict
-- The auction house's promise: nothing is lost and nothing is there twice, at
-- any moment and wherever a server stops. The world to break is in
-- lib/AuctionWorld.

local AuctionData = require("../../src/shared/Data/Auction")
local AuctionWorld = require("../lib/AuctionWorld")
local FakeServer = require("../lib/FakeServer")
local Table = require("../../src/shared/Meta/Table")

local Book = FakeServer.new(FakeServer.cloud()).require("Lib/AuctionBook")

local SELLER, BUYER, OTHER = 1, 2, 3
local PRICE = 600 -- inside the range of a Storm Edge

local function gearOf(p: any, defId: string): string
	for _, uid in Table.sortedKeys(p.gear) do
		if p.gear[uid].defId == defId then
			return uid
		end
	end
	error("no such gear")
end

-- A seller with a blade, two buyers with Gold.
local function market(seed: number?): any
	local world = AuctionWorld.new(seed or 1)
	world:player(SELLER, 1000, 2, 1)
	world:player(BUYER, 50000, 0, 0)
	world:player(OTHER, 50000, 0, 0)
	for userId = 1, 3 do
		world:join(userId)
	end
	world:drain()
	return world
end

local function profile(world: any, userId: number): any
	return world.sessions[userId].profile
end

local function list(world: any, price: number?): string
	local uid = gearOf(profile(world, SELLER), "weapon_refined")
	local result = world:go(SELLER, "sell", uid, price or PRICE)
	assert(result.ok and result.data.live, "not listed")
	return result.data.listingId
end

return function(t)
	local function same(world: any, before: any, what: string)
		local after = world:count()
		if not Table.equal(before, after) then
			local lines = {}
			for key, n in before do
				if after[key] ~= n then
					table.insert(lines, `{key}: {n} -> {after[key] or 0}`)
				end
			end
			for key, n in after do
				if before[key] == nil then
					table.insert(lines, `{key}: 0 -> {n}`)
				end
			end
			error(`{what}: {table.concat(lines, ", ")}`)
		end
	end

	t.describe("AuctionFlow", function()
		t.it("sells an item once and pays the promised Gold", function()
			local world = market()
			local uid = gearOf(profile(world, SELLER), "weapon_refined")
			local id = list(world)
			t.expect(profile(world, SELLER).gear[uid]).toBe(nil)
			t.expect(profile(world, SELLER).wallet.GOLD).toBe(1000 - AuctionData.fee(PRICE))
			local bought = world:go(BUYER, "buy", id)
			t.expect(bought.ok).toBe(true)
			t.expect(profile(world, BUYER).gear[uid] ~= nil).toBe(true)
			t.expect(profile(world, BUYER).wallet.GOLD).toBe(50000 - PRICE)
			t.expect(world:go(OTHER, "buy", id).err).toBe("LISTING_GONE")
			t.expect(profile(world, OTHER).wallet.GOLD).toBe(50000)
			local paid = world:go(SELLER, "collect", id)
			t.expect(paid.data.gold).toBe(AuctionData.payout(PRICE))
			t.expect(world:go(SELLER, "collect", id).err).toBe("ALREADY_CLAIMED")
			local record = world.records[id]
			t.expect(record.state).toBe("SOLD")
			t.expect(record.sellerDone ~= nil and record.buyerDone ~= nil).toBe(true)
		end)

		t.it("gives the item back, without the fee, and never sells it afterwards", function()
			local world = market()
			local uid = gearOf(profile(world, SELLER), "weapon_refined")
			local id = list(world)
			t.expect(world:go(SELLER, "takeBack", id).ok).toBe(true)
			t.expect(profile(world, SELLER).gear[uid] ~= nil).toBe(true)
			t.expect(profile(world, SELLER).wallet.GOLD).toBe(1000 - AuctionData.fee(PRICE))
			t.expect(world:go(BUYER, "buy", id).err).toBe("LISTING_GONE")
		end)

		t.it("lets one of two buyers have it, in every order of their steps", function()
			local sales = { [BUYER] = 0, [OTHER] = 0 }
			for seed = 1, 200 do
				local world = market(seed)
				local id = list(world)
				local before = world:count()
				local results: { any } = {}
				for _, userId in { BUYER, OTHER } do
					world:act(userId, "buy", id, nil, function(result: any)
						results[userId] = result
					end)
				end
				while #world.jobs > 0 do
					world:turn(math.floor(world.random() * #world.jobs) + 1)
				end
				t.expect(results[BUYER].ok ~= results[OTHER].ok).toBe(true)
				local winner = if results[BUYER].ok then BUYER else OTHER
				sales[winner] += 1
				t.expect(results[BUYER + OTHER - winner].err).toBe("LISTING_GONE")
				t.expect(profile(world, BUYER + OTHER - winner).wallet.GOLD).toBe(50000)
				world:finish()
				same(world, before, `seed {seed}`)
			end
			t.expect(sales[BUYER] > 20 and sales[OTHER] > 20).toBe(true)
		end)

		t.it("decides between buying and taking back, and between buying and the clock", function()
			local sold, kept = 0, 0
			for seed = 1, 300 do
				local world = market(seed)
				local id = list(world)
				local before = world:count()
				local back: any, bought: any = nil, nil
				world:act(BUYER, "buy", id, nil, function(result: any)
					bought = result
				end)
				if seed % 2 == 0 then
					world:act(SELLER, "takeBack", id, nil, function(result: any)
						back = result
					end)
				end
				while #world.jobs > 0 do
					if seed % 2 == 1 and world.random() < 0.15 then
						world.now += AuctionData.HOURS * 3600
					end
					world:turn(math.floor(world.random() * #world.jobs) + 1)
				end
				if back then
					t.expect(back.ok ~= bought.ok).toBe(true)
					t.expect(back.ok or back.err == "JUST_SOLD").toBe(true)
				end
				sold += if bought.ok then 1 else 0
				kept += if bought.ok then 0 else 1
				world:finish()
				same(world, before, `seed {seed}`)
			end
			t.expect(sold > 40 and kept > 40).toBe(true)
		end)

		t.it("closes a listing for good when an order comes too late", function()
			-- Servers' clocks differ a little: one that is behind must not still sell
			-- what another one has already refused.
			local world = market()
			local id = list(world)
			local record = world.records[id]
			local order = { id = "late", price = PRICE } :: any
			local after = Book.claim(record, BUYER, order, record.expiresAt)
			t.expect(after.state).toBe("EXPIRED")
			t.expect(Book.claim(after, BUYER, order, record.expiresAt - 5)).toBe(nil)
			t.expect(Book.publish(after, record, record.expiresAt - 5)).toBe(nil)
		end)

		-- Every place a server can stop, before and after the call there worked.
		local function cutEverywhere(who: number, setUp: (any) -> string, act: (any, string) -> ())
			local cuts = 0
			for _, after in { false, true } do
				local n = 0
				while true do
					n += 1
					local world = market()
					local before = world:count()
					local id = setUp(world)
					world.calls, world.cutAt, world.cutAfter = 0, n, after
					act(world, id)
					world:drain()
					same(world, before, `cut {n}`)
					local wasCut = world.sessions[who] == nil
					cuts += if wasCut then 1 else 0
					world.cutAt = nil
					-- The buyer comes back, on another server. Nobody else has to.
					if wasCut then
						world:join(who)
						world:drain()
						assert(profile(world, who).auction.order == nil, `cut {n}: the order is still open`)
					end
					world:finish()
					same(world, before, `cut {n}, in the end`)
					if not wasCut then
						break
					end
				end
			end
			t.expect(cuts >= 4).toBe(true)
		end

		t.it("survives a crash at every step of selling", function()
			cutEverywhere(SELLER, function(world)
				return gearOf(profile(world, SELLER), "weapon_refined")
			end, function(world, uid)
				world:act(SELLER, "sell", uid, PRICE)
			end)
		end)

		t.it("survives a crash at every step of buying", function()
			cutEverywhere(BUYER, list, function(world, id)
				world:act(BUYER, "buy", id)
			end)
		end)

		t.it("survives a crash at every step of taking back", function()
			cutEverywhere(SELLER, list, function(world, id)
				world:act(SELLER, "takeBack", id)
			end)
		end)

		t.it("survives a crash at every step of collecting", function()
			cutEverywhere(SELLER, function(world)
				local id = list(world)
				world:go(BUYER, "buy", id)
				return id
			end, function(world, id)
				world:act(SELLER, "collect", id)
			end)
		end)

		t.it("finishes a purchase after a crash, once the claim got through", function()
			for n = 1, 20 do
				local world = market()
				local id = list(world)
				world.calls, world.cutAt, world.cutAfter = 0, n, true
				world:act(BUYER, "buy", id)
				world:drain()
				if world.records[id].orderId and not world.sessions[BUYER] then
					world:join(BUYER)
					world:drain()
					t.expect(next(profile(world, BUYER).gear) ~= nil).toBe(true)
					t.expect(profile(world, BUYER).wallet.GOLD).toBe(50000 - PRICE)
					return
				end
			end
			error("no cut came after the claim")
		end)

		t.it("believes the record, not the error, when a write worked all the same", function()
			local world = market()
			local id = list(world)
			local io = world.sessions[BUYER].io
			local update, failed = io.update, false
			io.update = function(listingId: string, change: any)
				local ok, record = update(listingId, change)
				if not failed then
					failed = true
					return false, nil
				end
				return ok, record
			end
			t.expect(world:go(BUYER, "buy", id).data.pending).toBe(true)
			t.expect(profile(world, BUYER).wallet.GOLD).toBe(50000 - PRICE)
			t.expect(world:go(BUYER, "sweep")).toBe(true)
			t.expect(profile(world, BUYER).auction.order).toBe(nil)
			t.expect(next(profile(world, BUYER).gear) ~= nil).toBe(true)
		end)

		t.it("doesn't refund an order whose claim is still on its way", function()
			local world = market()
			local id = list(world)
			-- The claim leaves, the server stops, and it arrives after the next
			-- server has looked.
			local io = world.sessions[BUYER].io
			io.update = function(listingId: string, change: any)
				table.insert(world.late, function()
					world.records[listingId] = change(Table.clone(world.records[listingId])) or world.records[listingId]
				end)
				return false, nil
			end
			world:go(BUYER, "buy", id)
			world:crash(BUYER)
			world:join(BUYER)
			world:drain()
			world:arrive()
			t.expect(next(profile(world, BUYER).gear) ~= nil).toBe(true)
			t.expect(profile(world, BUYER).wallet.GOLD).toBe(50000 - PRICE)
			t.expect(world.records[id].state).toBe("SOLD")
		end)

		t.it("doesn't publish again what was taken back in the meantime", function()
			local world = market()
			local uid = gearOf(profile(world, SELLER), "weapon_refined")
			local io = world.sessions[SELLER].io
			local update = io.update
			io.update = function(listingId: string, change: any)
				table.insert(world.late, function()
					world.records[listingId] = change(Table.clone(world.records[listingId])) or world.records[listingId]
				end)
				return false, nil
			end
			local id = world:go(SELLER, "sell", uid, PRICE).data.listingId
			io.update = update
			t.expect(world:go(SELLER, "takeBack", id).ok).toBe(true)
			world:arrive()
			t.expect(world.records[id].state).toBe("CANCELLED")
			t.expect(world:go(BUYER, "buy", id).err).toBe("LISTING_GONE")
		end)

		t.it("keeps count through thousands of steps, crashes and lost answers", function()
			local seen: { [string]: number } = {}
			local crashes, moments, refunds = 0, 0, 0
			for seed = 1, 120 do
				local world = AuctionWorld.new(seed)
				world.trouble = (seed % 4) * 0.08
				for userId = 1, 4 do
					world:player(userId, 60000, 4, 3)
				end
				local before = world:count()
				for _ = 1, 400 do
					local dice, userId = world.random(), math.floor(world.random() * 4) + 1
					local session = world.sessions[userId]
					if not session then
						world:join(userId)
					elseif dice < 0.13 then
						local p = session.profile
						local uid = world:pick(Table.sortedKeys(if world.random() < 0.4 then p.copies else p.gear))
						if uid then
							local item = p.gear[uid] or p.copies[uid]
							local goods = if item.defId
								then { kind = "GEAR", id = item.defId, level = item.level }
								else { kind = "COPY", id = item.unitId }
							local low, high = AuctionData.range(goods :: any)
							world:act(userId, "sell", uid, low + math.floor(world.random() * (high - low) / 4))
						end
					elseif dice < 0.33 then
						local id = world:pick(Table.sortedKeys(world.records))
						if id then
							world:act(userId, "buy", id)
						end
					elseif dice < 0.38 then
						local id = world:pick(Table.sortedKeys(session.profile.auction.escrow))
						if id then
							world:act(userId, "takeBack", id)
						end
					elseif dice < 0.45 then
						local id = world:pick(Table.sortedKeys(session.profile.auction.escrow))
						if id then
							world:act(userId, "collect", id)
						end
					elseif dice < 0.48 then
						world:act(userId, "sweep")
					elseif dice < 0.5 then
						world:save(session)
					elseif dice < 0.52 then
						if world.random() < 0.5 then
							world:save(session) -- left in peace
						end
						world:crash(userId, world.random() < 0.5)
						crashes += 1
					elseif dice < 0.55 then
						world.now += math.floor(world.random() * 6 * 3600)
					elseif dice < 0.57 and #world.late > 0 then
						table.remove(world.late, math.floor(world.random() * #world.late) + 1)()
					end
					for _ = 1, 3 do
						if #world.jobs > 0 then
							world:turn(math.floor(world.random() * #world.jobs) + 1)
							moments += 1
							same(world, before, `seed {seed}`)
						end
					end
				end
				world:finish()
				same(world, before, `seed {seed}, in the end`)
				for step, n in world.seen do
					seen[step] = (seen[step] or 0) + n
				end
				for _, record in world.records do
					refunds += if record.state == "EXPIRED" then 1 else 0
				end
			end
			-- It has to have really happened.
			t.expect(moments > 20000).toBe(true)
			t.expect(crashes > 500).toBe(true)
			t.expect(seen.LISTED > 500 and seen.SOLD > 300).toBe(true)
			t.expect(seen.ENDED > 100 and seen.MISSED > 20).toBe(true)
			t.expect(refunds > 50).toBe(true)
		end)
	end)
end
