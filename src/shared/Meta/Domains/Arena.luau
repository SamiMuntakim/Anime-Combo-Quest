--!strict
-- Async Arena: tickets, rating, seasons and the saved defence team.

local Types = require("../Types")

local Arena = {}

-- See ROLLERS in Meta/init.
function Arena.refresh(_p: Types.Profile, _ctx: Types.Ctx) end

Arena.actions = {} :: { [string]: Types.Action }

return Arena
