--!strict
-- Client entry point. For M2 this starts the local combat demo; the 2D app
-- shell (screen router: hub, menus, battle) replaces it later.

local Demo = require(script.Battle.Demo)

Demo.start()
