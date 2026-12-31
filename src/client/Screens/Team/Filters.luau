--!strict
-- The one button above a roster grid, and its window: what to show, and in what order.

local Kit = require("../../UI")
local Lineup = require("./Lineup")

local Theme = Kit.Theme

local Filters = {}

type Group = { key: string, title: string, options: { string }, words: { [string]: string }?, icons: boolean? }

local PITCH, TALL = 48, 42 -- a row, and its buttons: seven rows on a phone

local GROUPS: { Group } = {
	{ key = "starts", title = "STARTS WITH", options = Lineup.STATES, icons = true },
	{ key = "chases", title = "CHASES ON", options = Lineup.STATES, icons = true },
	{ key = "role", title = "ROLE", options = Lineup.ROLES },
	{ key = "element", title = "ELEMENT", options = Lineup.ELEMENTS, icons = true },
	{ key = "rarity", title = "RARITY", options = Lineup.RARITIES },
	{ key = "grade", title = "BEST GRADE", options = Lineup.GRADES, icons = true },
}

type State = { filter: Lineup.Filter, sort: Lineup.Sort }

-- Asks what to show. `onChange` runs with every tap, so the grid behind answers
-- at once.
local function open(state: State, onChange: () -> ())
	local window = Kit.window({ title = "FILTER & SORT", size = Vector2.new(640, 474) })
	local list = Kit.group(window.body, { Name = "Groups", Size = UDim2.new(1, 0, 1, -62) })
	local values = state.filter :: any
	local function draw()
		list:ClearAllChildren()
		local function title(text: string, y: number)
			Kit.heading(list, text, {
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.fromOffset(136, TALL),
				TextSize = Theme.SMALL,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Theme.GOLD,
			})
		end
		title("ORDER BY", 0)
		for i, sort in Lineup.SORTS do
			Kit.button(list, {
				Name = "Sort_" .. sort,
				Position = UDim2.fromOffset(142 + (i - 1) * 114, 0),
				Size = UDim2.fromOffset(108, TALL),
				kind = if sort == state.sort then "picked" else "quiet",
				text = sort,
				textSize = Theme.SMALL,
				onPress = function()
					state.sort = sort
					draw()
					onChange()
				end,
			})
		end
		for row, group in GROUPS do
			local y = row * PITCH
			title(group.title, y)
			local wide = if group.icons then 58 else 108
			for i, option in group.options do
				local on = values[group.key] == option
				Kit.button(list, {
					Name = `{group.key}_{option}`,
					Position = UDim2.fromOffset(142 + (i - 1) * (wide + 6), y),
					Size = UDim2.fromOffset(wide, TALL),
					kind = if on then "picked" else "quiet",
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

-- The button, 44 high. `state` is kept by the caller and changed here.
function Filters.bar(parent: Instance, props: { [string]: any }, state: State, onChange: () -> ()): Bar
	local root = Kit.group(parent, props)
	root.Name = "FilterBar"
	local function draw()
		root:ClearAllChildren()
		local count = Lineup.count(state.filter)
		Kit.button(root, {
			Name = "Filter",
			Size = UDim2.fromScale(1, 1),
			kind = if count > 0 then "picked" else "quiet",
			icon = "FILTER",
			iconSize = 24,
			text = if count > 0 then `FILTER {count}  •  BY {state.sort}` else `FILTER  •  BY {state.sort}`,
			textSize = Theme.SMALL,
			onPress = function()
				open(state, function()
					draw()
					onChange()
				end)
			end,
		})
	end
	draw()
	return { root = root, refresh = draw }
end

return Filters
