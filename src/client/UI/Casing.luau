--!strict
-- Words the way a player reads them: "SUMMON TEN TIMES" becomes "Summon Ten Times".
-- Only words written all in capitals change, so this is safe to run on any text, twice too.

local Casing = {}

-- Short forms that are capitals by themselves.
local KEEP: { [string]: boolean } = {}
for _, word in { "HP", "ATK", "DEF", "SPD", "XP", "KO", "VIP", "MVP", "OK", "DPS", "PVP", "II", "III", "IV", "VI" } do
	KEEP[word] = true
end
-- Small in the middle of a title.
local SMALL: { [string]: boolean } = {}
for _, word in { "A", "AN", "AND", "AT", "BY", "FOR", "FROM", "IN", "OF", "ON", "OR", "THE", "TO", "WITH" } do
	SMALL[word] = true
end

local function word(text: string, from: number, found: string): string
	if string.find(found, "%l") or KEEP[found] then
		return found
	end
	local to = from + #found
	local inside = string.find(string.sub(text, 1, from - 1), "[%w!?'] $") and string.find(text, "^ %w", to)
	if SMALL[found] and inside then
		return string.lower(found)
	end
	-- "1.2M", "3X" and "S1" are no words.
	if #found < 2 or string.find(string.sub(text, from - 1, from - 1), "[%d&#]") then
		return found
	end
	return (string.gsub(string.lower(found), "%a", string.upper, 1))
end

function Casing.title(text: string): string
	if not string.find(text, "%u'?%u") then
		return text
	end
	local out = {}
	local at = 1
	while at <= #text do
		-- Rich text tags stay as they are.
		local tag, close = string.find(text, "</?%a[^>]*>", at)
		local plain = string.sub(text, at, (tag or #text + 1) - 1)
		local before = at - 1
		for from, found, rest in string.gmatch(plain, "()([%a']*)([^%a']*)") do
			table.insert(out, word(text, before + (from :: any), found :: any))
			table.insert(out, rest :: any)
		end
		if not tag then
			break
		end
		table.insert(out, string.sub(text, tag, close))
		at = (close :: number) + 1
	end
	return table.concat(out)
end

return Casing
