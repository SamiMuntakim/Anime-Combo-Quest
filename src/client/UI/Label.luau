--!strict
-- Text. `heading` is the outlined pixel font for titles, numbers and short
-- words; `body` is the readable font for sentences.

local Props = require("./Props")
local Theme = require("./Theme")

local Label = {}

-- UIStroke ignores UIScale, so outlines are resized whenever the canvas is. Each one
-- keeps its width as an attribute: a weak table would lose strokes that are still on
-- screen, because Luau forgets an instance that only the game tree holds.
local WIDTH = "Width"
local canvasScale = 1

function Label.outline(parent: Instance, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.LineJoinMode = Enum.LineJoinMode.Miter
	stroke.Color = color
	stroke.Thickness = thickness * canvasScale
	stroke:SetAttribute(WIDTH, thickness)
	stroke.Parent = parent
	return stroke
end

-- `gui` is what everything is drawn in.
function Label.setCanvasScale(scale: number, gui: Instance)
	if scale == canvasScale then
		return
	end
	canvasScale = scale
	for _, stroke in gui:GetDescendants() do
		local width: any = if stroke:IsA("UIStroke") then stroke:GetAttribute(WIDTH) else nil
		if width then
			(stroke :: UIStroke).Thickness = width * scale
		end
	end
end

local function make(parent: Instance, text: string, options: { string }, props: Props.Props): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.TextColor3 = Theme.TEXT
	label.Text = text
	Props.apply(label, props, options)
	if props.fit then
		-- Shrinks to its box instead of spilling over.
		label.TextWrapped = true
		label.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = label.TextSize
		limit.MinTextSize = 8
		limit.Parent = label
	end
	label.Parent = parent
	return label
end

-- Options: outline (px, default 2, 0 for none), fit.
function Label.heading(parent: Instance, text: string, props: Props.Props): TextLabel
	local all: Props.Props = { Font = Theme.FONT, TextSize = Theme.LABEL }
	for key, value in props do
		all[key] = value
	end
	local label = make(parent, text, { "outline", "fit" }, all)
	local thickness = props.outline or 2
	if thickness > 0 then
		Label.outline(label, Theme.INK, thickness)
	end
	return label
end

-- Options: fit. Left aligned and wrapped unless told otherwise.
function Label.body(parent: Instance, text: string, props: Props.Props): TextLabel
	local all: Props.Props = {
		Font = Theme.FONT_BODY,
		TextSize = Theme.BODY,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		all[key] = value
	end
	return make(parent, text, { "fit" }, all)
end

return Label
