--!strict
-- Global leaderboards in OrderedDataStores, one per board (Lib/Boards). Calling
-- `submit` as often as you like is fine: only changes are written, a few at a
-- time. `top` is read again at most every two minutes. The Arena has a new board
-- each season, so nobody has to climb past players who left long ago.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local Arena = require(ReplicatedStorage.Shared.Data.Arena)
local Boards = require("../Lib/Boards")

export type Row = { userId: number, name: string, score: number }

local PREFIX = if RunService:IsStudio() then "StudioBoard_" else "Board_"
local ROWS = 50
local FRESH = 120 -- seconds a list is shown before it is read again
local RETRY = 20 -- after a read that failed
local WRITE_EVERY = 10
local WRITES = 5 -- in one round: well below Roblox's 30 + 5 per player each minute

local LeaderboardService = {}

local boards = Boards.new()
local lists: { [string]: { rows: { Row }, readAt: number } } = {}
local reading: { [string]: boolean } = {}

local season = 0

local function checkSeason()
	local now = Arena.season(math.floor(workspace:GetServerTimeNow())).number
	if now ~= season then
		season = now
		Boards.restart(boards, "arena")
		lists.arena = nil
	end
end

local function store(board: string): any
	return DataStoreService:GetOrderedDataStore(PREFIX .. board .. (if board == "arena" then `_{season}` else ""))
end

local function write(entry: Boards.Entry): boolean
	local ok = pcall(function()
		store(entry.board):UpdateAsync(tostring(entry.userId), function(old: number?): number?
			return Boards.merge(entry, old)
		end)
	end)
	if not ok then
		Boards.failed(boards, entry)
	end
	return ok
end

-- User id -> display name. Whoever can't be looked up is "Player".
local function namesOf(userIds: { number }): { [number]: string }
	local names = {}
	local ok, infos = pcall(function(): any
		return UserService:GetUserInfosByUserIdsAsync(userIds)
	end)
	if ok then
		for _, info in infos do
			names[info.Id] = info.DisplayName
		end
	end
	return names
end

local function read(board: string)
	local known = lists[board]
	local ok, page = pcall(function(): any
		return store(board):GetSortedAsync(false, ROWS):GetCurrentPage()
	end)
	if not ok then
		lists[board] = {
			rows = if known then known.rows else {},
			readAt = os.clock() - FRESH + RETRY,
		}
		return
	end
	local ids: { number } = {}
	for _, entry in page do
		table.insert(ids, tonumber(entry.key) :: number)
	end
	local names = if #ids > 0 then namesOf(ids) else {}
	local rows: { Row } = {}
	for i, entry in page do
		rows[i] = { userId = ids[i], name = names[ids[i]] or "Player", score = entry.value }
	end
	lists[board] = { rows = rows, readAt = os.clock() }
end

-- `board` is one of Lib/Boards; `score` a whole number.
function LeaderboardService.submit(player: Player, board: string, score: number)
	checkSeason()
	Boards.submit(boards, board, player.UserId, score)
end

-- Best first. May yield; an outage answers with the last list, or none.
function LeaderboardService.top(board: string): { Row }
	checkSeason()
	local list = lists[board]
	if (not list or os.clock() - list.readAt > FRESH) and not reading[board] then
		reading[board] = true
		read(board)
		reading[board] = false
	end
	while not lists[board] do -- someone else is on the first read
		task.wait()
	end
	return lists[board].rows
end

-- What a client asked for: { ok, data = { rows } }.
function LeaderboardService.request(board: string): any
	if not Boards.exists(board) then
		return { ok = false, err = "BAD_ARGS" }
	end
	return { ok = true, data = { rows = LeaderboardService.top(board) } }
end

-- Writes everything that is waiting. For shutdown.
function LeaderboardService.flush()
	-- Out of the queue first: one that fails goes back in.
	local entries: { Boards.Entry } = {}
	local entry = Boards.take(boards)
	while entry do
		table.insert(entries, entry)
		entry = Boards.take(boards)
	end
	local left = #entries
	for _, waiting in entries do
		task.spawn(function()
			write(waiting)
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
end

function LeaderboardService.start()
	Players.PlayerRemoving:Connect(function(player)
		Boards.forget(boards, player.UserId)
	end)
	task.spawn(function()
		while true do
			task.wait(WRITE_EVERY)
			for _ = 1, WRITES do
				local entry = Boards.take(boards)
				if not entry or not write(entry) then
					break
				end
			end
		end
	end)
end

return LeaderboardService
