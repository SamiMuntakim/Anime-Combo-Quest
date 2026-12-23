--!strict
-- The enemies of Cursebound Academy and their moves.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local mobs: { Crew.MobDef } = {}
local moves: { Types.MoveDef } = {}

return table.freeze({ mobs = mobs, moves = moves })
