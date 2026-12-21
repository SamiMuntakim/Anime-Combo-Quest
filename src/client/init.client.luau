--!strict
-- Client entry point. The 2D app shell (screen router) will start from here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Version = require(ReplicatedStorage.Shared.Version)

print(`[Client] {Version.game} started`)
