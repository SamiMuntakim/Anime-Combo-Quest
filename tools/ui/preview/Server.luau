--!strict
-- The server side of the preview: the real rules (Meta.run) on a preview
-- player, answered in the same process. Shop, gifts and battles get simple
-- stand-ins.

local Arena = require("../../../src/shared/Meta/Domains/Arena")
local Crowd = require("./Crowd")
local Guildhall = require("./Guildhall")
local Market = require("./Market")
local Meta = require("../../../src/shared/Meta")
local MetaFixtures = require("../../../tests/lib/MetaFixtures")
local Party = require("./Party")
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
		market: { any }, -- other players' stalls
		party: Party.Party, -- the raids
		guilds: Guildhall.Guildhall,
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
	ctx.restricted = state.restricted == true
	ctx.serverXpMult = if state.celebration then 1.5 else 1
	local self: Server = setmetatable({
		state = state,
		ctx = ctx,
		requests = {},
		sales = 0,
		failWith = nil :: string?,
		battle = nil :: any,
		market = Market.cards(state.now),
		party = nil :: any,
		guilds = nil :: any,
		prompt = nil :: any,
	}, Server)
	self.party = Party.new(self)
	self.guilds = Guildhall.new(self)
	return self
end

-- Bought ones and gifted ones, as on the real server.
local function passes(self: Server): { [string]: boolean }
	local out = table.clone(self.state.passes)
	for skuId in self.state.profile.commerce.perks do
		out[skuId] = true
	end
	return out
end

local function session(self: Server, now: number): Protocol.Session
	return {
		serverNow = now,
		flags = self.state.flags,
		passes = passes(self),
		trials = self.state.trials or {},
		previewUnits = false,
		testPurchases = true,
		serverXpMult = self.ctx.serverXpMult,
		celebration = self.state.celebration,
		disabledArt = {},
		disabledProducts = self.state.disabledProducts or {},
		policy = { ready = true, paidRandomRestricted = self.ctx.restricted, paidTrading = true, ads = true },
	}
end

local function shopCtx(self: Server, now: number): Store.ShopCtx
	return {
		now = math.floor(now),
		flags = self.state.flags,
		passes = passes(self),
		trials = self.state.trials,
		restricted = self.ctx.restricted,
		testPurchases = true,
		disabled = self.state.disabledProducts,
		celebration = self.state.celebration,
	}
end

function Server.fullSync(self: Server, now: number): Protocol.Sync
	return { full = true, sections = Table.clone(self.state.profile :: any), session = session(self, now) }
end

local HANDLERS: { [string]: (self: Server, world: any, args: any) -> Types.Result } = {
	["Session.hello"] = function(self, world)
		world:sync(self:fullSync(world:now()))
		self.party:start(world)
		self.guilds:publish(world)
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
		local allowed = Store.canBuy(self.state.profile, shopCtx(self, world:now()), args.skuId)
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
			placement = args.placement,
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
	["Leaders.top"] = function(_, _, args)
		local rows = {}
		for i = 1, 50 do
			local score = if args.board == "waves"
				then 260 - i * 4
				elseif args.board == "arena" then 2320 - i * 22
				else 60 - i // 2
			rows[i] = { userId = 1000 + i, name = Crowd.NAMES[i % #Crowd.NAMES + 1], score = score }
		end
		return { ok = true, data = { rows = rows } }
	end,
	["Arena.find"] = function(self, world)
		return self:run(
			world,
			"Arena.setOpponents",
			{ userId = 1, cards = States.arenaCards(self.state.profile) },
			false
		)
	end,
	["Arena.spar"] = function(_, _, args)
		return { ok = true, data = { stageId = `arena-spar-{args.userId}` } }
	end,
	["Battle.begin"] = function(self, world, args)
		if string.find(args.stageId, "^arena%-") then
			local result = self:arenaBattle(world, args.stageId, "preview-battle", 7)
			self.battle = if result.ok then result.data else nil
			return result
		elseif string.find(args.stageId, "^raid%-") then
			local result = self.party:begin(world, args.stageId, "preview-battle", 7)
			self.battle = if result.ok then result.data else nil
			return result
		elseif string.find(args.stageId, "^guild%-") then
			local result = self:run(world, "Guild.begin", { battleId = "preview-battle", seed = 7 }, false)
			self.battle = if result.ok then result.data else nil
			return result
		elseif string.find(args.stageId, "^trial%-") then
			local result =
				self:run(world, "Trials.begin", { stageId = args.stageId, battleId = "preview-battle" }, false)
			self.battle = if result.ok then result.data else nil
			return result
		end
		if string.find(args.stageId, "^margin%-") then
			local with = { stageId = args.stageId, battleId = "preview-battle", seed = 7 }
			local result = self:run(world, "Margins.begin", with, false)
			self.battle = if result.ok then result.data else nil
			return result
		end
		if string.find(args.stageId, "^hero%-") then
			local with = { stageId = args.stageId, battleId = "preview-battle", seed = 7 }
			local result = self:run(world, "HeroStories.begin", with, false)
			self.battle = if result.ok then result.data else nil
			return result
		end
		local result = Meta.run(self.state.profile, self.ctx, "Stages.begin", { stageId = args.stageId, seed = 7 })
		if result.ok then
			self.battle = result.data
			result.data.battleId = "preview-battle"
		elseif (result :: any).err == "WAVE_SPENT" then
			self:run(world, "Stages.forfeit", {}, false)
		end
		return result
	end,
	-- Every preview battle is a clean win.
	["Battle.finish"] = function(self, world, args)
		if not self.battle then
			return { ok = false, err = "BATTLE_NOT_FOUND" }
		end
		local outcome = { won = true, maxCombo = 16, chases = 6, alliesLost = 0, rounds = 3 }
		local inputs = args.inputs
		args = table.clone(outcome) :: any
		args.stageId = self.battle.stageId
		local mode, result = self.battle.mode, nil :: any
		if not mode then
			args.team = {}
			for i, unit in self.battle.teamA do
				args.team[i] = unit.defId
			end
			result = self:run(world, "Stages.settle", args, false)
		elseif mode.kind == "RAID" then
			args.damage = mode.hp // 3
			result = self.party:settle(world, self.battle, args)
		elseif mode.kind == "GUILD" then
			result = self.guilds:settle(world, self.battle, 24680, outcome)
		elseif mode.kind == "SPAR" then
			result = { ok = true, data = { stageId = self.battle.stageId } }
		elseif mode.kind == "HERO_STORY" then
			result = self:run(world, "HeroStories.settle", { stageId = self.battle.stageId, won = true }, false)
		elseif mode.kind == "MARGIN" then
			result = self:run(world, "Margins.settle", {
				battleId = self.battle.battleId,
				won = true,
				chases = outcome.chases,
				rounds = outcome.rounds,
				hp = { 0.8, 0.55, 0.2, 0 },
			}, false)
		elseif mode.kind == "TRIAL" then
			-- Judged for real: solved only if the inputs do it.
			result = self:run(world, "Trials.settle", { stageId = self.battle.stageId, inputs = inputs }, false)
		else
			args.battleId, args.inputs = self.battle.battleId, {}
			args.stageId, args.alliesLost = nil, nil
			result = self:run(world, "Arena.settle", args, false)
		end
		if result.ok then
			for key, value in outcome do
				result.data[key] = value
			end
		end
		return result
	end,
	["Battle.abandon"] = function(self, world)
		if not self.battle then
			return { ok = true, data = {} }
		end
		return self:run(world, "Stages.leave", { stageId = self.battle.stageId }, false)
	end,
}

-- An Arena battle, with the player's own defence as the one to spar with.
function Server.arenaBattle(self: Server, world: any, stageId: string, battleId: string, seed: number): Types.Result
	local p = self.state.profile
	if string.find(stageId, "^arena%-spar") then
		return Arena.sparTicket(p, p, "MoonRunner", stageId, battleId, seed)
	end
	return self:run(world, "Arena.begin", {
		stageId = stageId,
		battleId = battleId,
		seed = seed,
		rival = States.arenaCards(p)[1], -- for revenge
	}, false)
end

function Server.run(self: Server, world: any, name: string, args: any, fromClient: boolean): Types.Result
	self.ctx.now = math.floor(world:now())
	self.ctx.passes = passes(self)
	local perks = self.state.profile.commerce.perks
	local result, changed = Meta.run(self.state.profile, self.ctx, name, args, fromClient)
	if #changed > 0 then
		local sections = {}
		for _, section in changed do
			sections[section] = Table.clone((self.state.profile :: any)[section])
		end
		world:sync({ sections = sections })
	end
	if not Table.equal(perks, self.state.profile.commerce.perks) then
		world:sync({ session = session(self, world:now()) })
	end
	return result
end

function Server.handle(self: Server, world: any, name: string, args: any): Types.Result
	local result: Types.Result
	if HANDLERS[name] then
		result = HANDLERS[name](self, world, args)
	elseif Protocol.SERVER_REQUESTS[name] and string.find(name, "^Auction%.") and not self.failWith then
		result = Market.answer(self.market, name, args, self.ctx, function(action, with)
			return self:run(world, action, with, false)
		end)
	elseif Protocol.SERVER_REQUESTS[name] and string.find(name, "^Raid%.") and not self.failWith then
		result = self.party:answer(world, name, args)
	elseif Protocol.SERVER_REQUESTS[name] and string.find(name, "^Guild%.") and not self.failWith then
		result = self.guilds:answer(world, name, args)
	elseif self.failWith then
		result = { ok = false, err = self.failWith }
	else
		result = self:run(world, name, Table.clone(args), true)
	end
	table.insert(self.requests, { name = name, args = args, result = result })
	return Table.clone(result :: any)
end

return Server
