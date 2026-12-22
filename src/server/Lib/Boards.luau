--!strict
-- Scores on their way to the global leaderboards. A player's score is written at
-- most once per change, a newer one replaces the one still waiting, and a write
-- that failed waits for the next round. Pure: LeaderboardService does the
-- DataStore calls.

type Scores = { [number]: number } -- by user id

export type Boards = {
	pending: { [string]: Scores },
	written: { [string]: Scores }, -- what we last put on the board, or tried to
}
export type Entry = { board: string, userId: number, score: number }

-- `best` boards never go down. Never add one for Robux spent (PRD D-04).
local BOARDS: { [string]: { best: boolean } } = {
	waves = { best = true },
	stars = { best = true },
	arena = { best = false },
}

local Boards = {}

function Boards.new(): Boards
	local pending, written = {}, {}
	for id in BOARDS do
		pending[id], written[id] = {} :: Scores, {} :: Scores
	end
	return { pending = pending, written = written }
end

function Boards.exists(board: string): boolean
	return BOARDS[board] ~= nil
end

-- True if this has to be written. Scores of 0 stay off the board.
function Boards.submit(self: Boards, board: string, userId: number, score: number): boolean
	local known = self.pending[board][userId] or self.written[board][userId]
	if score <= 0 or known == score or (known and BOARDS[board].best and score < known) then
		return false
	end
	self.pending[board][userId] = score
	return true
end

-- Takes the next write out of the queue. Call `failed` if it doesn't work out.
function Boards.take(self: Boards): Entry?
	for board, scores in self.pending do
		local userId, score = next(scores)
		if userId and score then
			scores[userId] = nil
			self.written[board][userId] = score
			return { board = board, userId = userId, score = score }
		end
	end
	return nil
end

function Boards.failed(self: Boards, entry: Entry)
	local pending, written = self.pending[entry.board], self.written[entry.board]
	if written[entry.userId] == entry.score then
		written[entry.userId] = nil
	end
	if pending[entry.userId] == nil then
		pending[entry.userId] = entry.score
	end
end

-- The value to store over `old`, or nil to leave it: another server may have
-- written a better one.
function Boards.merge(entry: Entry, old: number?): number?
	if old == entry.score or (old and BOARDS[entry.board].best and old > entry.score) then
		return nil
	end
	return entry.score
end

-- A board that starts over: nothing from before is written to the new one.
function Boards.restart(self: Boards, board: string)
	self.pending[board], self.written[board] = {}, {}
end

-- The player left. What is still waiting stays in the queue.
function Boards.forget(self: Boards, userId: number)
	for _, scores in self.written do
		scores[userId] = nil
	end
end

return table.freeze(Boards)
