--!strict
-- What is running right now, from the schedules in Data/ and the feature flags.

local Events = require("../Data/Events")
local Seasons = require("../Data/Seasons")

local LiveOps = {}

export type Phase = "ACTIVE" | "SHOP_ONLY"

-- The current event. After it ends its shop stays open for a while, so nobody
-- is left holding tokens.
function LiveOps.event(now: number, flags: { [string]: boolean }): (Events.EventDef?, Phase?)
	if flags.EVENTS then
		for _, def in Events.list do
			if now >= def.startsAt and now < def.endsAt then
				return def, "ACTIVE"
			end
		end
		for _, def in Events.list do
			if now >= def.endsAt and now < def.endsAt + Events.GRACE then
				return def, "SHOP_ONLY"
			end
		end
	end
	return nil, nil
end

function LiveOps.season(now: number, flags: { [string]: boolean }): Seasons.SeasonDef?
	if flags.SEASON_PASS then
		for _, def in Seasons.list do
			if now >= def.startsAt and now < def.endsAt then
				return def
			end
		end
	end
	return nil
end

return table.freeze(LiveOps)
