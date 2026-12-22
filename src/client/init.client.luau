--!strict
-- Client entry point: starts the app (hub, menus and battles in one 2D canvas), or
-- the combat test bench in Studio when Workspace has the attribute `BattleDemo`.

local RunService = game:GetService("RunService")

if RunService:IsStudio() and workspace:GetAttribute("BattleDemo") == true then
	require(script.Battle.Demo).start()
else
	require(script.App.Shell).start()
end
