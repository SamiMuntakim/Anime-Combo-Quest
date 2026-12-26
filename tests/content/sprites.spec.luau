--!strict
-- Checks imported character sprites against the combat data.

local fs = require("@lune/fs")

local IconData = require("../../src/client/Battle/IconData")
local Mobs = require("../../src/shared/Data/Mobs")
local MoveClip = require("../../src/client/Battle/MoveClip")
local Moves = require("../../src/shared/Data/Moves")
local Stages = require("../../src/shared/Data/Stages")
local Units = require("../../src/shared/Data/Units")
local Worlds = require("../../src/client/Battle/Worlds")

-- Art of former raid bosses, which the giants of The Last Rampart wear in other colours.
local GIANTS: { [string]: boolean } = { raid_basalt = true, raid_wildroot = true, raid_redmoon = true }

local ROOT = "src/client/Battle/SpriteData"
local POSES = { "IDLE", "DASH", "HURT", "AIR", "KNOCKDOWN", "KNOCKBACK", "KO" }

local function load(path: string): any
	return (require :: any)(`../../{ROOT}/{path}`)
end

-- Decode just the standing cell. Its visible height is independent of the
-- on-screen scale, including for the larger raid bosses.
local function idleBounds(sheet: any, cell: number, index: number): (number, number)
	local columns = sheet.width // cell
	local left, top = index % columns * cell, index // columns * cell
	local first, last, pos = cell, -1, 0
	for run, color in string.gmatch(sheet.pixels, "(%d+)(%a)") do
		local finish = pos + (tonumber(run) :: number)
		if sheet.palette[color] then
			for pixel = pos, finish - 1 do
				local x, y = pixel % sheet.width - left, pixel // sheet.width - top
				if x >= 0 and x < cell and y >= 0 and y < cell then
					first = math.min(first, y)
					last = math.max(last, y)
				end
			end
		end
		pos = finish
		if pos >= (top + cell) * sheet.width then
			break
		end
	end
	return first, last
end

-- Painted art: a character for each pixel, "!" and two digits for a transparent run.
local function checkPacked(id: string, sheet: any, palette: any)
	assert(sheet.width <= 1024 and sheet.height <= 1024, `{id}: bigger than 1024x1024`)
	local total = 0
	for _, part in sheet.packed do
		local solid = string.gsub(part, "!(.)(.)", function(high: string, low: string)
			for i, digit in { high, low } do
				local byte = string.byte(digit)
				total += (if byte > 92 then byte - 36 else byte - 35) * (if i == 1 then 91 else 1)
			end
			return ""
		end)
		total += #solid
		for i = 33, 126 do
			if string.find(solid, string.char(i), 1, true) then
				assert(palette[i], `{id}: no colour {i}`)
			end
		end
	end
	assert(total == sheet.width * sheet.height, `{id}: {total} pixels don't fill the sheet`)
end

local function checkSheet(id: string, name: string, cell: number, cells: number)
	local sheet = load(`{id}/{name}`)
	if sheet.packed then
		checkPacked(id, sheet, sheet.palette)
		return
	end
	local total = 0
	for run in string.gmatch(sheet.pixels, "(%d+)%a") do
		total += tonumber(run) :: number
	end
	assert(total == sheet.width * sheet.height, `{id}/{name}: {total} pixels don't fill the sheet`)
	assert(sheet.width <= 1024 and sheet.height <= 1024, `{id}/{name}: bigger than 1024x1024`)
	assert(sheet.width // cell * (sheet.height // cell) >= cells, `{id}/{name}: missing cells`)
end

-- The other forms of units, by the folder of their art.
local forms: { [string]: { kit: any } } = {}
for _, unitId in Units.order do
	local def = Units.byId[unitId]
	if def.form then
		local kit = table.clone(def.kit) :: any
		for slot, moveId in def.form.kit do
			kit[slot] = moveId
		end
		forms[def.form.id] = { kit = kit }
	end
end

return function(t: any)
	t.describe("character sprites", function()
		for _, id in fs.readDir(ROOT) do
			if not fs.isDir(`{ROOT}/{id}`) then
				continue
			end
			local data = load(id)

			t.it(`{id}: standing art and addressable effect frames`, function()
				local crop = (IconData.portraits :: { [string]: any })[id]
				local top, bottom
				if data.rects then
					local page, _, y, _, high = table.unpack(data.rects[data.poses.IDLE.start + 1])
					assert(page == 1, "the first idle frame is on another sheet than the portrait")
					if data.cell == 448 then
						assert(high == 200, "Expected a 200px standing frame")
					end
					assert(math.abs(high * data.displaySize / data.cell - data.bodyHeight) < 1)
					top, bottom = y, y + high - 1
				else
					top, bottom = idleBounds(load(`{id}/Body`), data.cell, data.poses.IDLE.start)
					assert(bottom - top + 1 == 84)
				end
				assert(crop and crop.y <= top and top - crop.y <= 8, `{id}: portrait misses the head`)
				assert(crop.faceX >= crop.x and crop.faceX + crop.faceSize <= crop.x + crop.size)
				assert(crop.faceY >= crop.y and crop.faceY + crop.faceSize <= crop.y + crop.size)
				local fx = load(`{id}/Effects`)
				for name, effect in data.effects do
					assert(#effect.rects == effect.count and effect.pixels > 0 and effect.display > 0, name)
					for _, xy in effect.rects do
						local page = if fx.pages then fx.pages[xy[3]] else fx
						assert(xy[1] >= 0 and xy[1] + (xy[4] or effect.pixels) <= page.width, name)
						assert(xy[2] >= 0 and xy[2] + (xy[5] or effect.pixels) <= page.height, name)
					end
				end
			end)

			t.it(`{id}: sheets are complete`, function()
				local last, lastEffect = 0, 0
				for _, group in { data.poses, data.moves } do
					for _, clip in group do
						last = math.max(last, clip.start + #clip.frames)
					end
				end
				for _, effect in data.effects do
					lastEffect = math.max(lastEffect, effect.start + effect.count)
				end
				if data.rects then
					local body = load(`{id}/Body`)
					for i = 1, last do
						local page, x, y, w, h = table.unpack(data.rects[i])
						local sheet = body.pages[page]
						assert(x >= 0 and y >= 0 and x + w <= sheet.width and y + h <= sheet.height, `cell {i}`)
					end
					for i = data.poses.IDLE.start + 1, data.poses.IDLE.start + #data.poses.IDLE.frames do
						assert(data.rects[i][1] == 1, "idle frames must share the first sheet")
					end
					for _, sheet in body.pages do
						checkPacked(id, sheet, body.palette)
					end
				else
					checkSheet(id, "Body", data.cell, last)
				end
				local fx = load(`{id}/Effects`)
				if fx.pages then
					for _, sheet in fx.pages do
						checkPacked(id, sheet, fx.palette)
					end
				else
					checkSheet(id, "Effects", data.cell, lastEffect)
				end
			end)

			t.it(`{id}: has every pose and a clip for every move`, function()
				for _, pose in POSES do
					assert(data.poses[pose], `missing {pose}`)
				end
				local owner: any = Units.byId[id] or forms[id] or Mobs.byId[id]
				if not owner then
					assert(GIANTS[id], `nobody wears {id}`)
					return
				end
				for slot, moveId in owner.kit do
					local clip = data.moves[slot]
					assert(clip, `missing {slot}`)
					local hits = math.max(Moves[moveId].hits, 1)
					local times = MoveClip.hitTimes(clip, hits)
					assert(#times == hits, `{slot}: {#times} hit times for {hits} hits`)
					for i, at in times do
						assert(clip.frames[MoveClip.frameAt(clip, at)].hit, `{slot}: hit {i} is off the contact frame`)
						assert(i == 1 or at > times[i - 1], `{slot}: hits out of order`)
					end
				end
			end)

			t.it(`{id}: clones and held effects have what they need`, function()
				for slot, clip in data.moves do
					for _, clone in clip.clones or {} do
						assert(clone.first <= clone.last and clone.last <= #clip.frames, `{slot}: bad clone frames`)
					end
					for _, event in clip.events do
						for _, step in event.track or {} do
							local art = data.effects[event.effect]
							assert(step.cell < art.count and step.ms > 0, `{slot}: bad track for {event.effect}`)
						end
						if event.pin == "orb" then
							for i = event.first, event.last do
								local frame = clip.frames[i]
								assert(frame.orb and frame.orbScale, `{slot}: frame {i} has no orb`)
							end
						end
					end
				end
			end)
		end
	end)

	t.it("both forms of a unit share their frames, so it can change in the middle of a clip", function()
		for _, unitId in Units.order do
			local form = Units.byId[unitId].form
			if form then
				local own, other = load(Units.byId[unitId].visualManifestId), load(form.id)
				assert(other.moves.REVERT, `{form.id} has no way back`)
				for _, group in { "poses", "moves" } do
					for name, clip in own[group] do
						local twin = other[group][name]
						assert(twin.start == clip.start and #twin.frames == #clip.frames, `{form.id}: {name}`)
						for i, frame in clip.frames do
							assert(twin.frames[i].ms == frame.ms, `{form.id}: {name} frame {i}`)
						end
					end
				end
				assert(not other.aura or other.effects[other.aura.effect], `{form.id}: no such aura`)
			end
		end
	end)

	t.it("double-width cells lie side by side inside the sheet", function()
		for _, id in fs.readDir(ROOT) do
			local wide = if fs.isDir(`{ROOT}/{id}`) then load(id).wide else nil
			if wide then
				local body = load(`{id}/Body`)
				local columns = body.width // 128
				for _, cell in wide do
					assert(cell % columns + 1 < columns and cell // columns < body.height // 128, `{id}: cell {cell}`)
				end
			end
		end
	end)

	t.it("every mob has sprites, its own or another mob's in other colours", function()
		local known: { [string]: boolean } = {}
		for _, world in Worlds do
			for id, look in world.standIns do
				assert(Mobs.byId[id], `{id} is no mob`)
				local lender = Mobs.byId[look.sheet] or GIANTS[look.sheet]
				assert(lender, `{id} borrows from {look.sheet}, which is no mob`)
				assert(fs.isDir(`{ROOT}/{look.sheet}`), `{look.sheet} has no sprites`)
				known[id] = true
			end
			for moveId in world.staging do
				assert(Moves[moveId], `staging for unknown move {moveId}`)
			end
			for stageId in world.tips do
				assert(Stages.get(stageId), `tip for unknown stage {stageId}`)
			end
		end
		for _, id in Mobs.order do
			assert(known[id] or fs.isDir(`{ROOT}/{id}`), `{id} has no sprites`)
		end
	end)

	t.describe("move clip timing", function()
		local function frame(ms: number, hit: boolean?): MoveClip.ClipFrame
			return { ms = ms, hit = hit }
		end
		local clip: MoveClip.Clip =
			{ start = 0, loop = false, frames = { frame(100), frame(100, true), frame(200, true) }, events = {} }

		t.it("holds the last frame, or wraps when looping", function()
			assert(MoveClip.frameAt(clip, 0) == 1)
			assert(MoveClip.frameAt(clip, 0.15) == 2)
			assert(MoveClip.frameAt(clip, 9) == 3)
			local loop = table.clone(clip)
			loop.loop = true
			assert(MoveClip.frameAt(loop, 0.45) == 1)
		end)

		t.it("gives leftover hits to the last contact", function()
			local one, three = MoveClip.hitTimes(clip, 1), MoveClip.hitTimes(clip, 3)
			assert(#one == 1 and one[1] == 0.2)
			assert(#three == 3 and three[1] == 0.1 and three[2] == 0.2)
		end)

		t.it("uses the pack's own hit times when the counts agree", function()
			local timed = table.clone(clip)
			timed.frames =
				{ frame(100), { ms = 100, hit = true, hits = { 0, 90 } }, { ms = 200, hit = true, hits = { 50 } } }
			local three = MoveClip.hitTimes(timed, 3)
			assert(math.abs(three[2] - 0.19) < 1e-9 and math.abs(three[3] - 0.25) < 1e-9)
			assert(MoveClip.hitTimes(timed, 2)[2] == 0.2)
		end)
	end)
end
