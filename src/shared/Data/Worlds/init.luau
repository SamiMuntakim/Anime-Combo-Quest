--!strict
-- The enemies of chapters 3 and up and their moves, one file per world, in chapter
-- order. Stages are in Data/Story, looks in client Battle/Worlds.

local Crew = require("./Crew")
local Types = require("../BattleSim/Types")

export type World = { mobs: { Crew.MobDef }, moves: { Types.MoveDef } }

local list: { World } = {
	require("@self/PalebellCourt"),
	require("@self/MidnightRailway"),
	require("@self/CurseboundAcademy"),
	require("@self/LastRampart"),
	require("@self/CapelineCity"),
	require("@self/CloudpeakTournament"),
	require("@self/EclipseKeep"),
	require("@self/BlankPage"),
}

return table.freeze(list)
