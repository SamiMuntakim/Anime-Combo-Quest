--!strict
-- Server entry point. Services will be booted from here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Version = require(ReplicatedStorage.Shared.Version)

print(`[Server] {Version.game} booted (rules v{Version.rulesVersion}, content v{Version.contentVersion})`)
