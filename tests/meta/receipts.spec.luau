--!strict
-- Purchase handling with every step failing in turn.

local Receipts = require("../../src/server/Lib/Receipts")

return function(t)
	-- A pretend Roblox. `fail[step]` is how many times that step still fails.
	local function world(intent: Receipts.Intent?)
		local w = {
			record = nil :: Receipts.Record?,
			intent = intent,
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
			readIntent = function()
				local ok = works("intent")
				return ok, if ok then w.intent else nil
			end,
			clearIntent = function()
				w.intent = Receipts.closeIntent(w.intent)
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
	local INTENT: Receipts.Intent = { friendId = 2, fromName = "Mika", at = 50 }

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
			for _, step in { "read", "intent", "write", "grant", "save", "send" } do
				local w, io = world(INTENT)
				w.fail[step] = 1
				t.expect((Receipts.process(GIFT, io))).toBe("RETRY")
				if w.record then -- the buyer already started a gift for someone else
					w.intent = { friendId = 3, fromName = "Mika", at = 60 }
				end
				t.expect((Receipts.process(GIFT, io))).toBe("GRANTED")
				t.expect(w.sent).toEqual({ [2] = 1 })
				t.expect(w.grants).toBe(1)
				t.expect((w.record :: any).friendId).toBe(2)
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

		t.it("opens one gift checkout at a time", function()
			t.expect(Receipts.canOpenIntent(nil, 2, 60)).toBe(true)
			t.expect(Receipts.canOpenIntent(INTENT, 2, 60)).toBe(true)
			t.expect(Receipts.canOpenIntent(INTENT, 3, 60)).toBe(false)
			t.expect(Receipts.canOpenIntent(INTENT, 3, 50 + 3600)).toBe(true)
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
