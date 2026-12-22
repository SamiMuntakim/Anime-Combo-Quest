--!strict
-- Small table helpers shared by the meta modules.

local Table = {}

function Table.clone<T>(value: T): T
	if type(value) ~= "table" then
		return value :: any
	end
	local copy = {}
	for k, v in value :: any do
		copy[k] = Table.clone(v)
	end
	return copy :: any
end

function Table.equal(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in a do
		if not Table.equal(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- Keys in a fixed order, for anything where order can be seen or matters.
function Table.sortedKeys(t: { [string]: any }): { string }
	local keys = {}
	for k in t do
		table.insert(keys, k)
	end
	table.sort(keys)
	return keys
end

return table.freeze(Table)
