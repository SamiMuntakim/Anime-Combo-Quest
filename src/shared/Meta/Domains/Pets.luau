--!strict
-- Pets: collecting, fusing and picking the one that helps the team.

local Types = require("../Types")

local Pets = {}

-- See ROLLERS in Meta/init.
function Pets.refresh(_p: Types.Profile, _ctx: Types.Ctx) end

Pets.actions = {} :: { [string]: Types.Action }

return Pets
