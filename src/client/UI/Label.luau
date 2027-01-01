--!strict
-- Text. `heading` is for titles, numbers and short words: words get the pixel font (TitleFont),
-- numbers the slim one. `body` is the font for sentences.

local Casing = require("./Casing")
local Props = require("./Props")
local Theme = require("./Theme")
local TitleFont = require("./TitleFont")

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

-- Shrinks to its box instead of spilling over.
local function shrink(label: TextLabel, least: number)
	label.TextWrapped = true
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = label.TextSize
	limit.MinTextSize = least
	limit.Parent = label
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
		shrink(label, 8)
	end
	label.Parent = parent
	return label
end

-- Words in capitals are shown as "Normal Words", also those set later (see Casing).
-- Options: outline (px, default none; only for words over a picture), fit, raw (a name a player
-- picked: shown as it is, in the slim font), title (pixel font even with a number behind the words).
function Label.heading(parent: Instance, text: string, props: Props.Props): TextLabel
	local all: Props.Props = { Font = Theme.FONT, TextSize = Theme.LABEL }
	for key, value in props do
		all[key] = value
	end
	-- A line of words is never taller than its box.
	local size: UDim2? = all.Size
	if size and size.Y.Scale == 0 and size.Y.Offset > 0 then
		all.TextSize = math.min(all.TextSize, size.Y.Offset)
	end
	local label =
		make(parent, if props.raw then text else Casing.title(text), { "outline", "fit", "raw", "title" }, all)
	if not props.raw then
		-- The pixel font is wide, so its words shrink rather than spill.
		local shrinks = props.fit or props.AutomaticSize or props.TextWrapped
		local function dress()
			if TitleFont.suits(label.Text, props.title) then
				label.FontFace = TitleFont.FACE
				if not shrinks then
					shrinks = true
					shrink(label, 12)
				end
			else
				label.Font = Theme.FONT
			end
		end
		dress()
		label:GetPropertyChangedSignal("Text"):Connect(function()
			local shown = Casing.title(label.Text)
			if shown ~= label.Text then
				label.Text = shown
			end
			dress()
		end)
	end
	local thickness = props.outline or 0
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
