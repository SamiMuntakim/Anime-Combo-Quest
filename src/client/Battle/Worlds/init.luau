--!strict
-- The looks of the worlds of chapters 3 and up, one file each.

local Look = require("@self/Look")

export type Look = Look.Look

local list: { Look.Look } = {
	require("@self/PalebellCourt"),
	require("@self/MidnightRailway"),
	require("@self/CurseboundAcademy"),
	require("@self/LastRampart"),
	require("@self/CapelineCity"),
	require("@self/CloudpeakTournament"),
	require("@self/EclipseKeep"),
	require("@self/BlankPage"),
}

return list
