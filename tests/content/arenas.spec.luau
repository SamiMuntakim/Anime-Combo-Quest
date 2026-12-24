--!strict
-- The battle backdrops and the sounds: the data is whole, every stage has a
-- place, and nothing asks for a sound that isn't there.

local fs = require("@lune/fs")

local Arenas = require("../../src/client/Battle/Arenas")
local Moves = require("../../src/shared/Data/Moves")
local SongIds = require("../../src/client/UI/SongIds")
local SoundIds = require("../../src/client/Battle/SoundIds")
local Stages = require("../../src/shared/Data/Stages")
local UltSounds = require("../../src/client/Battle/UltSounds")

local FOLDER = "src/client/Battle/Arenas"

local function count(pixels: string, palette: any, holes: boolean): number
	local total = 0
	for run, key in string.gmatch(pixels, "(%d+)(%a)") do
		assert(palette[key] or (holes and key == "Z"), `no colour {key}`)
		total += tonumber(run) :: number
	end
	return total
end

return function(t: any)
	t.describe("battle backdrops", function()
		local names = { Lanterns = "../../src/client/Battle/ArenaData" }
		for _, file in fs.readDir(FOLDER) do
			local name = string.match(file, "^(%a+)%.luau$") :: string
			if name ~= "init" then
				names[name] = `../../{FOLDER}/{name}`
			end
		end

		for name, path in names do
			t.it(`{name} is complete and small enough`, function()
				local source = string.gsub(path, "^%.%./%.%./", "")
				assert(#fs.readFile(source .. ".luau") < 200_000, "Studio scripts hold 200,000 characters")
				local data = (require :: any)(path)
				assert(data.width <= 1024 and data.height <= 1024)
				t.expect(count(data.pixels, data.palette, false)).toBe(data.width * data.height)
				local strip = data.strip
				if strip then
					assert(strip.height <= 1024 and strip.height % strip.frames == 0)
					assert(strip.x + strip.width <= data.width)
					assert(strip.y + strip.height / strip.frames <= data.height)
					t.expect(count(strip.pixels, data.palette, true)).toBe(strip.width * strip.height)
				end
				-- Phones have little image memory.
				local memory = (data.width * data.height + (if strip then strip.width * strip.height else 0)) * 4
				assert(memory <= 1_750_000, `{memory} bytes`)
			end)
		end

		t.it("every place is drawn and every drawing has a place", function()
			local used = {}
			for _, name in Arenas.PLACES do
				assert(names[name], `no arena {name}`)
				used[name] = true
			end
			for name in names do
				assert(used[name], `{name} is never shown`)
			end
		end)

		t.it("every chapter has its own place", function()
			for _, chapter in Stages.chapters do
				local place = string.match(chapter.stages[1], "^[^-]+") :: string
				assert(Arenas.PLACES[place], `chapter {place} has no arena`)
			end
			t.expect(Arenas.pick("s1-05")).toBe("Harbor")
			t.expect(Arenas.pick("wave-17")).toBe("Storm")
			t.expect(Arenas.pick("wave-71", 4)).toBe("MidnightRailway")
			t.expect(Arenas.pick("arena-revenge-3")).toBe("Colosseum")
			t.expect(Arenas.pick("raid-2")).toBe("Lair")
			t.expect(Arenas.pick("dummy")).toBe("Yard")
			t.expect(Arenas.pick("something-new")).toBe(Arenas.DEFAULT)
		end)
	end)

	t.describe("sounds", function()
		t.it("every sound and song has its file, and every file its id", function()
			for name in SoundIds do
				assert(fs.isFile(`assets/sounds/{name}.wav`), `no file for {name}`)
			end
			for name in SongIds do
				assert(fs.isFile(`assets/sounds/music/{name}.ogg`), `no file for {name}`)
			end
			for _, file in fs.readDir("assets/sounds") do
				local name = string.match(file, "^(.+)%.wav$")
				assert(not name or SoundIds[name], `{file} is in no table`)
			end
		end)

		t.it("every Ult lands with a sound of its own", function()
			local ults = {}
			for id, move in Moves do
				if move.slot == "ULT" then
					ults[id] = true
					assert(SoundIds[UltSounds.byMove[id] or ""], `{id} has no sound in UltSounds`)
				end
			end
			for id in UltSounds.byMove do
				assert(ults[id], `UltSounds: no Ult called {id}`)
			end
		end)

		t.it("nothing plays a sound that doesn't exist", function()
			local function walk(folder: string)
				for _, entry in fs.readDir(folder) do
					local path = `{folder}/{entry}`
					if fs.isDir(path) then
						if entry ~= "SpriteData" then
							walk(path)
						end
					elseif string.match(entry, "%.luau$") then
						local source = fs.readFile(path)
						for call in string.gmatch(source, "Sound%.play(%b())") do
							for cue in string.gmatch(call, '"([%a_]+)"') do
								assert(SoundIds[cue] or cue == "resource" or cue == "reveal_", `{path} plays "{cue}"`)
							end
						end
						for cue in string.gmatch(source, 'sfx:play%("([%a_]+)"') do
							assert(SoundIds[cue], `{path} plays "{cue}"`)
						end
					end
				end
			end
			walk("src/client")
			for _, rarity in { "rare", "epic", "legendary", "mythic" } do
				assert(SoundIds["reveal_" .. rarity], rarity)
			end
		end)
	end)
end
