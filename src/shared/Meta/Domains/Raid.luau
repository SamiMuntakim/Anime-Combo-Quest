--!strict
-- Co-op raids: attempts, damage dealt and rewards.

local Types = require("../Types")

local Raid = {}

-- See ROLLERS in Meta/init.
function Raid.refresh(_p: Types.Profile, _ctx: Types.Ctx) end

Raid.actions = {} :: { [string]: Types.Action }

return Raid
