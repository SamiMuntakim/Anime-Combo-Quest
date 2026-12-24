--!strict
-- Loads all the shared rules and data in a fresh process and prints what that costs, for
-- the server part of tools/perf_report. Luau is the same here and in Roblox, so the
-- memory carries over; the milliseconds don't.

local before, began = gcinfo(), os.clock()
local Data = {
	require("../../src/shared/Data/Stages"),
	require("../../src/shared/Data/Trials"),
	require("../../src/shared/Data/Raids"),
	require("../../src/shared/Data/Scenes"),
	require("../../src/shared/Data/Seasons"),
	require("../../src/shared/Data/HeroStories"),
	require("../../src/shared/Data/Pets"),
	require("../../src/shared/Data/Cosmetics"),
	require("../../src/shared/Meta"),
	require("../../src/shared/Meta/Replay"),
	require("../../src/shared/Content/ArenaTeam"),
} :: { any }
print(`{gcinfo() - before} {(os.clock() - began) * 1000} {#Data}`)
