--!strict
-- Settings that can change without a release: feature flag overrides, products
-- taken off sale and unit art that had to go. Read from one DataStore key every minute. If a read
-- fails or the value is malformed, the last good config stays.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local ConfigReader = require("../Lib/ConfigReader")

local STORE = if RunService:IsStudio() then "StudioLiveConfig" else "LiveConfig"
local KEY = "config"
local REFRESH_SECONDS = 60
local FIRST_READ_SECONDS = 5 -- how long boot waits for the first read

local LiveConfig = {}

local current = ConfigReader.EMPTY
local listeners: { () -> () } = {}

local function refresh()
	local ok, raw = pcall(function()
		return DataStoreService:GetDataStore(STORE):GetAsync(KEY)
	end)
	if not ok then
		return -- no access or an outage
	end
	local config = ConfigReader.read(raw)
	if not config then
		warn("[LiveConfig] the saved config is malformed, keeping the last good one")
		return
	end
	current = config
	for _, listener in listeners do
		task.spawn(listener)
	end
end

function LiveConfig.flags(): { [string]: boolean }
	return current.flags
end

function LiveConfig.isDisabled(skuId: string): boolean
	return current.disabledProducts[skuId] == true
end

function LiveConfig.disabledArt(): { [string]: boolean }
	return current.disabledArt
end

-- Called after every good read, changed or not.
function LiveConfig.onRefresh(listener: () -> ())
	table.insert(listeners, listener)
end

function LiveConfig.start()
	local done = false
	task.spawn(function()
		refresh()
		done = true
		while true do
			task.wait(REFRESH_SECONDS)
			refresh()
		end
	end)
	local deadline = os.clock() + FIRST_READ_SECONDS
	while not done and os.clock() < deadline do
		task.wait()
	end
end

return LiveConfig
