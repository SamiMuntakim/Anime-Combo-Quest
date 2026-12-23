--!strict
-- The filter and sort controls above a roster grid.

local Kit = require("../../UI")
local Lineup = require("./Lineup")

local Theme = Kit.Theme

local Filters = {}

type Group = { key: string, title: string, options: { string }, words: { [string]: string }?, icons: boolean? }

local GROUPS: { Group } = {
	{ key = "starts", title = "STARTS WITH", options = Lineup.STATES, icons = true },
	{ key = "chases", title = "CHASES ON", options = Lineup.STATES, icons = true },
	{ key = "element", title = "ELEMENT", options = Lineup.ELEMENTS, icons = true },
	{ key = "rarity", title = "RARITY", options = Lineup.RARITIES },
	{ key = "grade", title = "BEST GRADE", options = Lineup.GRADES, icons = true },
}

-- Asks what to show. `onChange` runs with every tap, so the grid behind answers
-- at once.
local function open(filter: Lineup.Filter, onChange: () -> ())
	local window = Kit.window({ title = "SHOW ONLY", size = Vector2.new(640, 420) })
	local list = Kit.group(window.body, { Name = "Groups", Size = UDim2.new(1, 0, 1, -62) })
	local values = filter :: any
	local function draw()
		list:ClearAllChildren()
		for row, group in GROUPS do
			local y = (row - 1) * 54
			Kit.heading(list, group.title, {
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.fromOffset(136, 46),
				TextSize = Theme.SMALL,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Theme.GOLD,
			})
			local wide = if group.icons then 58 else 108
			for i, option in group.options do
				local on = values[group.key] == option
				Kit.button(list, {
					Name = `{group.key}_{option}`,
					Position = UDim2.fromOffset(142 + (i - 1) * (wide + 6), y),
					Size = UDim2.fromOffset(wide, 48),
					kind = if on then "primary" else "quiet",
					icon = if group.icons then (if group.key == "grade" then "GRADE_" .. option else option) else nil,
					text = if group.icons then nil else option,
					textSize = Theme.SMALL,
					onPress = function()
						values[group.key] = if on then nil else option
						draw()
						onChange()
					end,
				})
			end
		end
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
			table.clear(values)
			draw()
			onChange()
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

export type Bar = { root: Frame, refresh: () -> () }

-- Both controls in a row 44 high. `state` is kept by the caller and changed here.
function Filters.bar(
	parent: Instance,
	props: { [string]: any },
	state: { filter: Lineup.Filter, sort: Lineup.Sort },
	onChange: () -> ()
): Bar
	local root = Kit.group(parent, props)
	root.Name = "FilterBar"
	local function draw()
		root:ClearAllChildren()
		local count = Lineup.count(state.filter)
		Kit.button(root, {
			Name = "Filter",
			Size = UDim2.new(0.45, -4, 1, 0),
			kind = if count > 0 then "primary" else "quiet",
			icon = "FILTER",
			iconSize = 24,
			text = if count > 0 then `FILTER {count}` else "FILTER",
			textSize = Theme.SMALL,
			onPress = function()
				open(state.filter, function()
					draw()
					onChange()
				end)
			end,
		})
		Kit.button(root, {
			Name = "Sort",
			Position = UDim2.fromScale(0.45, 0),
			Size = UDim2.fromScale(0.55, 1),
			kind = "quiet",
			icon = "SORT",
			iconSize = 24,
			text = state.sort,
			textSize = Theme.SMALL,
			onPress = function()
				local at = table.find(Lineup.SORTS, state.sort) :: number
				state.sort = Lineup.SORTS[at % #Lineup.SORTS + 1]
				draw()
				onChange()
			end,
		})
	end
	draw()
	return { root = root, refresh = draw }
end

return Filters
