--!strict
-- Adds up a battle from its event log for the summary screen: who did how much,
-- the longest chain, the MVP. Pure, so it is tested under Lune.

export type Line = {
	id: string,
	damage: number,
	healing: number,
	kills: number,
	sources: { [string]: number }, -- damage by SOURCES entry; adds up to `damage`
}
export type Chain = { hits: number, chases: number, starter: string }

local BattleStats = {}

-- Everything damage can come from, in display order.
BattleStats.SOURCES = { "ATTACK", "SKILL", "ULT", "CHASE", "COUNTER", "BURN", "POISON", "PASSIVE" }

BattleStats.__index = BattleStats

export type BattleStats = typeof(setmetatable(
	{} :: {
		lines: { [string]: Line },
		order: { string },
		chain: Chain?, -- the longest by hits, from either team
		hp: { [string]: number },
		inflictors: { [string]: { [string]: string } }, -- unit -> status -> who caused it
		acting: string?, -- whose move is playing out
		with: string, -- the SOURCES entry for that move
		starter: string?, -- who took the turn's action
		lastHitBy: { [string]: string },
	},
	BattleStats
))

function BattleStats.new(): BattleStats
	return setmetatable({
		lines = {},
		order = {},
		chain = nil :: Chain?,
		hp = {},
		inflictors = {},
		acting = nil :: string?,
		with = "ATTACK",
		starter = nil :: string?,
		lastHitBy = {},
	}, BattleStats)
end

-- Damage that really came off HP or shield, so overkill doesn't count.
local function credit(self: BattleStats, by: string?, source: string, target: string, e: any)
	local dealt = self.hp[target] - e.hp + (e.shieldAbsorbed or 0)
	self.hp[target] = e.hp
	local line = if by then self.lines[by] else nil
	-- Nobody gets credit for hurting their own team.
	if by and line and string.sub(by, 1, 1) ~= string.sub(target, 1, 1) then
		line.damage += dealt
		line.sources[source] = (line.sources[source] or 0) + dealt
		self.lastHitBy[target] = by
	end
end

function BattleStats.add(self: BattleStats, e: any)
	local t = e.type
	if t == "BATTLE_START" then
		for _, unit in e.units do
			table.insert(self.order, unit.id)
			self.lines[unit.id] = { id = unit.id, damage = 0, healing = 0, kills = 0, sources = {} }
			self.hp[unit.id] = unit.hp
			self.inflictors[unit.id] = {}
		end
	elseif t == "ACTION_CAST" then
		self.acting, self.starter, self.with = e.caster, e.caster, e.slot
	elseif t == "CHASE_TRIGGERED" then
		self.acting, self.with = e.chaser, "CHASE"
	elseif t == "TEAM_FINISH" then
		self.acting, self.with = e.unit, "CHASE"
	elseif t == "ECHO_TRIGGERED" then
		self.acting, self.with = e.unit, "ATTACK"
	elseif t == "COUNTERATTACK_TRIGGERED" then
		self.acting, self.with = e.unit, "COUNTER"
	elseif t == "HIT_LANDED" then
		-- Loose hits come from a passive, a boss phase or the battlefield.
		credit(self, e.attacker, if e.loose then "PASSIVE" else self.with, e.target, e)
	elseif t == "GUARD_REDIRECT" then
		credit(self, if e.loose then nil else self.acting, self.with, e.guardian, e)
	elseif t == "STATUS_TICK" then
		credit(self, self.inflictors[e.target][e.status], e.status, e.target, e)
	elseif t == "STATUS_APPLIED" or t == "STATUS_REFRESHED" then
		self.inflictors[e.target][e.status] = e.source
	elseif t == "HEAL_APPLIED" then
		self.hp[e.target] = e.hp
		local line = if e.source then self.lines[e.source] else nil
		if line then
			line.healing += e.amount
		end
	elseif t == "UNIT_REVIVED" then
		self.hp[e.unit] = e.hp
	elseif t == "UNIT_DEFEATED" then
		local by = self.lastHitBy[e.unit]
		if by then
			self.lines[by].kills += 1
		end
	elseif t == "CHAIN_END" and self.starter then
		if self.chain == nil or e.comboCount > self.chain.hits then
			self.chain = { hits = e.comboCount, chases = e.chases, starter = self.starter }
		end
	end
end

-- A side's units, in slot order.
function BattleStats.side(self: BattleStats, side: string): { Line }
	local out = {}
	for _, id in self.order do
		if string.sub(id, 1, 1) == side then
			table.insert(out, self.lines[id])
		end
	end
	return out
end

-- The side's unit with the most damage and healing together.
function BattleStats.mvp(self: BattleStats, side: string): Line?
	local best: Line? = nil
	for _, line in self:side(side) do
		if best == nil or line.damage + line.healing > best.damage + best.healing then
			best = line
		end
	end
	return best
end

return BattleStats
