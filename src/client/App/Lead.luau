--!strict
-- The unit that stands for the player: on the hub, in their portrait and in
-- every preview.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Store = require("./Store")

local Profile = require(ReplicatedStorage.Shared.Meta.Profile)

local Lead = {}

-- Its unit id, and the skin it wears.
function Lead.get(): (string, string?)
	local profile = Store.profile
	local unitId = profile.teams.showcase
	if not profile.roster[unitId] then
		unitId = Profile.STARTERS[1]
	end
	local unit = profile.roster[unitId]
	return unitId, if unit then unit.skin else nil
end

return Lead
