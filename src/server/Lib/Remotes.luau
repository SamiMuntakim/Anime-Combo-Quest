--!strict
-- The two remotes from Net/Protocol, made the first time a server script asks
-- for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

local folder = Instance.new("Folder")
folder.Name = Protocol.FOLDER

local request = Instance.new("RemoteFunction")
request.Name = Protocol.REQUEST
request.Parent = folder

local sync = Instance.new("RemoteEvent")
sync.Name = Protocol.SYNC
sync.Parent = folder

folder.Parent = ReplicatedStorage

return table.freeze({ request = request, sync = sync })
