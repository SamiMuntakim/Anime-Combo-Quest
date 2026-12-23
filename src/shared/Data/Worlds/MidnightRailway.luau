--!strict
-- The enemies of Midnight Railway and their moves.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local mobs: { Crew.MobDef } = {}
local moves: { Types.MoveDef } = {}

return table.freeze({ mobs = mobs, moves = moves })
