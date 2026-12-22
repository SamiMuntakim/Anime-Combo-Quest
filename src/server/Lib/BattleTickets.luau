--!strict
-- The battles players may still be paid for. One live battle per player; a new
-- one replaces it. The last finished battle is remembered, so a client that
-- lost the answer can ask again and get the same one. Pure: the caller passes
-- the time.

export type Live = {
	battleId: string,
	ticket: any, -- Protocol.BattleTicket
	startedAt: number,
	settled: any?, -- result data, once the rewards are paid
}
export type Tickets = {
	lifetime: number, -- seconds until an unfinished battle stops counting
	live: { [number]: Live }, -- by user id
	last: { [number]: { battleId: string, result: any } },
}

local BattleTickets = {}

function BattleTickets.new(lifetime: number): Tickets
	return { lifetime = lifetime, live = {}, last = {} }
end

function BattleTickets.start(self: Tickets, userId: number, battleId: string, ticket: any, now: number)
	self.live[userId] = { battleId = battleId, ticket = ticket, startedAt = now }
end

function BattleTickets.find(self: Tickets, userId: number, battleId: string, now: number): Live?
	local live = self.live[userId]
	if live and now - live.startedAt >= self.lifetime then
		self.live[userId] = nil
		return nil
	end
	return if live and live.battleId == battleId then live else nil
end

-- The battle is over and paid. `result` is the answer to every later finish.
function BattleTickets.finish(self: Tickets, userId: number, battleId: string, result: any)
	BattleTickets.abandon(self, userId, battleId)
	self.last[userId] = { battleId = battleId, result = result }
end

function BattleTickets.answer(self: Tickets, userId: number, battleId: string): any?
	local last = self.last[userId]
	return if last and last.battleId == battleId then last.result else nil
end

function BattleTickets.abandon(self: Tickets, userId: number, battleId: string)
	local live = self.live[userId]
	if live and live.battleId == battleId then
		self.live[userId] = nil
	end
end

function BattleTickets.forget(self: Tickets, userId: number)
	self.live[userId] = nil
	self.last[userId] = nil
end

return table.freeze(BattleTickets)
