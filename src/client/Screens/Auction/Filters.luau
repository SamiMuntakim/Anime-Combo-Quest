--!strict
-- The row above the market: units or gear, and what kind of them.
-- Tapping something that is on turns it off again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")

local Data = require(ReplicatedStorage.Shared.Data.Auction)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Filters = {}

-- Kept in the screen's params: "" is any.
export type Filter = { kind: string, rarity: string, unit: string, slot: string, quality: string, sort: string }

local FIELDS = { "rarity", "unit", "slot", "quality" }

-- What the server wants to know, from the screen's params.
function Filters.read(params: { [string]: any }): Filter
	return {
		kind = if params.kind == "GEAR" then "GEAR" else "COPY",
		rarity = params.rarity or "",
		unit = params.unit or "",
		slot = params.slot or "",
		quality = params.quality or "",
		sort = if params.sort == "DEAR" then "DEAR" else "CHEAP",
	}
end

function Filters.isSet(params: { [string]: any }): boolean
	for _, key in FIELDS do
		if (params[key] or "") ~= "" then
			return true
		end
	end
	return false
end

function Filters.clear(params: { [string]: any })
	for _, key in FIELDS do
		params[key] = nil
	end
end

local function pickUnit(params: { [string]: any }, onChange: () -> ())
	local ids: { string } = {}
	local filter = params.rarity or ""
	for _, unitId in Units.roster do
		local rarity = Units.byId[unitId].rarity
		if Data.COPY_WORTH[rarity] and (filter == "" or filter == rarity) then
			table.insert(ids, unitId)
		end
	end
	local window = Kit.window({ title = "WHICH UNIT?", tone = "teal", size = Vector2.new(680, 460) })
	Kit.grid(window.body, {
		Name = "Units",
		Size = UDim2.new(1, 0, 1, -60),
		cell = Kit.UNIT_SIZE,
		gap = 10,
		columns = 5,
		items = ids,
		render = function(parent: Instance, unitId: string)
			return Kit.unitTile(parent, {
				Name = "Pick_" .. unitId,
				unitId = unitId,
				selected = params.unit == unitId,
				onPress = function()
					params.unit = unitId
					window.close()
					onChange()
				end,
			}).root
		end,
	})
	Kit.button(window.body, {
		Name = "AnyUnit",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(220, 50),
		kind = "quiet",
		text = "ANY UNIT",
		onPress = function()
			params.unit = nil
			window.close()
			onChange()
		end,
	})
end

function Filters.draw(row: Frame, params: { [string]: any }, onChange: () -> ())
	row:ClearAllChildren()
	local filter = Filters.read(params)
	local x = 0
	local function chip(name: string, width: number, on: boolean, look: { [string]: any }, press: () -> ())
		look.Name = name
		look.Position = UDim2.fromOffset(x, 0)
		look.Size = UDim2.fromOffset(width, 46)
		look.kind = if on then "primary" else "quiet"
		look.textSize = Theme.SMALL
		look.iconSize = 26
		look.onPress = press
		x += width + 4
		return Kit.button(row, look)
	end
	local function option(key: string, value: string, width: number, look: { [string]: any })
		local on = (filter :: any)[key] == value
		chip(`{key}_{value}`, width, on, look, function()
			params[key] = if on then nil else value
			if key == "rarity" then
				params.unit = nil
			end
			onChange()
		end)
	end
	for _, kind in { { "COPY", "UNITS", "TEAM", 100 }, { "GEAR", "GEAR", "WEAPON", 90 } } :: { { any } } do
		chip("Kind_" .. kind[1], kind[4], filter.kind == kind[1], { text = kind[2], icon = kind[3] }, function()
			if filter.kind ~= kind[1] then
				params.kind = kind[1]
				Filters.clear(params)
				onChange()
			end
		end)
	end
	x += 6
	if filter.kind == "COPY" then
		option("rarity", "LEGENDARY", 114, { text = "LEGENDARY" })
		option("rarity", "MYTHIC", 84, { text = "MYTHIC" })
		local picked = filter.unit ~= ""
		local button = chip("Unit", 190, picked, {
			text = if picked then string.upper(Units.byId[filter.unit].name) else "ANY UNIT",
			icon = if picked then nil else "FILTER",
		}, function()
			pickUnit(params, onChange)
		end)
		if picked then
			button.label.TextTruncate = Enum.TextTruncate.AtEnd
		end
	else
		option("slot", "WEAPON", 42, { icon = "WEAPON" })
		option("slot", "CHARM", 42, { icon = "CHARM" })
		for i, quality in GearData.QUALITIES do
			local name = string.upper(GearData.QUALITY[quality].name)
			option("quality", quality, ({ 62, 44, 44, 78, 58 })[i], { text = name })
		end
	end
end

-- Which price comes first.
function Filters.drawSort(parent: Frame, params: { [string]: any }, onChange: () -> ())
	parent:ClearAllChildren()
	local dear = Filters.read(params).sort == "DEAR"
	Kit.button(parent, {
		Name = "Sort",
		Size = UDim2.fromScale(1, 1),
		kind = "quiet",
		icon = if dear then "ARROW_DOWN" else "ARROW_UP",
		iconSize = 20,
		text = if dear then "DEAREST FIRST" else "CHEAPEST FIRST",
		textSize = Theme.SMALL,
		onPress = function()
			params.sort = if dear then nil else "DEAR"
			onChange()
		end,
	})
end

return Filters
