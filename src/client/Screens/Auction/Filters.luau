--!strict
-- The button above the market, and its window: units or gear, what kind of them and
-- which price first. Tapping something that is on turns it off again.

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

local LABEL = 100 -- room for a row's name
local ROOM = 600 - LABEL
local ROW = 58

local function open(params: { [string]: any }, onChange: () -> ())
	local window = Kit.window({ title = "FILTER & SORT", tone = "teal", size = Vector2.new(640, 382) })
	local list = Kit.group(window.body, { Name = "Rows", Size = UDim2.new(1, 0, 1, -62) })
	local draw: () -> ()
	local function changed()
		draw()
		onChange()
	end

	type Choice = { name: string, on: boolean, look: { [string]: any }, press: () -> () }
	local function row(index: number, title: string, choices: { Choice })
		local y = (index - 1) * ROW
		Kit.heading(list, title, {
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(LABEL - 8, 50),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		local width = (ROOM + 6) // #choices - 6
		for i, choice in choices do
			local look = choice.look
			look.Name = choice.name
			look.Position = UDim2.fromOffset(LABEL + (i - 1) * (width + 6), y)
			look.Size = UDim2.fromOffset(width, 50)
			look.kind = if choice.on then "picked" else "quiet"
			look.textSize = Theme.SMALL
			look.iconSize = 26
			look.onPress = choice.press
			Kit.button(list, look)
		end
	end
	function draw()
		list:ClearAllChildren()
		local filter = Filters.read(params)
		local function option(key: string, value: string, look: { [string]: any }): Choice
			local on = (filter :: any)[key] == value
			return {
				name = `{key}_{value}`,
				on = on,
				look = look,
				press = function()
					params[key] = if on then nil else value
					if key == "rarity" then
						params.unit = nil
					end
					changed()
				end,
			}
		end
		local function kind(id: string, text: string, icon: string): Choice
			return {
				name = "Kind_" .. id,
				on = filter.kind == id,
				look = { text = text, icon = icon },
				press = function()
					if filter.kind ~= id then
						params.kind = id
						Filters.clear(params)
						changed()
					end
				end,
			}
		end
		local function price(dear: boolean, text: string): Choice
			return {
				name = if dear then "Dearest" else "Cheapest",
				on = (filter.sort == "DEAR") == dear,
				look = { text = text, icon = if dear then "ARROW_DOWN" else "ARROW_UP" },
				press = function()
					params.sort = if dear then "DEAR" else nil
					changed()
				end,
			}
		end
		row(1, "SHOW", { kind("COPY", "UNITS", "TEAM"), kind("GEAR", "GEAR", "WEAPON") })
		if filter.kind == "COPY" then
			row(2, "RARITY", {
				option("rarity", "LEGENDARY", { text = "LEGENDARY" }),
				option("rarity", "MYTHIC", { text = "MYTHIC" }),
			})
			row(3, "UNIT", {
				{
					name = "Unit",
					on = filter.unit ~= "",
					look = {
						text = if filter.unit == "" then "ANY UNIT" else string.upper(Units.byId[filter.unit].name),
					},
					press = function()
						pickUnit(params, changed)
					end,
				},
			})
		else
			row(2, "KIND", {
				option("slot", "WEAPON", { text = "WEAPONS", icon = "WEAPON" }),
				option("slot", "CHARM", { text = "CHARMS", icon = "CHARM" }),
			})
			local qualities = {}
			for _, quality in GearData.QUALITIES do
				local name = string.upper(GearData.QUALITY[quality].name)
				table.insert(qualities, option("quality", quality, { text = name }))
			end
			row(3, "QUALITY", qualities)
		end
		row(4, "PRICE", { price(false, "CHEAPEST FIRST"), price(true, "DEAREST FIRST") })
	end
	draw()
	Kit.button(window.body, {
		Name = "Clear",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(180, 52),
		kind = "quiet",
		text = "SHOW ALL",
		onPress = function()
			Filters.clear(params)
			changed()
		end,
	})
	Kit.button(window.body, {
		Name = "Done",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(200, 52),
		kind = "primary",
		text = "DONE",
		onPress = function()
			window.close()
		end,
	})
end

-- One button that says what is on show.
function Filters.draw(parent: Frame, params: { [string]: any }, onChange: () -> ())
	parent:ClearAllChildren()
	local filter = Filters.read(params)
	local what = if filter.unit ~= ""
		then string.upper(Units.byId[filter.unit].name)
		elseif filter.rarity ~= "" then filter.rarity
		elseif filter.kind == "GEAR" then "GEAR"
		else "UNITS"
	local button = Kit.button(parent, {
		Name = "Filter",
		Size = UDim2.fromScale(1, 1),
		kind = if Filters.isSet(params) then "picked" else "quiet",
		icon = "FILTER",
		iconSize = 24,
		text = `FILTER  •  {what}`,
		textSize = Theme.SMALL,
		onPress = function()
			open(params, onChange)
		end,
	})
	button.label.TextTruncate = Enum.TextTruncate.AtEnd
end

return Filters
