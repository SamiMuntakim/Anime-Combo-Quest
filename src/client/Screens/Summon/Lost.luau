--!strict
-- A summon whose answer never came. The server may still have paid and saved it, so
-- "try again" could make a player pay twice. The save says what happened: it counts every
-- summon, and it arrives in a message of its own (App/Net).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Units = require(ReplicatedStorage.Shared.Data.Units)

local Lost = {}

local WAIT = 3 -- seconds the save gets to arrive after the answer was given up

local function performed(): number
	return Store.profile.counters.life.values.SUMMONS_PERFORMED or 0
end

-- Call before the summon. Call what it returns when the answer was lost: it yields, tells the
-- player what happened and returns whether the summon went through. It never summons again.
function Lost.watch(): () -> boolean
	local count, gold = performed(), Store.profile.wallet.GOLD
	local had: { [string]: boolean } = {} -- units and copies
	for unitId in Store.profile.roster do
		had[unitId] = true
	end
	for uid in Store.profile.copies do
		had[uid] = true
	end
	return function()
		local deadline = os.clock() + WAIT
		while performed() == count and os.clock() < deadline do
			task.wait()
		end
		local summoned = performed() - count
		if summoned <= 0 then
			Kit.toast("We lost the connection. Check your gems before you summon again.", "bad")
			return false
		end
		local entries: { any } = {}
		local function add(unitId: string, new: boolean)
			table.insert(entries, {
				kind = "unit",
				id = unitId,
				amount = 1,
				new = new,
				extra = Text.duplicate({ new = new }),
				name = Units.byId[unitId].name,
			})
		end
		for unitId in Store.profile.roster do
			if not had[unitId] then
				add(unitId, true)
			end
		end
		for uid, copy in Store.profile.copies do
			if not had[uid] then
				add(copy.unitId, false)
			end
		end
		-- Copies nobody could use became Gold.
		local paid = Store.profile.wallet.GOLD - gold
		if #entries < summoned and paid > 0 then
			table.insert(entries, { kind = "resource", id = "GOLD", amount = paid, name = Text.resource("GOLD") })
		end
		Kit.rewards(entries, {
			title = "SUMMON SAVED",
			note = "The connection was slow, but your summon went through. This is what you got.",
		})
		return true
	end
end

return Lost
