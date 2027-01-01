--!strict
-- Menu colours and text sizes, on top of the battle screen's Theme. Everything
-- is in pixels of the 960×540 reference canvas; one art pixel is 2 of those.

local Battle = require("../Battle/Theme")

-- Five steps from outline to highlight, plus the text colour that reads on it.
export type Tone = { deep: Color3, base: Color3, light: Color3, shine: Color3, text: Color3 }
export type ToneName =
	"panel"
	| "raised"
	| "quiet"
	| "main"
	| "snow"
	| "danger"
	| "gold"
	| "blue"
	| "red"
	| "green"
	| "pink"
	| "violet"
	| "teal"
	| "RARE"
	| "EPIC"
	| "LEGENDARY"
	| "MYTHIC"

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local INK = Battle.OUTLINE
local PANEL_LIGHT = rgb(39, 69, 107)

local function tone(deep: Color3, base: Color3, light: Color3, shine: Color3, text: Color3?): Tone
	return { deep = deep, base = base, light = light, shine = shine, text = text or WHITE }
end

local Theme = {}

Theme.CANVAS = Vector2.new(960, 540)
Theme.PIXEL = 2 -- canvas pixels per art pixel

-- Slim and tall: headings, numbers and short labels. A capital is about half as high as the
-- size says, because the font keeps room above and below its letters.
Theme.FONT = Battle.FONT
Theme.SMALL = 20
Theme.LABEL = 26
Theme.HEADING = 34
Theme.TITLE = 50
Theme.HUGE = 68
-- Everything that is a sentence.
Theme.FONT_BODY = Enum.Font.BuilderSansMedium
Theme.BODY = 18
Theme.NOTE = 16

Theme.INK = INK
Theme.TEXT = WHITE
Theme.MUTED = rgb(169, 195, 218)
Theme.GOLD = Battle.GOLD
Theme.GOOD = rgb(120, 235, 130)
Theme.BAD = rgb(255, 120, 110)
Theme.READY = rgb(236, 52, 64)
Theme.PANEL = Battle.PANEL
Theme.PANEL_LIGHT = PANEL_LIGHT
Theme.EDGE = Battle.EDGE

local TONES: { [string]: Tone } = {
	panel = tone(rgb(14, 27, 48), Battle.PANEL, Battle.EDGE, rgb(169, 212, 238)),
	raised = tone(rgb(20, 37, 64), PANEL_LIGHT, rgb(93, 138, 176), rgb(165, 203, 228)),
	quiet = tone(rgb(22, 40, 63), rgb(47, 80, 119), rgb(109, 155, 192), rgb(185, 220, 240)),
	-- The one main action of a screen: the red of the gate in town.
	main = tone(rgb(110, 20, 32), rgb(204, 51, 64), rgb(242, 114, 106), rgb(255, 208, 192)),
	-- Titles, and what is chosen.
	snow = tone(rgb(91, 143, 180), rgb(207, 232, 244), rgb(242, 251, 255), rgb(255, 255, 255)),
	-- What can't be undone: dark with a red edge, so it is never taken for the main action.
	danger = tone(rgb(36, 12, 22), rgb(84, 32, 44), rgb(242, 114, 106), rgb(255, 196, 180)),
	gold = tone(rgb(176, 72, 20), rgb(255, 158, 36), rgb(255, 214, 70), rgb(255, 246, 170)),
	blue = tone(rgb(20, 56, 110), rgb(43, 108, 184), rgb(114, 182, 236), rgb(205, 234, 255)),
	red = tone(rgb(110, 18, 44), rgb(214, 48, 66), rgb(255, 118, 110), rgb(255, 196, 180)),
	green = tone(rgb(16, 88, 64), rgb(36, 162, 98), rgb(112, 228, 128), rgb(206, 255, 200)),
	pink = tone(rgb(20, 80, 110), rgb(42, 134, 172), rgb(127, 208, 234), rgb(210, 244, 255)),
	violet = tone(rgb(28, 52, 104), rgb(58, 92, 174), rgb(138, 170, 240), rgb(208, 220, 255)),
	teal = tone(rgb(14, 74, 92), rgb(24, 142, 158), rgb(93, 226, 207), rgb(200, 255, 244)),
	RARE = tone(rgb(26, 58, 128), rgb(52, 112, 206), rgb(96, 165, 250), rgb(196, 224, 255)),
	EPIC = tone(rgb(74, 28, 128), rgb(134, 68, 204), rgb(192, 132, 252), rgb(232, 208, 255)),
	LEGENDARY = tone(rgb(138, 62, 12), rgb(224, 134, 20), rgb(251, 191, 36), rgb(255, 240, 160)),
	MYTHIC = tone(rgb(120, 14, 60), rgb(214, 44, 88), rgb(251, 113, 133), rgb(255, 210, 206)),
}

function Theme.tone(name: string?): Tone
	return TONES[name or "panel"] or error(`no tone called {name}`)
end

-- The colour of words on a tone: dark on snow and the bright golds, light on everything else.
function Theme.inkOn(name: string): Color3
	return if name == "snow" or name == "gold" or name == "LEGENDARY" then Theme.INK else Theme.TEXT
end

Theme.RARITIES = { "RARE", "EPIC", "LEGENDARY", "MYTHIC" }
Theme.ELEMENT_COLOR = Battle.ELEMENT_COLOR
Theme.STATE_LABEL = Battle.STATE_LABEL
Theme.unitStyle = Battle.style

-- Backgrounds behind a unit's portrait, by element.
function Theme.elementTone(element: string): Tone
	local color = Battle.ELEMENT_COLOR[element] or Battle.EDGE
	return tone(color:Lerp(INK, 0.72), color:Lerp(INK, 0.45), color, color:Lerp(WHITE, 0.55))
end

function Theme.toColor(value: { number }): Color3
	return rgb(value[1], value[2], value[3])
end

return Theme
