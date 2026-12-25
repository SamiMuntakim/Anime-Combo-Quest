--!strict
-- Asks the server to open Roblox's purchase prompt, and passes on the friendly
-- question it has for somebody who already bought a lot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Bought = require("./Bought")
local Kit = require("../../UI")
local Text = require("../../App/Text")

local Products = require(ReplicatedStorage.Shared.Data.Products)

local Buy = {}

local CONFIRM_WAIT = 0.8 -- the server ignores a second tap that comes faster

-- Yields until the prompt is open. Errors have been shown by then.
local function ask(
	button: Kit.Button?,
	action: string,
	args: { [string]: any },
	skuId: string,
	wait: Bought.Wait?
): boolean
	Bought.expect(skuId, wait)
	local result = Act.run(button, action, args, { quiet = true })
	if not result.ok and result.err == "CONFIRM_SPEND" then
		local asked = os.clock()
		local sure = Kit.confirm({
			title = "STILL WANT IT?",
			text = `You've already bought a few things this visit. Do you want {Products.byId[skuId].name} too?`,
			yes = "YES, I DO",
			no = "NOT NOW",
			icon = "SHOP",
		})
		if not sure then
			Bought.forget(skuId)
			return false
		end
		task.wait(math.max(0, CONFIRM_WAIT - (os.clock() - asked)))
		result = Act.run(button, action, args, { quiet = true })
	end
	if result.ok then
		return true
	end
	Bought.forget(skuId)
	Kit.toast(Text.error(result.err), "bad")
	return false
end

-- `arrived` runs once it is there, instead of the "IT'S YOURS!" card.
function Buy.start(button: Kit.Button?, skuId: string, placement: string, arrived: (() -> ())?): boolean
	return ask(button, "Shop.prompt", { skuId = skuId, placement = placement }, skuId, { arrived = arrived })
end

function Buy.gift(button: Kit.Button?, giftSkuId: string, userId: number, friend: string): boolean
	return ask(button, "Gift.prompt", { skuId = giftSkuId, userId = userId }, giftSkuId, { friend = friend })
end

return Buy
