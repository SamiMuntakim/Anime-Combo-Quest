--!strict
-- The moment after buying. Only the server's sync counts as "bought": this waits
-- for it, then shows the thing with EQUIP right there. Closing Roblox's prompt
-- makes no fuss at all.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contents = require("./Contents")
local CosmeticFx = require("../../UI/CosmeticFx")
local Equip = require("./Equip")
local Kit = require("../../UI")
local Preview = require("./Preview")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")

local Products = require(ReplicatedStorage.Shared.Data.Products)
local Types = require(ReplicatedStorage.Shared.Meta.Types)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Bought = {}

local SLOW = 20 -- seconds after paying before we say it is still coming

export type Options = {
	title: string?, -- default "IT'S YOURS!"
	friend: string?, -- a gift for this player: nothing to equip
}
export type Wait = {
	friend: string?, -- who a gift is for
	arrived: (() -> ())?, -- runs instead of the card
}
type Waiting = Wait & { last: string? } -- the newest receipt from before

local waiting: { [string]: Waiting } = {}
local toShow: { () -> () } = {}

local function newest(skuId: string): Types.Receipt?
	local receipts: { Types.Receipt } = Store.profile.commerce.receipts
	for i = #receipts, 1, -1 do
		if receipts[i].skuId == skuId then
			return receipts[i]
		end
	end
	return nil
end

local function lastReceipt(skuId: string): string?
	local receipt = newest(skuId)
	return receipt and receipt.purchaseId
end

local function arrived(skuId: string, wait: Waiting): boolean
	if Products.byId[skuId].kind == "PASS" then
		return Store.session.passes[skuId] == true and not Store.session.trials[skuId]
	end
	return lastReceipt(skuId) ~= wait.last
end

local function words(product: Products.ProductDef, friend: string?, gave: { [string]: number }?): string
	local grants = product.grants
	if friend then
		return `{friend} will find it in their inbox.`
	elseif gave and not grants.units then
		return `You got {Contents.words(gave)}{if product.once then ", and everything else in it" else ""}!`
	elseif grants.perks then
		return if #grants.perks > 1 then "All of them work from now on." else "It works from now on."
	elseif grants.revives then
		return "It waits for the next wave you lose."
	elseif grants.helperWins then
		return `Double base Training XP on your next {grants.helperWins} wins.`
	elseif grants.units then
		return `{Units.byId[grants.units[1]].name} joined your team!`
	elseif grants.celebration then
		return "The party is on! Everyone here gets extra Training XP."
	elseif grants.season then
		return "The premium track is open."
	elseif grants.cosmetics then
		return "Want to put it on now?"
	end
	return product.text
end

-- One shining card. Doesn't yield.
function Bought.show(skuId: string, options: Options?)
	local opts: Options = options or {}
	local product = Products.byId[skuId]
	local shown = Products.byId[product.giftOf or skuId]
	local receipt = if opts.friend then nil else newest(skuId)
	local gave = if receipt then receipt.gave else nil
	local tone = Theme.tone(Preview.tone(shown))
	local window = Kit.window({ size = Vector2.new(100, 100) });
	(window.body.Parent :: Frame).Visible = false
	local root = Kit.group(window.root, { Name = "Bought", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	local dark = Instance.new("Frame")
	dark.Name = "Dark"
	dark.Active = true
	dark.AnchorPoint = Vector2.new(0.5, 0.5)
	dark.BackgroundColor3 = tone.deep:Lerp(Theme.INK, 0.6)
	dark.BorderSizePixel = 0
	dark.Position = UDim2.fromScale(0.5, 0.5)
	dark.Size = UDim2.fromScale(3, 3)
	dark.Parent = root
	local rays =
		Kit.group(root, { Name = "Rays", Position = UDim2.fromOffset(480, 250), Size = UDim2.new(), ZIndex = 2 })
	for i = 1, 12 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.BackgroundColor3 = tone.base
		ray.BackgroundTransparency = 0.55
		ray.BorderSizePixel = 0
		ray.Size = UDim2.fromOffset(1500, if i % 2 == 0 then 26 else 54)
		ray.Parent = rays
	end
	Kit.Motion.loop(rays, function(t)
		for i, ray in rays:GetChildren() do
			(ray :: Frame).Rotation = i * 15 + t * 5
		end
	end)
	CosmeticFx.glow(rays, 760, tone.light, tone.base)

	Kit.heading(root, opts.title or (if opts.friend then "GIFT SENT!" else "IT'S YOURS!"), {
		Name = "Headline",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(480, 20),
		Size = UDim2.fromOffset(800, 60),
		TextSize = Theme.TITLE,
		TextColor3 = Theme.GOLD,
		outline = 4,
		ZIndex = 5,
	})
	local card = Kit.panel(root, {
		Name = "Card",
		edge = tone.light,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(480, 86),
		Size = UDim2.fromOffset(520, 304),
		ZIndex = 4,
	})
	Preview.new(card, shown.skuId, Vector2.new(504, 288), true, { Position = UDim2.fromOffset(8, 8) }, gave)
	Kit.plate(root, {
		Name = "ItemName",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(480, 374),
		text = string.upper(shown.name),
		tone = Preview.tone(shown),
		width = 460,
		height = 46,
		ZIndex = 6,
	})
	Kit.body(root, words(product, opts.friend, gave), {
		Name = "Words",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(480, 426),
		Size = UDim2.fromOffset(700, 26),
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
		fit = true,
	})

	local row = Kit.stack(root, {
		Name = "Buttons",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(480, 528),
		Size = UDim2.fromOffset(700, 60),
		across = true,
		alignX = "Center",
		gap = 14,
		ZIndex = 6,
	})
	local cosmetics = product.grants.cosmetics
	local unitId = (product.grants.units or {})[1]
	local main: { text: string, press: (Kit.Button) -> () }? = nil
	if opts.friend then
		main = nil
	elseif cosmetics and Equip.state(cosmetics) == "OFF" then
		main = {
			text = "PUT IT ON",
			press = function(button)
				if Equip.set(button, cosmetics, true) then
					window.close()
					Kit.toast("Looking good!", "good")
				end
			end,
		}
	elseif unitId and Screens.canOpen("Units") then
		main = {
			text = "SEE UNIT",
			press = function()
				Router.open("Units", { unitId = unitId })
			end,
		}
	elseif product.grants.season and Screens.canOpen("Season") then
		main = {
			text = "SEE REWARDS",
			press = function()
				Router.open("Season")
			end,
		}
	end
	local done = Kit.button(row, {
		Name = "Done",
		text = if main then "LATER" else "NICE!",
		kind = if main then "quiet" else "primary",
		Size = UDim2.fromOffset(200, 56),
		LayoutOrder = 1,
		onPress = window.close,
	})
	if main then
		Kit.focus(Kit.button(row, {
			Name = "PutOn",
			text = main.text,
			kind = "primary",
			Size = UDim2.fromOffset(260, 56),
			LayoutOrder = 2,
			onPress = main.press,
		}).root)
	else
		Kit.focus(done.root)
	end
	Kit.Motion.pop(card, 0.5, 0.3)
	Kit.Sound.play("purchase")
end

-- Never over a battle: it waits for the next screen.
local function flush()
	if Router.current() ~= "Battle" then
		local all = toShow
		toShow = {}
		for _, show in all do
			show()
		end
	end
end

local function check()
	if not Store.ready then
		return
	end
	for skuId, wait in waiting do
		if arrived(skuId, wait) then
			waiting[skuId] = nil
			if wait.arrived then
				task.spawn(wait.arrived)
			else
				table.insert(toShow, function()
					Bought.show(skuId, { friend = wait.friend })
				end)
			end
		end
	end
	flush()
end

-- Call before asking for the prompt.
function Bought.expect(skuId: string, wait: Wait?)
	local opts: Wait = wait or {}
	waiting[skuId] = { last = lastReceipt(skuId), friend = opts.friend, arrived = opts.arrived }
end

function Bought.forget(skuId: string)
	waiting[skuId] = nil
end

-- Roblox's prompt closed. `paid` is only a hint for what to say.
local function closed(robloxId: number, isPass: boolean, paid: boolean)
	for skuId, wait in waiting do
		local product = Products.byId[skuId]
		if product.robloxId ~= robloxId or (product.kind == "PASS") ~= isPass then
			continue
		elseif not paid then
			waiting[skuId] = nil
		else
			task.delay(SLOW, function()
				if waiting[skuId] == wait then
					Kit.toast("Roblox is still finishing up. Your item will show up soon.", "info")
				end
			end)
		end
	end
end

Store.on({ "commerce", "session" }, check)
Router.changed:connect(flush)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, paid)
	if player == Players.LocalPlayer then
		closed(passId, true, paid)
	end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, paid)
	if userId == (Players.LocalPlayer :: Player).UserId then
		closed(productId, false, paid)
	end
end)

return Bought
