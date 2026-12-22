--!strict
-- Checks the live config someone typed into the DataStore. Pure.
--
--   { flags = { GIFTS = false }, disabledProducts = { "STARTER_PACK" }, disabledArt = { "yellow_flash" } }

export type Config = {
	flags: { [string]: boolean }, -- overrides for Meta/Flags
	disabledProducts: { [string]: boolean }, -- skuId -> true
	disabledArt: { [string]: boolean }, -- unit id -> true
}

local ConfigReader = {}

ConfigReader.EMPTY = table.freeze({ flags = {}, disabledProducts = {}, disabledArt = {} }) :: Config

-- nil when any part has the wrong shape: a typo must not half-apply, so the
-- caller keeps the last good config. No saved value at all means "no changes".
function ConfigReader.read(raw: any): Config?
	if raw == nil then
		return ConfigReader.EMPTY
	end
	if type(raw) ~= "table" then
		return nil
	end
	local config: any = { flags = {}, disabledProducts = {}, disabledArt = {} }
	for key, value in raw do
		if config[key] == nil or type(value) ~= "table" then
			return nil
		end
	end
	for flag, value in raw.flags or {} do
		if type(flag) ~= "string" or type(value) ~= "boolean" then
			return nil
		end
		config.flags[flag] = value
	end
	for _, list in { "disabledProducts", "disabledArt" } do
		for _, id in raw[list] or {} do
			if type(id) ~= "string" then
				return nil
			end
			config[list][id] = true
		end
	end
	return config
end

return table.freeze(ConfigReader)
