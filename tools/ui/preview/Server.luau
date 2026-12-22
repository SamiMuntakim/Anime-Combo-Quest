--!strict
-- The server side of the preview: the real rules (Meta.run) on a preview
-- player, answered in the same process. Shop, gifts and battles get simple
-- stand-ins.

local Meta = require("../../../src/shared/Meta")
local MetaFixtures = require("../../../tests/lib/MetaFixtures")
local Products = require("../../../src/shared/Data/Products")
local Protocol = require("../../../src/shared/Net/Protocol")
local States = require("./States")
local Store = require("../../../src/shared/Meta/Domains/Store")
local Table = require("../../../src/shared/Meta/Table")
local Types = require("../../../src/shared/Meta/Types")

local Server = {}
Server.__index = Server

export type Server = typeof(setmetatable(
	{} :: {
		state: States.State,
		ctx: Types.Ctx,
		requests: { { name: string, args: any, result: Types.Result } }, -- everything asked, in order
		sales: number, -- test purchases made
		failWith: string?, -- answer every action with this error
		battle: any,
		-- Answers Shop.prompt and Gift.prompt instead, to act out a real prompt.
		prompt: ((name: string, args: any) -> Types.Result)?,
	},
	Server
))

-- Stand-in live prices: only here, never in the client.
local function price(product: any): number
	return product.basePrice or product.testPrice or 49
end

function Server.new(state: States.State): Server
	local ctx = MetaFixtures.ctx({ now = state.now, flags = state.flags, passes = state.passes })
	ctx.serverXpMult = if state.celebration then 1.5 else 1
	return setmetatable({
		state = state,
		ctx = ctx,
		requests = {},
		sales = 0,
		failWith = nil :: string?,
		battle = nil :: any,
		prompt = nil :: any,
	}, Server)
end

local function session(self: Server, now: number): Protocol.Session
	return {
		serverNow = now,
		flags = self.state.flags,
		passes = self.state.passes,
		trials = self.state.trials or {},
		previewUnits = false,
		isStudio = true,
		serverXpMult = self.ctx.serverXpMult,
		celebration = self.state.celebration,
		disabledArt = {},
		policy = { ready = true, paidRandomRestricted = false, paidTrading = true, ads = true },
	}
end

function Server.fullSync(self: Server, now: number): Protocol.Sync
	return { full = true, sections = Table.clone(self.state.profile :: any), session = session(self, now) }
end

local HANDLERS: { [string]: (self: Server, world: any, args: any) -> Types.Result } = {
	["Session.hello"] = function(self, world)
		world:sync(self:fullSync(world:now()))
		return { ok = true, data = {} }
	end,
	["Shop.prices"] = function()
		local prices = {}
		for skuId, product in Products.byId :: any do
			prices[skuId] = price(product)
		end
		return { ok = true, data = prices }
	end,
	-- What Studio does without Roblox ids: the purchase goes through right away.
	["Shop.prompt"] = function(self, world, args)
		if self.prompt then
			return self.prompt("Shop.prompt", args)
		end
		local product = Products.byId[args.skuId]
		local allowed = Store.canBuy(self.state.profile, session(self, world:now()) :: any, args.skuId)
		if not allowed.ok then
			return allowed
		elseif product.kind == "PASS" then
			self.state.passes[args.skuId] = true
			if self.state.trials then
				self.state.trials[args.skuId] = nil
			end
			world:sync({ session = session(self, world:now()) })
			return allowed
		end
		self.sales += 1
		return self:run(world, "Store.grantPurchase", {
			purchaseId = `test-{self.sales}`,
			skuId = args.skuId,
			robux = product.basePrice,
		}, false)
	end,
	["Gift.recipients"] = function()
		return {
			ok = true,
			data = { { userId = 2, name = "MoonRunner" }, { userId = 3, name = "TeaDragon" } },
		}
	end,
	["Gift.prompt"] = function(self, world, args)
		if self.prompt then
			return self.prompt("Gift.prompt", args)
		end
		self.sales += 1
		return self:run(world, "Store.recordGift", {
			purchaseId = `test-{self.sales}`,
			skuId = args.skuId,
			robux = Products.byId[args.skuId].basePrice,
		}, false)
	end,
	["Battle.begin"] = function(self, _, args)
		local result = Meta.run(self.state.profile, self.ctx, "Stages.begin", { stageId = args.stageId, seed = 7 })
		if result.ok then
			self.battle = result.data
			result.data.battleId = "preview-battle"
		end
		return result
	end,
	-- Every preview battle is a clean win.
	["Battle.finish"] = function(self, world)
		if not self.battle then
			return { ok = false, err = "BATTLE_NOT_FOUND" }
		end
		local outcome = { won = true, maxCombo = 16, chases = 6, alliesLost = 0, rounds = 3 }
		local args = table.clone(outcome) :: any
		args.stageId = self.battle.stageId
		local result = self:run(world, "Stages.settle", args, false)
		if result.ok then
			for key, value in outcome do
				result.data[key] = value
			end
		end
		return result
	end,
	["Battle.abandon"] = function()
		return { ok = true, data = {} }
	end,
}

function Server.run(self: Server, world: any, name: string, args: any, fromClient: boolean): Types.Result
	self.ctx.now = math.floor(world:now())
	local result, changed = Meta.run(self.state.profile, self.ctx, name, args, fromClient)
	if #changed > 0 then
		local sections = {}
		for _, section in changed do
			sections[section] = Table.clone((self.state.profile :: any)[section])
		end
		world:sync({ sections = sections })
	end
	return result
end

function Server.handle(self: Server, world: any, name: string, args: any): Types.Result
	local result: Types.Result
	if HANDLERS[name] then
		result = HANDLERS[name](self, world, args)
	elseif self.failWith then
		result = { ok = false, err = self.failWith }
	else
		result = self:run(world, name, Table.clone(args), true)
	end
	table.insert(self.requests, { name = name, args = args, result = result })
	return Table.clone(result :: any)
end

return Server
