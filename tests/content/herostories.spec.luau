--!strict
-- Hero Stories: every hero has one, its scenes and fights keep to the rules, Auto has
-- a fair chance, and the rewards stay in budget.

local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Data = require("../../src/shared/Data/HeroStories")
local Mobs = require("../../src/shared/Data/Mobs")
local Moves = require("../../src/shared/Data/Moves")
local SceneRules = require("../lib/SceneRules")
local Scenes = require("../../src/shared/Data/Scenes")
local StoryPlay = require("../lib/StoryPlay")
local ToolboxRules = require("../lib/ToolboxRules")
local Units = require("../../src/shared/Data/Units")

return function(t)
	local function eachEpisode(run: (at: string, episode: Data.Episode) -> ())
		for _, hero in Data.order do
			for _, episode in Data.byId[hero].episodes do
				run(`{hero} {episode.index}`, episode)
			end
		end
	end

	local function clean(at: string, problems: { string })
		assert(#problems == 0, `{at}: {table.concat(problems, "; ")}`)
	end

	t.describe("Hero Stories", function()
		t.it("exist only for heroes who can be played, the first fourteen among them", function()
			-- A new unit may come out before its story, and a story before its unit.
			assert(#Data.order >= 14, `only {#Data.order} stories`)
			for _, hero in Data.order do
				assert(table.find(Units.roster, hero), `{hero} isn't out yet`)
			end
			for unitId in Data.files do
				assert(Units.byId[unitId], `{unitId}.luau: no such unit`)
			end
			for _, hero in Data.order do
				t.expect(#Data.byId[hero].episodes).toBe(Data.EPISODES)
			end
		end)

		t.it("have a name, a life and a title of their own that fit", function()
			local seen: { [string]: string } = {}
			local function own(kind: string, name: string, hero: string)
				assert(not seen[kind .. name], `{hero}: {kind} "{name}" is also {seen[kind .. name]}'s`)
				seen[kind .. name] = hero
				SceneRules.clean(hero, name)
			end
			for _, hero in Data.order do
				local story = Data.byId[hero]
				own("story", story.name, hero)
				assert(#story.name <= 28, `{hero}: long name`)
				assert(#story.bio >= 80 and #story.bio <= 240, `{hero}: {#story.bio} letters of life`)
				SceneRules.clean(hero, story.bio)
				own("title", story.title.name, hero)
				assert(#story.title.name <= 18 and #story.title.text <= 90, `{hero}: long title`)
				t.expect(Cosmetics.byId[`title_story_{hero}`].kind).toBe("TITLE")
				for _, episode in story.episodes do
					own("episode", episode.name, hero)
					assert(#episode.name <= 28 and #episode.text <= 80, `{hero} {episode.index}: long`)
					SceneRules.clean(hero, episode.text)
				end
			end
		end)

		t.it("lend the hero and three different friends, against Redwake and Duskveil", function()
			eachEpisode(function(at, episode)
				t.expect(#episode.team).toBe(4)
				assert(table.find(episode.team, episode.hero), `{at}: the hero isn't there`)
				local seen: { [string]: boolean } = {}
				for _, unitId in episode.team do
					assert(table.find(Units.roster, unitId) and not seen[unitId], `{at}: {unitId}`)
					seen[unitId] = true
				end
				for unitId, share in episode.hurt do
					assert(seen[unitId] and share > 0 and share < 1, `{at}: hurt {unitId}`)
				end
				assert(#episode.enemies >= 1 and #episode.enemies <= 4, at)
				for _, enemy in episode.enemies do
					local id = enemy.unitId
					assert(Mobs.byId[id], `{at}: {id}`)
					assert(string.find(id, "^redwake_") or string.find(id, "^duskveil_"), `{at}: {id} is elsewhere`)
				end
			end)
		end)

		t.it("use the toolbox by its rules, with ids of their own", function()
			local ids: { [string]: string } = {}
			local function own(at: string, id: string)
				assert(string.find(id, "^tale_"), `{at}: {id} doesn't start with tale_`)
				assert(not ids[id], `{at}: {id} is also in {ids[id]}`)
				ids[id] = at
			end
			eachEpisode(function(at, episode)
				if episode.field then
					own(at, episode.field.id)
					clean(at, ToolboxRules.field(episode.field))
				end
				local mine: { [string]: boolean } = {}
				for _, enemy in episode.enemies do
					local passive = enemy.passive
					if passive and not mine[passive.id] then -- twins share one
						mine[passive.id] = true
						own(at, passive.id)
						clean(at, ToolboxRules.passive(passive, Moves))
					end
				end
				local lineup = {}
				for i, enemy in episode.enemies do
					local mob = Mobs.byId[enemy.unitId]
					lineup[i] = { id = mob.id, kit = mob.kit, passive = enemy.passive or mob.passive }
				end
				clean(at, ToolboxRules.lineup(lineup, Moves))
			end)
		end)

		t.it("have a scene before and after, and an ending, all in good words", function()
			eachEpisode(function(at, episode)
				assert(not episode.music or Scenes.MUSIC[episode.music], `{at}: no such music`)
				t.expect(episode.epilogue ~= nil).toBe(episode.index == Data.EPISODES)
				local parts = { before = episode.before, after = episode.after, epilogue = episode.epilogue }
				local speaks = false
				for part, lines in parts :: { [string]: Scenes.Scene } do
					assert(#lines >= Scenes.MIN_LINES and #lines <= Scenes.MAX_LINES, `{at} {part}: {#lines} lines`)
					for i, line in lines do
						SceneRules.line(`{at} {part}, line {i}`, line)
						speaks = speaks or line.who == episode.hero
					end
				end
				assert(speaks, `{at}: the hero says nothing`)
			end)
		end)

		-- If this fails after a balance change: `lune run tools/story_check`.
		t.it("give Auto a fair chance, and the last episode is the hardest", function()
			local unfair = {}
			for _, hero in Data.order do
				local last = 1
				for i, episode in Data.byId[hero].episodes do
					local report = StoryPlay.auto(episode, 100)
					local problem = StoryPlay.problem(report)
					if not problem and i == Data.EPISODES and report.win > last then
						problem = "easier than an episode before it"
					end
					last = math.min(last, report.win)
					if problem then
						table.insert(unfair, `{hero} {i}: {problem}`)
					end
				end
			end
			if #unfair > 0 then
				error(`{table.concat(unfair, "\n")}\nSee "lune run tools/story_check".`)
			end
		end)

		t.it("pay a title and 20 Gems a hero", function()
			eachEpisode(function(_, episode)
				local resources: any = episode.reward.resources
				local last = episode.index == Data.EPISODES
				t.expect(resources.FREE_GEMS).toBe(if last then 20 else nil)
				t.expect(episode.reward.cosmetics).toEqual(if last then { `title_story_{episode.hero}` } else nil)
			end)
		end)
	end)
end
