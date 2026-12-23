--!strict
-- The enemies of Capeline City and their moves.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local mobs: { Crew.MobDef } = {}
local moves: { Types.MoveDef } = {}

return table.freeze({ mobs = mobs, moves = moves })
