--!strict
-- Robux: prompts, receipts, passes, live prices, gifts, refunds and the server
-- celebration. The order of steps for a purchase is in Lib/Receipts, what it
-- gives is in Meta/Purchases.
--
-- ProcessReceipt is used on purpose instead of the newer BindReceiptHandler:
-- its handler may not yield, and we wait for the player's save.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Products = require(ReplicatedStorage.Shared.Data.Products)
local Store = require(ReplicatedStorage.Shared.Meta.Domains.Store)
local Table = require(ReplicatedStorage.Shared.Meta.Table)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local AnalyticsService = require("./AnalyticsService")
local LiveConfig = require("./LiveConfig")
local PolicyGate = require("./PolicyGate")
local Receipts = require("../Lib/Receipts")
local SessionService = require("./SessionService")

type Result = Types.Result
type ProductDef = Products.ProductDef
type Prompt = { id: string, friendId: number, at: number }

local IS_STUDIO = RunService:IsStudio()
local ATTEMPTS = 3 -- for one Roblox call
local RECEIPT_ATTEMPTS = 3 -- for a whole receipt; after that Roblox sends it again later
local SESSION_WAIT = 120 -- receipts can arrive before the save has loaded
local PASS_SECONDS = 5 * 60 -- how often passes are checked again
local PRICE_SECONDS = 10 * 60
local CONFIRM_MIN, CONFIRM_MAX = 0.7, 120 -- seconds between "are you sure?" and the second tap
local PROMPT_OPEN = 10 * 60 -- a gift prompt we never heard back from is closed by then
local XP_MULT = 1.5
local SMALLEST_CREDIT = 30 -- seconds of celebration worth carrying over
-- Where the game may say a prompt came from. Anything else counts as "other".
local PLACEMENTS = {
	plaza = true,
	shop = true,
	summon = true,
	units = true,
	gear = true,
	pets = true,
	season = true,
	profile = true,
	waves = true,
}

local CommerceService = {}

local prices: { [string]: number } = {} -- SKU -> Robux
local spent: { [Player]: number } = {} -- Robux this session
local confirming: { [Player]: { skuId: string, at: number } } = {}
-- The gift prompt each player has open, by "buyer:product".
local prompts: { [Player]: { [string]: Prompt } } = {}
local placements: { [Player]: { [string]: string } } = {} -- SKU -> where its last prompt was opened
local testPasses: { [Player]: { [string]: boolean } } = {} -- Studio
local working: { [string]: boolean } = {} -- purchase ids being handled right now

local function err(code: string): Result
	return { ok = false, err = code }
end

local function now(): number
	return math.floor(workspace:GetServerTimeNow())
end

-- A Roblox call with a few retries.
local function attempt(call: () -> any): (boolean, any)
	local ok, value
	for i = 1, ATTEMPTS do
		ok, value = pcall(call)
		if ok then
			return true, value
		elseif i < ATTEMPTS then
			task.wait(2 ^ (i - 1))
		end
	end
	return false, value
end

-- For analytics. A purchase we never prompted for came from Roblox's own page,
-- or was paid for on an earlier visit.
local function placementOf(player: Player, skuId: string): string
	local mine = placements[player]
	return mine and mine[skuId] or "unknown"
end

local function remember(player: Player, skuId: string, placement: string)
	placements[player] = placements[player] or {}
	placements[player][skuId] = placement
	AnalyticsService.event(player, "shop_prompt", { sku = skuId, placement = placement })
end

---------------------------------------------------------------------------
-- Saved outside profiles
---------------------------------------------------------------------------

type Disk = {
	read: (key: string) -> (boolean, any),
	-- `change` returns the new value, or nil to leave it as it is.
	update: (key: string, change: (old: any) -> any) -> (boolean, any),
	remove: (key: string) -> boolean,
}

-- In Studio without DataStore access it all stays in memory.
local function open(name: string): Disk
	local real: DataStore? = nil
	local memory: { [string]: any }? = nil
	local function store(): DataStore?
		if not real and not memory then
			local ok = pcall(function()
				local found = DataStoreService:GetDataStore(if IS_STUDIO then `Studio{name}` else name)
				if IS_STUDIO then
					found:GetAsync("probe")
				end
				real = found
			end)
			if not ok and IS_STUDIO then
				memory = {}
			end
		end
		return real
	end
	return {
		read = function(key)
			local data = store()
			if memory then
				return true, Table.clone(memory[key])
			elseif not data then
				return false, nil
			end
			return attempt(function()
				return (data:GetAsync(key)) -- only the value
			end)
		end,
		update = function(key, change)
			local data = store()
			if memory then
				local new = change(Table.clone(memory[key]))
				memory[key] = if new == nil then memory[key] else new
				return true, Table.clone(memory[key])
			elseif not data then
				return false, nil
			end
			return attempt(function()
				return (data:UpdateAsync(key, function(old)
					return change(old)
				end))
			end)
		end,
		remove = function(key)
			local data = store()
			if memory then
				memory[key] = nil
				return true
			elseif not data then
				return false
			end
			return (attempt(function()
				return (data:RemoveAsync(key))
			end))
		end,
	}
end

local archive = open("Purchases") -- purchase id -> Receipts.Record, kept forever
local intents = open("GiftIntents") -- "buyer:product" -> Receipts.Gifts
local refunds = open("Refunds") -- user id -> { [purchase id]: true }, written by the refund webhook
local credits = open("CelebrationCredits") -- user id -> seconds cut off by a closing server

---------------------------------------------------------------------------
-- Server celebration
---------------------------------------------------------------------------

type Party = { buyerId: number, fromName: string, seconds: number }

local parties: { Party } = {} -- the first one is running
local partyEndsAt = 0 -- when the first one ends

local function publishParty()
	local first = parties[1]
	if not first then
		SessionService.setServerXp(1, nil)
		return
	end
	local endsAt = partyEndsAt
	for i = 2, #parties do
		endsAt += parties[i].seconds
	end
	SessionService.setServerXp(XP_MULT, { fromName = first.fromName, endsAt = endsAt })
end

local function runParties()
	while #parties > 0 do
		partyEndsAt = now() + parties[1].seconds
		publishParty()
		SessionService.notify(nil, {
			kind = "CELEBRATION",
			text = `{parties[1].fromName} started a celebration! 1.5x Training XP for everyone.`,
		})
		while now() < partyEndsAt do
			task.wait(1)
		end
		table.remove(parties, 1)
	end
	publishParty()
end

-- Something already paid for always gets its turn, even past the queue limit.
local function celebrate(player: Player, seconds: number)
	table.insert(parties, { buyerId = player.UserId, fromName = player.DisplayName, seconds = seconds })
	if #parties == 1 then
		task.spawn(runParties)
	else
		publishParty()
	end
end

local function celebrationNow(): { fromName: string, endsAt: number }?
	if #parties == 0 then
		return nil
	end
	local endsAt = partyEndsAt
	for i = 2, #parties do
		endsAt += parties[i].seconds
	end
	return { fromName = parties[1].fromName, endsAt = endsAt }
end

-- The server is closing: time nobody got to use goes back to whoever paid.
local function saveCredits()
	local left: { [number]: number } = {}
	for i, party in parties do
		local seconds = if i == 1 then math.max(0, partyEndsAt - now()) else party.seconds
		left[party.buyerId] = (left[party.buyerId] or 0) + seconds
	end
	local waiting = 0
	for buyerId, seconds in left do
		if seconds >= SMALLEST_CREDIT then
			waiting += 1
			task.spawn(function()
				credits.update(tostring(buyerId), function(old)
					return (old or 0) + seconds
				end)
				waiting -= 1
			end)
		end
	end
	while waiting > 0 do
		task.wait()
	end
end

local function useCredits(player: Player)
	local key = tostring(player.UserId)
	local ok, seconds = credits.read(key)
	-- Removed first: a crash here loses a few minutes instead of repeating them.
	if ok and type(seconds) == "number" and credits.remove(key) and SessionService.get(player) then
		celebrate(player, seconds)
	end
end

---------------------------------------------------------------------------
-- Passes
---------------------------------------------------------------------------

-- Asks Roblox which passes are active. A pass we get no answer for keeps its
-- last known state, and nothing is taken off on a guess.
local function checkPasses(player: Player)
	local found: { [string]: { active: boolean, trial: boolean } } = {}
	local complete = true
	for _, skuId in Products.passes do
		local product = Products.byId[skuId]
		if product.robloxId == 0 then
			local owned = testPasses[player] ~= nil and testPasses[player][skuId] == true
			found[skuId] = { active = owned, trial = false }
			continue
		end
		local ok, info = attempt(function()
			return MarketplaceService:GetPassOwnershipAsync(player, product.robloxId)
		end)
		if ok and type(info) == "table" then
			local active = info.Active == true or info.Owned == true
			found[skuId] = { active = active, trial = active and info.Owned ~= true }
		else
			complete = false
		end
	end

	local session = SessionService.get(player)
	if not session then
		return
	end
	local passes = table.clone(session.passes)
	local trials = table.clone(session.trials)
	for skuId, state in found do
		passes[skuId] = state.active
		trials[skuId] = if state.trial then true else nil
	end
	if not Table.equal(passes, session.passes) or not Table.equal(trials, session.trials) then
		SessionService.setPasses(player, passes, trials)
	end
	if complete then
		SessionService.setPassesKnown(player)
		SessionService.run(player, "Store.syncPasses", {})
	end
end

local function onPassPrompt(player: Player, passId: number, purchased: boolean)
	if not purchased then
		return
	end
	for _, skuId in Products.passes do
		local product = Products.byId[skuId]
		if product.robloxId ~= passId then
			continue
		end
		-- The event is only a hint; Roblox's answer decides. It can lag a little.
		for _ = 1, ATTEMPTS do
			checkPasses(player)
			local session = SessionService.get(player)
			if not session then
				return
			elseif session.passes[skuId] and not session.trials[skuId] then
				local price = prices[skuId] or product.basePrice
				spent[player] = (spent[player] or 0) + price
				AnalyticsService.event(player, "purchase_granted", {
					sku = skuId,
					placement = placementOf(player, skuId),
					value = price,
				})
				return
			end
			task.wait(2)
		end
	end
end

---------------------------------------------------------------------------
-- Receipts and refunds
---------------------------------------------------------------------------

local function receiptOf(profile: Types.Profile, purchaseId: string): Types.Receipt?
	for _, receipt in profile.commerce.receipts do
		if receipt.purchaseId == purchaseId then
			return receipt
		end
	end
	return nil
end

local function sendRefunds(record: Receipts.Record, purchaseId: string): boolean
	local sent = true
	for _, target in Receipts.refundTargets(record) do
		sent = SessionService.sendMessage(target.userId, {
			kind = "REFUND",
			purchaseId = purchaseId,
			skuId = target.skuId,
			at = if target.at then tostring(target.at) else nil,
		}) and sent
	end
	return sent
end

-- Keys may have 50 characters, and some skuIds are too long for that. Products
-- not made on Roblox yet have no number of their own.
local function intentKey(buyerId: number, product: ProductDef): string
	local number = if product.robloxId > 0
		then tostring(product.robloxId)
		else `n{table.find(Products.order, product.skuId)}`
	return `{buyerId}:{number}`
end

local function waitForSession(player: Player): boolean
	local deadline = os.clock() + SESSION_WAIT
	while not SessionService.get(player) do
		if player.Parent ~= Players or os.clock() > deadline then
			return false
		end
		task.wait(0.5)
	end
	return true
end

-- Runs one purchase to the end. True only when it is saved for good.
local function settle(player: Player, product: ProductDef, purchaseId: string, robux: number): boolean
	if not waitForSession(player) then
		return false
	end
	if not product.giftOf then
		if product.gemFree and not PolicyGate.wait(player) then
			return false -- which version they get depends on it
		elseif product.grants.perks then
			checkPasses(player) -- a pass they already have becomes vouchers
		end
	end
	if working[purchaseId] then
		return false
	end
	working[purchaseId] = true

	local function apply(action: string): number?
		local result = SessionService.run(player, action, {
			purchaseId = purchaseId,
			skuId = product.skuId,
			robux = robux,
			placement = placementOf(player, product.skuId),
		})
		if not result.ok then
			warn(`[CommerceService] {action} {product.skuId} refused: {result.err}`)
			return nil
		end
		if not result.data.duplicate then
			spent[player] = (spent[player] or 0) + robux
			if result.data.celebration then
				celebrate(player, result.data.celebration)
			end
		end
		local session = SessionService.get(player)
		local receipt = if session then receiptOf(session.profile, purchaseId) else nil
		return if receipt then receipt.at else nil
	end

	local key = intentKey(player.UserId, product)
	local io: Receipts.Io = {
		readArchive = function()
			return archive.read(purchaseId)
		end,
		updateArchive = function(change)
			local ok, record = archive.update(purchaseId, change)
			return if ok then record else nil
		end,
		claimGift = function()
			local gift: Receipts.Gift? = nil
			local ok = intents.update(key, function(old)
				local new
				new, gift = Receipts.claim(old, purchaseId)
				return new
			end)
			return ok, gift
		end,
		settleGift = function()
			intents.update(key, function(old)
				return Receipts.settle(old, purchaseId)
			end)
		end,
		grant = function()
			return apply("Store.grantPurchase")
		end,
		recordGift = function()
			return apply("Store.recordGift")
		end,
		confirmSaved = function()
			return SessionService.confirmSaved(player, function(profile)
				return receiptOf(profile, purchaseId) ~= nil
			end)
		end,
		sendGift = function(friendId, fromName)
			return SessionService.sendMessage(friendId, {
				kind = "GIFT",
				purchaseId = purchaseId,
				skuId = product.skuId,
				fromName = fromName,
			})
		end,
		refund = function(record)
			sendRefunds(record, purchaseId)
		end,
	}
	local purchase: Receipts.Purchase = {
		buyerId = player.UserId,
		skuId = product.skuId,
		itemSku = product.giftOf or product.skuId,
		isGift = product.giftOf ~= nil,
		robux = robux,
	}

	local granted = false
	for i = 1, RECEIPT_ATTEMPTS do
		local ok, outcome, step = pcall(Receipts.process, purchase, io)
		granted = ok and outcome == "GRANTED"
		if granted or player.Parent ~= Players then
			break
		end
		warn(`[CommerceService] {product.skuId} not settled yet: {if ok then step else outcome}`)
		task.wait(2 ^ i)
	end
	working[purchaseId] = nil
	return granted
end

local function processReceipt(info: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local product = Products.byProductId[info.ProductId]
	if not product then
		warn(`[CommerceService] no product has Roblox id {info.ProductId}`)
	elseif player and settle(player, product, tostring(info.PurchaseId), info.CurrencySpent or 0) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Takes back a refunded developer product, for a player who may be offline or
-- on another server. Safe to call twice, and before the purchase itself
-- arrives. Passes don't need it: Roblox takes those back and we ask live.
function CommerceService.refund(userId: number, purchaseId: string): Result
	local wrongPlayer = false
	local ok, record = archive.update(purchaseId, function(old)
		wrongPlayer = old ~= nil and old.buyerId ~= userId
		return if wrongPlayer then nil else Receipts.refunded(old, userId, now())
	end)
	if wrongPlayer then
		return err("WRONG_PLAYER")
	elseif not ok or not record then
		return err("TRY_AGAIN")
	elseif not sendRefunds(record, purchaseId) then
		return err("TRY_AGAIN")
	end
	return { ok = true, data = { purchaseId = purchaseId } }
end

-- Refunds the webhook left for this player.
local function applyRefunds(player: Player)
	local key = tostring(player.UserId)
	local ok, waiting = refunds.read(key)
	if not ok or type(waiting) ~= "table" then
		return
	end
	local done: { [string]: boolean } = {}
	for purchaseId in waiting do
		local result = CommerceService.refund(player.UserId, purchaseId)
		if result.ok or result.err == "WRONG_PLAYER" then
			done[purchaseId] = true
		end
	end
	if next(done) then
		refunds.update(key, function(old)
			for purchaseId in done do
				if old then
					old[purchaseId] = nil
				end
			end
			return old
		end)
	end
end

---------------------------------------------------------------------------
-- Prices and prompts
---------------------------------------------------------------------------

local function loadPrices()
	for _, skuId in Products.order do
		local product = Products.byId[skuId]
		if product.robloxId == 0 then
			prices[skuId] = if IS_STUDIO then product.basePrice else nil
			continue
		end
		local ok, info = attempt(function()
			return MarketplaceService:GetProductInfoAsync(
				product.robloxId,
				if product.kind == "PASS" then Enum.InfoType.GamePass else Enum.InfoType.Product
			)
		end)
		if ok and type(info) == "table" then
			prices[skuId] = if info.IsForSale ~= false then info.PriceInRobux else nil
		end
	end
end

-- Prices as Roblox tells this server. A player's own price can be lower
-- (region, Roblox Plus); only their client can ask for that one.
function CommerceService.prices(): Result
	return { ok = true, data = table.clone(prices) }
end

local function shopContext(ctx: Types.Ctx): Store.ShopCtx
	return {
		now = ctx.now,
		flags = ctx.flags,
		passes = ctx.passes,
		trials = ctx.trials,
		restricted = ctx.restricted,
		policyPending = ctx.policyPending,
		isStudio = IS_STUDIO,
		disabled = LiveConfig.disabledProducts(),
		disabledArt = LiveConfig.disabledArt(),
		celebration = celebrationNow(),
	}
end

-- The session spending guard. The first request past the line is refused with
-- CONFIRM_SPEND; asking for the same thing again is the confirmation.
local function checkSpending(player: Player, product: ProductDef): string?
	local last = confirming[player]
	local waited = if last and last.skuId == product.skuId then os.clock() - last.at else -1
	local confirmed = waited >= CONFIRM_MIN and waited <= CONFIRM_MAX
	local price = prices[product.skuId] or product.basePrice
	local refused = Store.spendCheck(spent[player] or 0, price, confirmed)
	if refused == "CONFIRM_SPEND" and (waited < 0 or waited > CONFIRM_MAX) then
		confirming[player] = { skuId = product.skuId, at = os.clock() }
	elseif not refused then
		confirming[player] = nil
	end
	return refused
end

-- Studio only: products that don't exist on Roblox yet are given straight away,
-- through the same steps as a real purchase.
local function testPurchase(player: Player, product: ProductDef)
	if product.kind == "PASS" then
		testPasses[player] = testPasses[player] or {}
		testPasses[player][product.skuId] = true
		checkPasses(player)
	else
		settle(player, product, `test-{HttpService:GenerateGUID(false)}`, product.basePrice)
	end
end

local function openPrompt(player: Player, product: ProductDef): Result
	if product.robloxId == 0 then
		if not IS_STUDIO then
			return err("NOT_AVAILABLE")
		end
		task.spawn(testPurchase, player, product)
	else
		local ok = pcall(function()
			if product.kind == "PASS" then
				MarketplaceService:PromptGamePassPurchase(player, product.robloxId)
			else
				MarketplaceService:PromptProductPurchase(player, product.robloxId)
			end
		end)
		if not ok then
			return err("TRY_AGAIN")
		end
	end
	return { ok = true, data = { skuId = product.skuId } }
end

-- `placement` is where in the game the button was, for analytics.
function CommerceService.prompt(player: Player, skuId: string, placement: string): Result
	local session, ctx = SessionService.get(player), SessionService.ctx(player)
	if not session or not ctx then
		return err("NOT_READY")
	end
	local allowed = Store.canBuy(session.profile, shopContext(ctx), skuId)
	if not allowed.ok then
		return allowed
	end
	local product = Products.byId[skuId]
	local refused = checkSpending(player, product)
	if refused then
		return err(refused)
	end
	remember(player, skuId, if PLACEMENTS[placement] then placement else "other")
	return openPrompt(player, product)
end

---------------------------------------------------------------------------
-- Gifts
---------------------------------------------------------------------------

-- Players in this server who can be given something.
function CommerceService.giftRecipients(player: Player): Result
	local out = {}
	for _, other in Players:GetPlayers() do
		local session = SessionService.get(other)
		if other ~= player and session and not session.profile.settings.refuseGifts and PolicyGate.get(other).ready then
			table.insert(out, { userId = other.UserId, name = other.DisplayName })
		end
	end
	return { ok = true, data = out }
end

local function regionsAllow(buyer: Player, friend: Player): string?
	local ok, levels = attempt(function()
		return MarketplaceService:GetUsersPriceLevelsAsync({ buyer.UserId, friend.UserId })
	end)
	if not ok or type(levels) ~= "table" then
		return if IS_STUDIO then nil else "TRY_AGAIN"
	end
	local byUser: { [number]: number } = {}
	for _, entry in levels do
		byUser[entry.UserId] = entry.PriceLevel
	end
	return if Receipts.priceLevelsAllow(byUser[buyer.UserId], byUser[friend.UserId]) then nil else "GIFT_REGION"
end

-- `skuId` is the gift product, or the item it gives.
function CommerceService.giftPrompt(player: Player, skuId: string, userId: number): Result
	local giftSku = Products.giftFor[skuId] or skuId
	local friend = Players:GetPlayerByUserId(userId)
	local ctx = SessionService.ctx(player)
	local friendSession = if friend then SessionService.get(friend) else nil
	local friendCtx = if friend then SessionService.ctx(friend) else nil
	if not ctx then
		return err("NOT_READY")
	elseif friend == player then
		return err("BAD_ARGS")
	elseif not friend or not friendSession or not friendCtx then
		return err("FRIEND_NOT_HERE")
	elseif ctx.policyPending or friendCtx.policyPending then
		return err("NOT_AVAILABLE")
	end
	-- By the friend's rules: what they own, and what Roblox allows them.
	local allowed = Store.canGift(friendSession.profile, shopContext(friendCtx), giftSku, ctx.restricted)
	if not allowed.ok then
		return allowed
	end
	local product = Products.byId[giftSku]
	local refused = checkSpending(player, product) or regionsAllow(player, friend)
	if refused then
		return err(refused)
	end

	-- Two prompts for different friends at once: nobody could tell which was paid.
	local key = intentKey(player.UserId, product)
	local mine = prompts[player] or {}
	prompts[player] = mine
	local open = mine[key]
	if open and open.friendId ~= friend.UserId and os.clock() - open.at < PROMPT_OPEN then
		return err("GIFT_PENDING")
	end
	-- Saved before the prompt, so the payment always finds its friend.
	local id = HttpService:GenerateGUID(false)
	mine[key] = { id = id, friendId = friend.UserId, at = os.clock() }
	local ok = intents.update(key, function(old)
		return Receipts.open(old, id, friend.UserId, player.DisplayName, now())
	end)
	if not ok then
		mine[key] = open
		return err("TRY_AGAIN")
	end
	remember(player, giftSku, "gift")
	local prompted = openPrompt(player, product)
	if not prompted.ok then
		mine[key] = open
		intents.update(key, function(old)
			return Receipts.cancel(old, id)
		end)
	end
	return prompted
end

-- The prompt is closed: another friend can have their turn. Gifts from earlier
-- prompts stay, as their payment may still be on the way. `purchased` is only a
-- hint, so nothing is granted here.
local function onProductPrompt(userId: number, productId: number, purchased: boolean)
	local product = Products.byProductId[productId]
	local player = Players:GetPlayerByUserId(userId)
	local mine = if player then prompts[player] else nil
	if not product or not product.giftOf or not mine then
		return
	end
	local key = intentKey(userId, product)
	local prompt = mine[key]
	mine[key] = nil
	if prompt then
		intents.update(key, function(old)
			return if purchased then Receipts.markPaid(old, prompt.id) else Receipts.cancel(old, prompt.id)
		end)
	end
end

---------------------------------------------------------------------------

local function onReady(player: Player)
	checkPasses(player)
	applyRefunds(player)
	useCredits(player)
end

-- Call before SessionService.start: messages can arrive as soon as a save loads.
function CommerceService.start()
	SessionService.onMessage("GIFT", function(player, message)
		return SessionService.run(player, "Store.grantPurchase", {
			purchaseId = message.purchaseId,
			skuId = message.skuId,
			robux = 0, -- the friend paid
			fromName = message.fromName,
		}).ok
	end)
	SessionService.onMessage("REFUND", function(player, message)
		local result = SessionService.run(player, "Store.refundPurchase", {
			purchaseId = message.purchaseId,
			skuId = message.skuId,
			at = message.at,
		})
		if result.ok and #result.data.review > 0 then
			warn(`[CommerceService] refund {message.purchaseId}: {table.concat(result.data.review, "; ")}`)
		end
		if result.ok and #result.data.passes > 0 then
			task.spawn(checkPasses, player) -- takes off their looks, unless Roblox says it is owned too
		end
		return result.ok
	end)
	SessionService.onReady(onReady)

	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassPrompt)
	MarketplaceService.PromptProductPurchaseFinished:Connect(onProductPrompt)
	Players.PlayerRemoving:Connect(function(player)
		spent[player] = nil
		confirming[player] = nil
		placements[player] = nil
		prompts[player] = nil
		testPasses[player] = nil
	end)
	game:BindToClose(saveCredits)

	task.spawn(function()
		while true do
			loadPrices()
			task.wait(PRICE_SECONDS)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(PASS_SECONDS)
			for _, player in Players:GetPlayers() do
				if SessionService.get(player) then
					checkPasses(player)
					applyRefunds(player)
				end
			end
		end
	end)
end

return CommerceService
