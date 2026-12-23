--!strict
-- Every story scene against the rules of docs/01-gameplay/story-bible.md. A
-- chapter without any scenes isn't written yet and is left alone.

local Fighters = require("../../src/shared/Data/Fighters")
local Scenes = require("../../src/shared/Data/Scenes")
local StageData = require("../../src/shared/Data/Stages")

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

return function(t)
	type Found = { id: string, lines: Scenes.Scene }

	local function scenesOf(chapter: StageData.Chapter): ({ Found }, number)
		local out: { Found } = {}
		if chapter.intro then
			table.insert(out, { id = `{chapter.name}: intro`, lines = chapter.intro })
		end
		local stages = 0
		for _, stageId in chapter.stages do
			local scenes = (StageData.get(stageId) :: StageData.StageDef).scenes
			if scenes then
				stages += 1
				assert(scenes.before or scenes.after, `{stageId}: empty scenes`)
				local music = scenes.music
				assert(not music or (Scenes.MUSIC[music] and scenes.before), `{stageId}: no such music, or no "before"`)
				for part, lines in scenes :: any do
					if part == "music" then
						continue
					end
					assert(part == "before" or part == "after", `{stageId}: no such part as "{part}"`)
					table.insert(out, { id = `{stageId}: {part}`, lines = lines })
				end
			end
		end
		return out, stages
	end

	local function checkLine(at: string, line: any)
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
		local lower = string.lower(text)
		for word in string.gmatch(lower, "%a+") do
			assert(not table.find(BLOCKED, word), `{at}: "{word}" is on the blocklist`)
		end
		for _, phrase in PHRASES do
			assert(not string.find(lower, phrase, 1, true), `{at}: "{phrase}" is on the blocklist`)
		end
	end

	t.describe("Story scenes", function()
		t.it("have 2 to 5 lines by known speakers, short enough and clean", function()
			local checked = 0
			for _, chapter in StageData.chapters do
				for _, scene in (scenesOf(chapter)) do
					local count = #scene.lines
					assert(
						count >= Scenes.MIN_LINES and count <= Scenes.MAX_LINES,
						`{scene.id}: {count} lines, not {Scenes.MIN_LINES} to {Scenes.MAX_LINES}`
					)
					for i, line in scene.lines do
						checkLine(`{scene.id}, line {i}`, line)
						checked += 1
					end
				end
			end
			t.expect(checked > 0).toBe(true)
		end)

		t.it("a written chapter has an intro and 4 to 6 stages with scenes, both bosses among them", function()
			for _, chapter in StageData.chapters do
				local scenes, stages = scenesOf(chapter)
				if #scenes == 0 then
					continue
				end
				assert(chapter.intro, `{chapter.name} has no intro`)
				assert(
					stages >= Scenes.MIN_STAGES and stages <= Scenes.MAX_STAGES,
					`{chapter.name}: {stages} stages have scenes, not {Scenes.MIN_STAGES} to {Scenes.MAX_STAGES}`
				)
				for _, index in { 5, 10 } do
					local boss = StageData.get(chapter.stages[index]) :: StageData.StageDef
					assert(boss.scenes, `{boss.id}: the boss says nothing`)
				end
			end
		end)

		t.it("Crease says it at most once a chapter", function()
			for _, chapter in StageData.chapters do
				local said = 0
				for _, scene in (scenesOf(chapter)) do
					for _, line in scene.lines do
						said += if string.find(line.text, "Unfold and explain!", 1, true) then 1 else 0
					end
				end
				assert(said <= 1, `{chapter.name}: "Unfold and explain!" {said} times`)
			end
		end)

		-- Someone new wants to fight, not read.
		t.it("at most three lines come before stage 1-3 is fought", function()
			local chapter = StageData.chapters[1]
			local lines = #(chapter.intro or {})
			for i = 1, 3 do
				local scenes = (StageData.get(chapter.stages[i]) :: StageData.StageDef).scenes or {}
				lines += #(scenes.before or {}) + (if i < 3 then #(scenes.after or {}) else 0)
			end
			t.expect(lines <= 3).toBe(true)
		end)

		t.it("the prologue, waves and Hard Mode have none", function()
			for _, id in { "prologue", "dummy", "wave-1", "h1-05", "h2-10" } do
				t.expect((StageData.get(id) :: StageData.StageDef).scenes).toBe(nil)
			end
			for _, chapter in StageData.hard do
				t.expect(chapter.intro).toBe(nil)
			end
		end)
	end)
end
