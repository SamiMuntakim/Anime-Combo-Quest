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
local PANEL_LIGHT = rgb(66, 56, 118)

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
Theme.MUTED = rgb(178, 170, 208)
Theme.GOLD = Battle.GOLD
Theme.GOOD = rgb(120, 235, 130)
Theme.BAD = rgb(255, 120, 110)
Theme.READY = rgb(236, 52, 64)
Theme.PANEL = Battle.PANEL
Theme.PANEL_LIGHT = PANEL_LIGHT
Theme.EDGE = Battle.EDGE

local TONES: { [string]: Tone } = {
	panel = tone(rgb(20, 17, 34), Battle.PANEL, Battle.EDGE, rgb(142, 128, 190)),
	raised = tone(rgb(34, 29, 54), PANEL_LIGHT, rgb(112, 100, 158), rgb(160, 146, 208)),
	quiet = tone(rgb(40, 34, 64), rgb(76, 67, 112), rgb(120, 108, 166), rgb(176, 162, 220)),
	gold = tone(rgb(176, 72, 20), rgb(255, 158, 36), rgb(255, 214, 70), rgb(255, 246, 170)),
	blue = tone(rgb(24, 50, 140), rgb(48, 108, 224), rgb(110, 182, 255), rgb(196, 230, 255)),
	red = tone(rgb(110, 18, 44), rgb(214, 48, 66), rgb(255, 118, 110), rgb(255, 196, 180)),
	green = tone(rgb(16, 88, 64), rgb(36, 162, 98), rgb(112, 228, 128), rgb(206, 255, 200)),
	pink = tone(rgb(110, 20, 92), rgb(214, 56, 146), rgb(255, 130, 190), rgb(255, 208, 230)),
	violet = tone(rgb(62, 26, 124), rgb(124, 62, 214), rgb(186, 130, 255), rgb(226, 200, 255)),
	teal = tone(rgb(14, 74, 92), rgb(24, 142, 158), rgb(93, 226, 207), rgb(200, 255, 244)),
	RARE = tone(rgb(26, 58, 128), rgb(52, 112, 206), rgb(96, 165, 250), rgb(196, 224, 255)),
	EPIC = tone(rgb(74, 28, 128), rgb(134, 68, 204), rgb(192, 132, 252), rgb(232, 208, 255)),
	LEGENDARY = tone(rgb(138, 62, 12), rgb(224, 134, 20), rgb(251, 191, 36), rgb(255, 240, 160)),
	MYTHIC = tone(rgb(120, 14, 60), rgb(214, 44, 88), rgb(251, 113, 133), rgb(255, 210, 206)),
}

function Theme.tone(name: string?): Tone
	return TONES[name or "panel"] or error(`no tone called {name}`)
end

-- The colour of words on a tone: dark on the bright golds, light on everything else.
function Theme.inkOn(name: string): Color3
	return if name == "gold" or name == "LEGENDARY" then Theme.INK else Theme.TEXT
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
