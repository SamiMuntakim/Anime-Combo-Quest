--!strict
-- Checks the live config someone typed into the DataStore. Pure.
--
--   { flags = { GIFTS = false }, disabledProducts = { "STARTER_PACK" } }

export type Config = {
	flags: { [string]: boolean }, -- overrides for Meta/Flags
	disabledProducts: { [string]: boolean }, -- skuId -> true
}

local ConfigReader = {}

ConfigReader.EMPTY = table.freeze({ flags = {}, disabledProducts = {} }) :: Config

-- nil when any part has the wrong shape: a typo must not half-apply, so the
-- caller keeps the last good config. No saved value at all means "no changes".
function ConfigReader.read(raw: any): Config?
	if raw == nil then
		return ConfigReader.EMPTY
	end
	if type(raw) ~= "table" then
		return nil
	end
	local config: Config = { flags = {}, disabledProducts = {} }
	for key, value in raw do
		if (key ~= "flags" and key ~= "disabledProducts") or type(value) ~= "table" then
			return nil
		end
	end
	for flag, value in raw.flags or {} do
		if type(flag) ~= "string" or type(value) ~= "boolean" then
			return nil
		end
		config.flags[flag] = value
	end
	for _, skuId in raw.disabledProducts or {} do
		if type(skuId) ~= "string" then
			return nil
		end
		config.disabledProducts[skuId] = true
	end
	return config
end

return table.freeze(ConfigReader)
