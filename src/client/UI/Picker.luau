--!strict
-- One button that says what is chosen, and a window with everything to choose
-- from: in place of a long row of buttons.

local Button = require("./Button")
local Grid = require("./Grid")
local Icon = require("./Icon")
local Overlay = require("./Overlay")
local Props = require("./Props")
local Theme = require("./Theme")

local Picker = {}

export type Option = {
	id: string,
	text: string,
	name: string?, -- the button's Name; the picker's own name and the id if left out
	icon: string?,
	note: string?, -- a small second line
}

local CELL = Vector2.new(210, 58)
local GAP = 8
local TALLEST = 6 -- rows before the window scrolls

local OWN = { "options", "selected", "onPick", "title", "columns" }

local function open(props: Props.Props, name: string, selected: string, pick: (Option) -> ())
	local options: { Option } = props.options
	local columns = math.min(props.columns or 2, #options)
	local rows = math.min(math.ceil(#options / columns), TALLEST)
	local width = columns * (CELL.X + GAP) - GAP + Grid.INSET.X
	local window = Overlay.window({
		title = props.title or "CHOOSE",
		size = Vector2.new(math.max(width, 300) + 40, rows * (CELL.Y + GAP) - GAP + Grid.INSET.Y + 78),
	})
	Grid.new(window.body, {
		Name = "Choices",
		Position = UDim2.fromOffset((window.size.X - width) // 2, 0),
		Size = UDim2.new(0, width, 1, 0),
		cell = CELL,
		gap = GAP,
		columns = columns,
		items = options,
		render = function(parent: Instance, option: Option)
			return Button.new(parent, {
				Name = option.name or `{name}_{option.id}`,
				Size = UDim2.fromOffset(CELL.X, CELL.Y),
				kind = if option.id == selected then "picked" else "quiet",
				icon = option.icon,
				text = option.text,
				note = option.note,
				textSize = Theme.SMALL,
				onPress = function()
					window.close()
					if option.id ~= selected then
						pick(option)
					end
				end,
			}).root
		end,
	})
end

-- Options: options ({ id, text, name, icon, note }), selected (an id; the first if left
-- out), title (of the window), columns (default 2), onPick(id), and those of a button.
-- With `text` the button always says that, and not what is chosen.
function Picker.new(parent: Instance, props: Props.Props): Button.Button
	local options: { Option } = props.options
	local selected = options[1]
	for _, option in options do
		selected = if option.id == props.selected then option else selected
	end
	local all: Props.Props = {
		Name = "Picker",
		kind = "quiet",
		textSize = Theme.SMALL,
		text = selected.text,
		icon = selected.icon,
	}
	for key, value in props do
		if not table.find(OWN, key) then
			all[key] = value
		end
	end
	all.onPress = function(button: Button.Button)
		open(props, all.Name, selected.id, function(option)
			selected = option
			if button.root.Parent and not props.text then
				button:setText(option.text)
				if button.glyph and option.icon then
					button:setIcon(option.icon)
				end
			end
			Props.call(props.onPick, option.id)
		end)
	end
	local button = Button.new(parent, all)
	Icon.new(button.face, "ARROW_DOWN", {
		Name = "Opens",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
	})
	return button
end

return Picker
