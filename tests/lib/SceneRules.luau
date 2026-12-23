--!strict
-- What every spoken line in the game has to keep to (docs/01-gameplay/story-bible.md).
-- For the chapters' scenes and the Hero Stories.

local Fighters = require("../../src/shared/Data/Fighters")
local Scenes = require("../../src/shared/Data/Scenes")

-- Whole words, lower case. A net for slips, not a list of everything forbidden.
local BLOCKED = {
	-- Too rough, or no business of a game for children.
	"kill",
	"kills",
	"killed",
	"murder",
	"blood",
	"bloody",
	"corpse",
	"hell",
	"damn",
	"god",
	"gods",
	"devil",
	"sexy",
	"bet",
	"casino",
	"idiot",
	-- No line says what to buy.
	"robux",
	"buy",
	-- Other people's stories.
	"naruto",
	"sasuke",
	"hokage",
	"konoha",
	"chakra",
	"sharingan",
	"luffy",
	"zoro",
	"nakama",
	"goku",
	"vegeta",
	"saiyan",
	"kamehameha",
	"ichigo",
	"bankai",
	"zanpakuto",
	"shinigami",
	"tanjiro",
	"nezuko",
	"hashira",
	"gojo",
	"sukuna",
	"eren",
	"titan",
	"titans",
	"deku",
	"quirk",
	"quirks",
	"berserk",
	"griffith",
}
local PHRASES = { "believe it", "plus ultra", "soul society", "domain expansion", "wall maria", "king of the pirates" }

local SceneRules = {}

-- The same net for a name or a sentence outside a scene.
function SceneRules.clean(at: string, text: string)
	local lower = string.lower(text)
	for word in string.gmatch(lower, "%a+") do
		assert(not table.find(BLOCKED, word), `{at}: "{word}" is on the blocklist`)
	end
	for _, phrase in PHRASES do
		assert(not string.find(lower, phrase, 1, true), `{at}: "{phrase}" is on the blocklist`)
	end
end

-- Throws with `at` in front if the line breaks a rule.
function SceneRules.line(at: string, line: any)
	for key in line do
		assert(key == "who" or key == "text" or key == "mood" or key == "side", `{at}: no such field as "{key}"`)
	end
	assert(Scenes.CAST[line.who] or pcall(Fighters.get, line.who), `{at}: nobody is called "{line.who}"`)
	assert(not line.mood or Scenes.MOODS[line.mood], `{at}: no mood "{line.mood}"`)
	assert(not line.side or Scenes.SIDES[line.side], `{at}: no side "{line.side}"`)
	local text = line.text
	local letters = utf8.len(text) or 0
	assert(letters > 0 and letters <= Scenes.MAX_LETTERS, `{at}: {letters} letters, most is {Scenes.MAX_LETTERS}`)
	assert(string.match(text, "^%S.*%S$"), `{at}: spaces around the text`)
	assert(string.match(text, '[%.!%?"]$'), `{at}: no full stop, "!" or "?" at the end`)
	assert(not string.match(text, "[\n<>]"), `{at}: line breaks and < > don't work here`)
	SceneRules.clean(at, text)
end

return table.freeze(SceneRules)
