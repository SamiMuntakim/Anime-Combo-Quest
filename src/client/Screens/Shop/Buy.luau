--!strict
-- Asks the server to open Roblox's purchase prompt, and handles the two times it
-- says "wait": one friendly question, and one friendly stop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Bought = require("./Bought")
local Kit = require("../../UI")
local Text = require("../../App/Text")

local Products = require(ReplicatedStorage.Shared.Data.Products)

local Buy = {}

local CONFIRM_WAIT = 0.8 -- the server ignores a second tap that comes faster

local function stop()
	local window = Kit.window({ title = "TIME FOR A BREAK", tone = "violet", size = Vector2.new(500, 260) })
	Kit.icon(window.body, "SHOP", { Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(64, 64) })
	Kit.body(window.body, `{Text.error("SPEND_LIMIT")} Everything you got is saved.`, {
		Position = UDim2.fromOffset(82, 0),
		Size = UDim2.fromOffset(window.size.X - 82, 96),
		TextSize = 20,
	})
	Kit.focus(Kit.button(window.body, {
		Name = "Okay",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(220, 52),
		text = "OKAY!",
		kind = "primary",
		onPress = window.close,
	}).root)
end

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
	if result.err == "SPEND_LIMIT" then
		stop()
	else
		Kit.toast(Text.error(result.err), "bad")
	end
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
