--!strict
-- Purchase handling with every step failing in turn.

local Receipts = require("../../src/server/Lib/Receipts")

return function(t)
	-- A pretend Roblox. `fail[step]` is how many times that step still fails.
	local function world(gift: Receipts.Gift?)
		local w = {
			record = nil :: Receipts.Record?,
			gifts = (if gift then { gift } else {}) :: Receipts.Gifts,
			grants = 0, -- times the profile really changed
			sent = {} :: { [number]: number },
			refunds = 0,
			fail = {} :: { [string]: number },
			beforeUpdate = nil :: (() -> ())?,
		}
		local inProfile = false
		local function works(step: string): boolean
			local left = w.fail[step] or 0
			if left > 0 then
				w.fail[step] = left - 1
				return false
			end
			return true
		end
		local function add(step: string): number?
			if not works(step) then
				return nil
			end
			if not inProfile then
				inProfile = true
				w.grants += 1
			end
			return 100
		end
		local io: Receipts.Io = {
			readArchive = function()
				local ok = works("read")
				return ok, if ok then w.record else nil
			end,
			updateArchive = function(change)
				if w.beforeUpdate then
					w.beforeUpdate()
					w.beforeUpdate = nil
				end
				if not works("write") then
					return nil
				end
				w.record = change(w.record)
				return w.record
			end,
			claimGift = function()
				if not works("claim") then
					return false, nil
				end
				local new, mine = Receipts.claim(w.gifts, "p1")
				w.gifts = new or w.gifts
				return true, mine
			end,
			settleGift = function()
				w.gifts = Receipts.settle(w.gifts, "p1") or w.gifts
			end,
			grant = function()
				return add("grant")
			end,
			recordGift = function()
				return add("grant")
			end,
			confirmSaved = function()
				return works("save")
			end,
			sendGift = function(friendId)
				if not works("send") then
					return false
				end
				w.sent[friendId] = (w.sent[friendId] or 0) + 1
				return true
			end,
			refund = function()
				w.refunds += 1
			end,
		}
		return w, io
	end

	local SKIN: Receipts.Purchase = { buyerId = 1, skuId = "S", itemSku = "S", isGift = false, robux = 49 }
	local GIFT: Receipts.Purchase = { buyerId = 1, skuId = "GIFT_S", itemSku = "S", isGift = true, robux = 49 }
	local INTENT: Receipts.Gift = { id = "a", friendId = 2, fromName = "Mika", at = 50, paid = false }

	t.describe("Receipts", function()
		t.it("grants once and says so again for a repeated receipt", function()
			local w, io = world()
			t.expect((Receipts.process(SKIN, io))).toBe("GRANTED")
			t.expect((Receipts.process(SKIN, io))).toBe("GRANTED")
			t.expect(w.grants).toBe(1)
			t.expect((w.record :: any).state).toBe("GRANTED")
			t.expect((w.record :: any).at).toBe(100)
		end)

		t.it("never says granted before the save and archive hold it", function()
			for _, step in { "read", "grant", "save", "write" } do
				local w, io = world()
				w.fail[step] = 1
				t.expect((Receipts.process(SKIN, io))).toBe("RETRY")
				t.expect(w.record).toBe(nil)
				t.expect((Receipts.process(SKIN, io))).toBe("GRANTED")
				t.expect(w.grants).toBe(1)
			end
		end)

		t.it("does nothing for a purchase refunded before it arrived", function()
			local w, io = world()
			w.record = Receipts.refunded(nil, 1, 10)
			t.expect((Receipts.process(SKIN, io))).toBe("GRANTED")
			t.expect(w.grants).toBe(0)
		end)

		t.it("takes back a purchase refunded while it was being granted", function()
			local w, io = world()
			w.beforeUpdate = function()
				w.record = Receipts.refunded(w.record, 1, 10)
			end
			t.expect((Receipts.process(SKIN, io))).toBe("GRANTED")
			t.expect(w.refunds).toBe(1)
			t.expect((w.record :: any).refunded).toBe(true)
		end)

		t.it("a gift reaches the same friend through any single failure", function()
			for _, step in { "read", "claim", "write", "grant", "save", "send" } do
				local w, io = world(INTENT)
				w.fail[step] = 1
				t.expect((Receipts.process(GIFT, io))).toBe("RETRY")
				-- The buyer starts the same gift for someone else, before or after a claim.
				local claimed = step ~= "read" and step ~= "claim"
				if claimed then
					w.gifts = Receipts.open(w.gifts, "b", 3, "Mika", 60) :: any
				end
				t.expect((Receipts.process(GIFT, io))).toBe("GRANTED")
				t.expect(w.sent).toEqual({ [2] = 1 })
				t.expect(w.grants).toBe(1)
				t.expect((w.record :: any).friendId).toBe(2)
				t.expect(#w.gifts).toBe(if claimed then 1 else 0) -- the other one is still open
			end
		end)

		t.it("a gift with no friend on record goes to the buyer", function()
			local w, io = world()
			t.expect((Receipts.process(GIFT, io))).toBe("GRANTED")
			t.expect(w.grants).toBe(1)
			t.expect(w.sent).toEqual({})
			t.expect(Receipts.refundTargets(w.record :: any)).toEqual({ { userId = 1, skuId = "S", at = 100 } })
		end)

		t.it("a refunded gift is taken back from the friend", function()
			local w, io = world(INTENT)
			Receipts.process(GIFT, io)
			t.expect(Receipts.refundTargets(Receipts.refunded(w.record, 1, 200))).toEqual({
				{ userId = 1, skuId = "GIFT_S", at = 100 },
				{ userId = 2, skuId = "S", at = 100 },
			})
		end)

		t.it("a gift refunded before it was sent only leaves a mark", function()
			local w, io = world(INTENT)
			w.fail.send = 1
			Receipts.process(GIFT, io)
			w.record = Receipts.refunded(w.record, 1, 200)
			t.expect(Receipts.refundTargets(w.record :: any)).toEqual({ { userId = 1 }, { userId = 2 } })
			t.expect((Receipts.process(GIFT, io))).toBe("GRANTED")
			t.expect(w.sent).toEqual({})
		end)

		t.it("a gift refunded before its receipt arrived isn't open anymore", function()
			local w, io = world(INTENT)
			w.record = Receipts.refunded(nil, 1, 10)
			t.expect((Receipts.process(GIFT, io))).toBe("GRANTED")
			t.expect(w.gifts).toEqual({})
			t.expect(w.grants).toBe(0)
		end)

		t.it("every friend gets theirs, however late and in whatever order the receipts come", function()
			local DAY = 86400
			local gifts: any = Receipts.open(nil, "a", 2, "Mika", 0)
			gifts = Receipts.open(gifts, "b", 3, "Mika", DAY)
			gifts = Receipts.markPaid(gifts, "b")
			gifts = Receipts.open(gifts, "c", 4, "Mika", 2 * DAY)
			gifts = Receipts.cancel(gifts, "c")
			local friends = {}
			for _, purchase in { "late", "new", "extra" } do
				local new, gift = Receipts.claim(gifts, purchase)
				gifts = new or gifts
				table.insert(friends, if gift then gift.friendId else 0)
			end
			t.expect(friends).toEqual({ 3, 2, 0 })
		end)

		t.it("a write that runs twice changes nothing the second time", function()
			local once: any = Receipts.open(nil, "a", 2, "Mika", 0)
			t.expect(Receipts.open(once, "a", 2, "Mika", 0)).toBe(nil)
			local two: any = Receipts.open(once, "b", 2, "Mika", 0)
			local claimed: any, gift: any = Receipts.claim(two, "p")
			local again, same = Receipts.claim(claimed, "p")
			t.expect(again).toBe(nil)
			t.expect((same :: any).id).toBe(gift.id)
			t.expect(Receipts.cancel(claimed, gift.id)).toBe(nil) -- a payment has it
			local left: any = Receipts.settle(claimed, "p")
			t.expect(#left).toBe(1)
			t.expect(Receipts.settle(left, "p")).toBe(nil)
			t.expect(#(Receipts.open(left, "z", 5, "Mika", 8 * 86400) :: any)).toBe(1) -- never paid, long ago
		end)

		t.it("lets gifts go only to an equal or cheaper region", function()
			t.expect(Receipts.priceLevelsAllow(1000, 400)).toBe(true)
			t.expect(Receipts.priceLevelsAllow(400, 400)).toBe(true)
			t.expect(Receipts.priceLevelsAllow(400, 1000)).toBe(false)
			t.expect(Receipts.priceLevelsAllow(nil, 400)).toBe(false)
			t.expect(Receipts.priceLevelsAllow(1000, nil)).toBe(false)
		end)
	end)
end
