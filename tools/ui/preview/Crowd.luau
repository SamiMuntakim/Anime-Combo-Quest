--!strict
-- Other players on the preview's plaza. They use the server's own rules
-- (Lib/HubState), stroll about, hit the dummy and say things.

local Cosmetics = require("../../../src/shared/Data/Cosmetics")
local HubState = require("../../../src/server/Lib/HubState")
local Pets = require("../../../src/shared/Data/Pets")
local PlazaCodec = require("../../../src/shared/Net/PlazaCodec")
local PlazaData = require("../../../src/shared/Data/Plaza")
local States = require("./States")
local Units = require("../../../src/shared/Data/Units")

local Crowd = {}
Crowd.__index = Crowd

Crowd.NAMES = {
	"MoonRunner",
	"TeaDragon",
	"PixelPanda99",
	"xX_Storm_Xx",
	"Noodle",
	"SkyKoi",
	"CaptainBean",
	"LunaFox",
	"JadeTiger",
	"BlockyBen",
	"SakuraSam",
	"ComboKing",
	"Ziggy",
	"IceCreamNinja",
	"RocketRue",
}

local ME = 1
local TICK = 1 / 6

export type Crowd = typeof(setmetatable(
	{} :: { state: HubState.State, count: number, seed: number, started: boolean, heardAll: { any } },
	Crowd
))

local function cosmetic(kind: string, index: number, unitId: string?): string?
	local found = {}
	for _, id in Cosmetics.order do
		local def = Cosmetics.byId[id]
		if def.kind == kind and (kind ~= "SKIN" or def.unitId == unitId) then
			table.insert(found, id)
		end
	end
	return found[index % math.max(#found, 1) + 1]
end

local function lookOf(i: number): any
	local unitId = Units.roster[(i * 5) % #Units.roster + 1]
	return {
		userId = 100 + i,
		name = Crowd.NAMES[(i - 1) % #Crowd.NAMES + 1],
		unit = unitId,
		skin = if i % 3 == 0 then cosmetic("SKIN", i, unitId) else nil,
		title = if i % 2 == 0 then cosmetic("TITLE", i) else nil,
		aura = if i % 4 == 1 then cosmetic("AURA", i) else nil,
		pet = if i % 3 == 1 then Pets.order[i % #Pets.order + 1] else nil,
		trail = if i % 5 == 3 then cosmetic("TRAIL", i) else nil,
		vip = i % 4 == 2,
		stars = (i * 17) % 60,
		best = (i * 29) % 95,
		gifts = i % 3 ~= 1,
	}
end

function Crowd.new(state: States.State, count: number): Crowd
	local hub = HubState.new(PlazaData :: any)
	local p = state.profile
	HubState.join(hub, ME, { userId = ME, name = "PixelHero", unit = p.teams.showcase }, 0.5, 0)
	local self: Crowd = setmetatable({
		state = hub,
		count = count,
		seed = 7,
		started = false,
		heardAll = {},
	}, Crowd)
	for i = 1, count do
		-- Half of them where the player starts, the rest anywhere.
		local member = HubState.join(hub, 100 + i, lookOf(i), 0.5, 0) :: HubState.Member
		member.here = i % 9 ~= 8
		member.away = if member.here then nil else "BATTLE"
		member.x = if i % 2 == 0 then self:roll(1200, 2400) else self:roll(80, PlazaData.WIDTH - 80)
		member.lane = self:roll(0, PlazaData.LANES)
		member.toX, member.toLane = member.x, member.lane
	end
	return self
end

function Crowd.roll(self: Crowd, low: number, high: number): number
	self.seed = (self.seed * 48271 + 11) % 2147483647
	return low + self.seed % (high - low + 1)
end

local function live(self: Crowd, world: any)
	local now = world.clock
	local i = self:roll(1, math.max(self.count, 1) * 4)
	if i <= self.count and self.state.members[100 + i].here then
		local member = self.state.members[100 + i]
		HubState.go(
			self.state,
			100 + i,
			math.clamp(math.round(member.x) + self:roll(-420, 420), 0, PlazaData.WIDTH),
			self:roll(0, PlazaData.LANES),
			now
		)
		if self:roll(1, 3) == 1 then
			HubState.emote(self.state, 100 + i, PlazaData.EMOTES[self:roll(1, #PlazaData.EMOTES)], now)
		end
	end
	for _, userId in self.state.order do
		if userId ~= ME then
			HubState.hit(self.state, userId, self:roll(180, 420), now)
		end
	end
	local effects = HubState.step(self.state)
	local moves = HubState.movesFor(self.state, ME, now)
	if #moves > 0 then
		world:plaza("PlazaMoves", PlazaCodec.pack(moves))
	end
	if #effects > 0 and self.state.members[ME].here then
		world:plaza("Plaza", { kind = "EFFECTS", effects = effects })
	end
end

-- What the real HubService does with the client's messages.
function Crowd.heard(self: Crowd, world: any, remote: string, what: any, value: any)
	table.insert(self.heardAll, { remote = remote, what = what, value = value })
	local state, now = self.state, world.clock
	if remote == "PlazaMoves" then
		HubState.go(state, ME, what, value, now)
	elseif what == "HERE" then
		if HubState.enter(state, ME, now) then
			world:plaza("Plaza", {
				kind = "ENTER",
				you = state.members[ME].slot,
				people = HubState.everyone(state, now),
			})
		end
		if not self.started then
			self.started = true
			world.environment.task.spawn(function()
				while true do
					world.environment.task.wait(TICK)
					live(self, world)
				end
			end)
		end
	elseif what == "AWAY" then
		HubState.away(state, ME, value, now)
	elseif what == "EMOTE" then
		HubState.emote(state, ME, value, now)
	elseif what == "HIT" then
		HubState.hit(state, ME, self:roll(180, 420), now)
	end
end

return Crowd
