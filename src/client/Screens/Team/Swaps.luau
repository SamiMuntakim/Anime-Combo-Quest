--!strict
-- What the team's chain would be after each swap the player can make now. Every
-- answer is a battle played out by BattleSim (Meta/TeamChain), so the work is
-- spread over frames and each team is only played once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Store = require("../../App/Store")

local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local TeamChain = require(ReplicatedStorage.Shared.Meta.TeamChain)

export type Swaps = {
	known: (slots: { string }) -> number?, -- the hits, if this team was played already
	look: (teams: { { string } }, onHits: (index: number, hits: number) -> ()) -> (),
	stop: () -> (),
	forget: () -> (), -- levels or gear changed: every answer may be different
}

local BUDGET = 0.003 -- seconds of work in one frame

local Swaps = {}

-- The team after `unitId` goes to `slot`, from the grid or from another place, like
-- Draft does it. Nil when nothing would change.
function Swaps.after(slots: { string }, unitId: string, slot: number): { string }?
	if slots[slot] == unitId then
		return nil
	end
	local out = table.clone(slots)
	local from = table.find(out, unitId)
	if from then
		out[from] = out[slot]
	end
	out[slot] = unitId
	return out
end

function Swaps.new(): Swaps
	local played: { [string]: number } = {}
	local turn = 0 -- goes up when what is being looked at is out of date
	local function known(slots: { string }): number?
		return played[table.concat(slots, " ")]
	end
	return {
		known = known,
		-- Calls `onHits` for every team, in order: at once if known, else as soon as it is played.
		look = function(teams, onHits)
			turn += 1
			local mine = turn
			task.spawn(function()
				local started: number? = nil
				for i, slots in teams do
					local hits = known(slots)
					if not hits then
						if not started or os.clock() - started > BUDGET then
							task.wait()
							if turn ~= mine then
								return
							end
							started = os.clock()
						end
						hits = TeamChain.hits(Snapshot.teamFromProfile(Store.profile, slots))
						played[table.concat(slots, " ")] = hits :: number
					end
					onHits(i, hits :: number)
				end
			end)
		end,
		stop = function()
			turn += 1
		end,
		forget = function()
			turn += 1
			table.clear(played)
		end,
	}
end

return Swaps
