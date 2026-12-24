--!strict
-- What a place looks and sounds like: the battle backdrop, and the music.

local BattleHost = require("../lib/BattleHost")
local Events = require("../../src/shared/Data/Events")
local Page = require("../../tools/ui/preview/Page")
local Stages = require("../../src/shared/Data/Stages")

return function(t: any)
	local function battle(stageId: string, calm: boolean?): (Page.Page, any)
		local page = BattleHost.page({
			state = "midgame",
			edit = function(state: any)
				state.profile.settings.reducedMotion = calm == true
				state.profile.settings.autoBattle = false
			end,
		})
		assert(page:open("Battle", { stageId = stageId }), "the battle didn't open")
		page:step(2)
		local Rig = page:module("Screens/Battle/Rig")
		return page, Rig.mount(page:find("Battle")).stage
	end

	t.describe("Ult sounds", function()
		t.it("the wind-up starts early, so the blow lands with the last hit", function()
			for _, speed in { 1, 2 } do
				local page = BattleHost.page({ state = "midgame" })
				local ids = page:module("Battle/SoundIds")
				for name, bank in page:module("UI").Sound.sfx().banks do
					bank.lead = ids[name].lead or 0 -- as if uploaded; a stand-in has no wind-up
				end
				local Sfx = page:module("Battle/Sfx")
				local real, now, cues = Sfx.play, 0, {} :: { any }
				Sfx.play = function(self: any, name: string, pitch: number?, from: number?)
					table.insert(cues, { name = name, at = now, from = from or 0 })
					return real(self, name, pitch, from)
				end
				assert(page:open("Battle", { stageId = "s1-02" }), "the battle didn't open")
				if speed == 2 then
					page:click("Speed")
				end
				for _ = 1, 60 * 30 do
					page:step(1 / 30) -- one frame
					now += 1 / 30
					if page:has("Results") then
						break
					end
				end
				local checked = 0
				for _, cue in cues do
					if string.sub(cue.name, 1, 4) == "ult_" and cue.name ~= "ult_aura" then
						local lands, nearest = cue.at + ids[cue.name].lead - cue.from, math.huge
						for _, other in cues do
							if other.name == "heavy" then
								nearest = math.min(nearest, math.abs(other.at - lands))
							end
						end
						assert(nearest < 0.07, `{cue.name} is {nearest} s off at speed {speed}`)
						checked += 1
					end
				end
				assert(checked > 0, "no Ult was played")
			end
		end)
	end)

	t.describe("Battle backdrop", function()
		t.it("shows the stage's own place and frees it on leaving", function()
			local page, stage = battle("s1-02")
			t.expect(stage.place).toBe("Harbor")
			local images = table.clone(stage.images)
			t.expect(#images).toBe(2) -- the picture and what moves
			page:run(page:module("App/Router").home)
			page:step(1)
			t.expect(stage.place).toBe(nil)
			t.expect(#stage.images).toBe(0)
			t.expect(#stage.backdrop:GetChildren()).toBe(0)
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("holds one place at a time, and keeps the tint", function()
			local page, stage = battle("wave-1")
			t.expect(stage.place).toBe("Storm")
			local tint = stage.tint
			stage:setArena("Lair")
			page:step(0.5)
			t.expect(#stage.images).toBe(2)
			t.expect(#stage.backdrop:GetChildren()).toBe(3)
			for _, piece in stage.backdrop:GetChildren() do
				t.expect(piece.ImageColor3).toBe(tint)
				t.expect(piece.Strip.ImageColor3).toBe(tint)
			end
		end)

		t.it("water and rain move, but not with reduced motion", function()
			for _, calm in { false, true } do
				local page, stage = battle("wave-1", calm)
				local first = stage.drift:GetChildren()[1]
				local at, strips = first.Position, 0
				for _ = 1, 12 do
					page:step(0.13)
					strips += if stage.backdrop.Art.Strip.Visible then 1 else 0
				end
				t.expect(first.Position == at).toBe(calm)
				t.expect(stage.drift.Visible).toBe(not calm)
				t.expect(strips > 0).toBe(not calm)
			end
		end)

		t.it("goes on without a picture when image memory is used up", function()
			local page, stage = battle("s1-02")
			page.world.services.AssetService.CreateEditableImage = function()
				error("out of memory")
			end
			stage:setArena("Village")
			page:step(0.5)
			t.expect(#stage.images).toBe(0)
			t.expect(#page.world.errors).toBe(0)
		end)
	end)

	t.describe("Music", function()
		-- As if every song were uploaded, on a day without a festival.
		local function upload(page: Page.Page): any
			for _, song in page:module("UI/SongIds") do
				song.id = 7
			end
			local Music = page:module("UI/Music")
			Music.festive = function()
				return false
			end
			return Music
		end
		local function playing(page: Page.Page): { string }
			local out = {}
			local group = page.world.services.SoundService:FindFirstChild("Music")
			for _, sound in if group then group:GetChildren() else {} do
				if sound.IsPlaying then
					table.insert(out, sound.Name)
				end
			end
			return out
		end

		t.it("is silent and quiet about it until songs are uploaded", function()
			local page = battle("s1-02")
			page:run(page:module("App/Router").home)
			page:step(2)
			t.expect(#playing(page)).toBe(0)
			t.expect(#page.world.errors + #page.world.warnings).toBe(0)
			page:open("Settings")
			t.expect(page:has("music")).toBe(false)
		end)

		t.it("crossfades from screen to screen, one song at a time", function()
			local page = Page.new({ state = "midgame" })
			local Music = upload(page)
			local Router = page:module("App/Router")
			t.expect(Music.current()).toBe("plaza")
			page:run(function()
				Router.open("Summon")
			end)
			t.expect(playing(page)).toEqual({ "summon" })
			page:step(1)
			page:run(function()
				Router.open("Units")
			end)
			t.expect(playing(page)).toEqual({ "summon", "plaza" })
			page:step(1.2)
			t.expect(playing(page)).toEqual({ "plaza" })
			page:run(function()
				Router.open("Team")
			end)
			t.expect(playing(page)).toEqual({ "plaza" })
		end)

		t.it("battles, bosses, the Arena and raids have their songs", function()
			local Music = Page.new({ state = "midgame" }):module("UI/Music")
			for id, song in { ["s1-01"] = "battle", ["wave-3"] = "battle", ["arena-2"] = "pvp", ["raid-1"] = "boss" } do
				Music.battle(id, false)
				t.expect(Music.current()).toBe(song)
			end
			Music.battle("s1-10", true)
			t.expect(Music.current()).toBe("boss")
		end)

		t.it("plays the closing song once, then the town's", function()
			local page = Page.new({ state = "midgame" })
			local Music = upload(page)
			Music.battle("s1-01", false)
			t.expect(Music.sting(true)).toBe(true)
			page:step(1)
			t.expect(playing(page)).toEqual({ "victory" })
			page:step(9)
			t.expect(playing(page)).toEqual({ "plaza" })
			-- A new battle before the end isn't interrupted by the town.
			Music.sting(false)
			page:step(1)
			Music.battle("s1-02", false)
			page:step(12)
			t.expect(playing(page)).toEqual({ "harbor" })
		end)

		t.it("every world has its song, every range of bosses too", function()
			local page = Page.new({ state = "midgame" })
			local Music = upload(page)
			local seen = {}
			for chapter, world in Music.WORLDS do
				t.expect(Music.forStage(`s{chapter}-03`, false)).toBe(world)
				t.expect(Music.forStage(`h{chapter}-03`, false)).toBe(world)
				t.expect(seen[world]).toBe(nil)
				seen[world] = true
				local boss = if chapter <= 5 then "boss" else "boss_hard"
				t.expect(Music.forStage(`s{chapter}-05`, true)).toBe(boss)
				t.expect(Music.forStage(`s{chapter}-10`, true)).toBe(if chapter == 10 then "boss_editor" else boss)
			end
			t.expect(#Music.WORLDS).toBe(#Stages.chapters)
			t.expect(#Music.BOSSES).toBe(#Stages.chapters)
			t.expect(Music.forStage("h10-10", true)).toBe("boss_editor")
			t.expect(Music.forStage("event-2", false)).toBe("event")
			t.expect(Music.forStage("event-5", true)).toBe("boss")
			t.expect(Music.forStage("raid-1", true)).toBe("raid")
			for _, id in { "wave-3", "dummy", "prologue", "something-new" } do
				t.expect(Music.forStage(id, false)).toBe("battle")
			end
			-- Deep waves are in the worlds, ten in each.
			t.expect(Music.forStage("wave-60", true)).toBe("boss")
			t.expect(Music.forStage("wave-61", false)).toBe(Music.WORLDS[3])
			t.expect(Music.forStage("wave-70", true)).toBe(Music.BOSSES[3])
			t.expect(Music.forStage("wave-131", false)).toBe(Music.WORLDS[10])
			t.expect(Music.forStage("wave-141", false)).toBe(Music.WORLDS[1])
			-- They all play, one after the other.
			local songs = page:module("UI/SongIds")
			for _, id in { "s1-01", "s6-05", "s10-10", "raid-1", "event-1", "s9-01" } do
				Music.battle(id, id == "s6-05" or id == "s10-10")
				t.expect(songs[Music.current()] ~= nil).toBe(true)
				page:step(1)
				t.expect(playing(page)).toEqual({ Music.current() })
			end
			t.expect(Music.current()).toBe("keep")
		end)

		t.it("a song that isn't uploaded yet is played by its stand-in", function()
			local page = Page.new({ state = "midgame" })
			local songs = page:module("UI/SongIds")
			for name, song in songs do
				local steps, at = 0, song
				while at.standIn do
					assert(songs[at.standIn], `{name} has a stand-in that is no song`)
					at = songs[at.standIn]
					steps += 1
					assert(steps < 5, `{name} goes round in circles`)
				end
			end
			for _, name in { "plaza", "summon", "battle", "boss", "pvp" } do
				songs[name].id = 7
			end
			local Music = page:module("UI/Music")
			for id, song in { ["s3-01"] = "battle", ["raid-1"] = "boss", ["event-1"] = "battle", ["s4-02"] = "battle" } do
				Music.battle(id, false)
				t.expect(Music.current()).toBe(song)
			end
			Music.battle("s10-10", true)
			t.expect(Music.current()).toBe("boss")
			songs.boss_hard.id = 7
			Music.battle("s10-10", true)
			t.expect(Music.current()).toBe("boss_hard")
		end)

		t.it("a scene has its own song, and gives the stage back", function()
			local page = Page.new({ state = "midgame" })
			local Music = upload(page)
			Music.play("harbor")
			page:step(1)
			local over = Music.scene("soft")
			page:step(1)
			t.expect(playing(page)).toEqual({ "scene_soft" })
			-- The battle behind it has to wait.
			Music.battle("s3-01", false)
			t.expect(Music.current()).toBe("scene_soft")
			t.expect(Music.sting(true)).toBe(false)
			Music.battle("s3-01", false)
			local tense = Music.scene("tense")
			over()
			t.expect(Music.current()).toBe("scene_tense")
			tense()
			tense()
			over()
			page:step(1)
			t.expect(playing(page)).toEqual({ "court" })
			-- In the middle of a closing song: the town is next.
			Music.sting(true)
			Music.scene("soft")()
			page:step(10)
			t.expect(playing(page)).toEqual({ "plaza" })
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("the song a scene cut off goes on where it stopped", function()
			local page = Page.new({ state = "midgame" })
			local Music = upload(page)
			local group = page.world.services.SoundService:FindFirstChild("Music")
			Music.play("harbor")
			page:step(1)
			local before = group:FindFirstChild("harbor")
			local over = Music.scene("soft")
			page:step(1)
			t.expect(before.IsPlaying).toBe(false) -- paused, not gone
			t.expect(group:FindFirstChild("harbor")).toBe(before)
			over()
			t.expect(before.IsPlaying).toBe(true)
			page:step(1)
			t.expect(playing(page)).toEqual({ "harbor" })
			t.expect(group:FindFirstChild("harbor")).toBe(before)
			t.expect(before.Volume > 0).toBe(true)
			-- So short that the song never fell silent.
			Music.scene("tense")()
			page:step(1)
			t.expect(group:FindFirstChild("harbor")).toBe(before)
			-- The game went on to something else meanwhile: that plays, from its start.
			over = Music.scene("soft")
			page:step(1)
			Music.battle("s3-01", false)
			over()
			page:step(1)
			t.expect(playing(page)).toEqual({ "court" })
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("a scene without a song makes the other one quiet", function()
			local page = Page.new({ state = "midgame" })
			local Music = upload(page)
			page:module("UI/SongIds").scene_soft.id = 0
			Music.play("harbor")
			local over = Music.scene("soft")
			page:step(1)
			t.expect(playing(page)).toEqual({ "harbor" })
			local group = page.world.services.SoundService:FindFirstChild("Music")
			t.expect(group.Volume < 0.2).toBe(true)
			over()
			page:step(1)
			t.expect(group.Volume).toBeCloseTo(0.6)
		end)

		t.it("the town has its festival song while it is decorated", function()
			local page = Page.new({
				state = "midgame",
				now = Events.list[1].startsAt + 86400,
				edit = function(state: any)
					state.flags.EVENTS = true
				end,
			})
			for _, song in page:module("UI/SongIds") do
				song.id = 7
			end
			local Music = page:module("UI/Music")
			page:run(function()
				page:module("App/Router").open("Team")
			end)
			t.expect(Music.current()).toBe("festival")
			Music.screen("Home")
			t.expect(Music.current()).toBe("festival")
			Music.screen("Summon")
			t.expect(Music.current()).toBe("summon")
			Music.festive = function()
				return false
			end
			Music.screen("Units")
			t.expect(Music.current()).toBe("plaza")
		end)

		t.it("ducks, comes back, and follows the setting", function()
			local page = Page.new({ state = "midgame" })
			local Music = upload(page)
			Music.play("battle")
			local group = page.world.services.SoundService:FindFirstChild("Music")
			local over = Music.duck()
			page:step(1)
			t.expect(group.Volume < 0.2).toBe(true)
			over()
			over()
			page:step(1)
			t.expect(group.Volume).toBeCloseTo(0.6)
			page:open("Settings")
			page:click("music.Slider")
			page:step(0.2)
			t.expect(group.Volume).toBeCloseTo(page.server.state.profile.settings.music)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)
	end)
end
