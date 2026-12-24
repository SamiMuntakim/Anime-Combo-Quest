--!strict
-- Loads generated sprite sheets (SpriteData/<defId>) into EditableImages, so art
-- can be previewed in Studio without uploading anything. Once sheets are
-- uploaded, only this module changes: `content` becomes the asset id.
--
-- Two formats: a single module with one sheet of generic poses, or a folder
-- from tools/sprites/import_character.py with Body and Effects sheets plus a
-- clip for each of the unit's moves.
--
-- Image memory is small on phones and Roblox names no number, so only the
-- sheets used last are kept, and whatever doesn't fit is left out: every caller
-- must cope with no sheet. Published games also need "Allow Mesh / Image APIs"
-- (docs/06-production-and-launch/studio-checklist.md).

local AssetService = game:GetService("AssetService")

local Manifests = require("./Manifests")
local MoveClip = require("./MoveClip")

export type EffectAnim = {
	start: number,
	count: number,
	ms: number,
	loop: boolean,
	rects: { { number } },
	pixels: number,
	display: number,
	smooth: boolean?,
}

export type Sheet = {
	sheetId: string,
	content: any,
	cell: number,
	columns: number,
	feetY: number, -- feet line inside a cell, in pixels
	displaySize: number, -- on-screen cell size in reference-canvas pixels
	bodyHeight: number?, -- standing height on the canvas
	poses: { [string]: MoveClip.Clip },
	moves: { [string]: MoveClip.Clip }, -- by kit slot; empty for generic sheets
	drawn: { [string]: any }, -- those of `moves` that are really this slot's art
	effects: { [string]: EffectAnim },
	motionCell: number,
	motionFeet: number,
	motionScale: number,
	anchors: { [number]: { number } },
	wide: { [number]: number }?, -- long poses: cell + 1 -> first of the two sheet cells that hold it
	-- Painted art (import_character.py `large`): frames of any size on several sheets.
	-- cell + 1 -> { sheet, x, y, width, height, feet x, feet y }. No other form can have it.
	rects: { [number]: { number } }?,
	pages: { any }?, -- the content of each sheet; `content` is the first
	smooth: boolean?, -- not pixel art: blend when it is scaled
	revert: Revert?,
	skin: Skin?, -- whose colours the body has
	small: boolean?, -- only what SMALL names is in it (Sprites.small)
}

-- Whole pictures (body and smoke) of a unit leaving this form.
export type Revert = { cell: number, columns: number, count: number, ms: number, feetY: number }

-- A skin that shifts the palette (Data/Cosmetics Recolor). `key` names it in the cache.
export type Skin = {
	key: string,
	recolor: { hue: number, saturation: number, value: number, keepSkin: boolean },
}

type Crop = { x: number, y: number, size: number }
export type Head = { content: any, smooth: boolean? }

local Sprites = {}

-- What we made, up to `room` bytes; the one not used for longest goes first.
type Entry = { value: any, bytes: number, used: number }
type Shelf = { entries: { [string]: Entry }, bytes: number, room: number, full: number }

local MB = 1e6
local LEAST = 16 * MB
local RECOVER = 60 -- seconds without trouble until a shelf may be full again

local function newShelf(full: number): Shelf
	return { entries = {}, bytes = 0, room = full, full = full }
end

-- Bodies, "sheet" or "sheet#skin", and the silhouettes only battles need, "sheet/shape",
-- with the number of the page for painted art. A painted hero is 5 to 7 MB as a body and a
-- quarter of that as a silhouette. Its 5 to 20 MB of effects are on no shelf: see `holdEffects`.
local bodies, extras = newShelf(48 * MB), newShelf(32 * MB)
-- Portraits: just the head, about 0.03 MB each, so a whole roster fits.
local heads = newShelf(8 * MB)
local failedAt = -RECOVER
-- Everything somebody still draws from, after it left its shelf, by shelf and key.
local alive: { [Shelf]: { [string]: any } } = {}
for _, shelf in { bodies, extras, heads } do
	alive[shelf] = setmetatable({}, { __mode = "v" }) :: any
end
local uses = 0
-- What left a shelf. A label may still show it, so it is destroyed later, in `sweep`.
local dropped: { [any]: { shelf: Shelf, key: string } } = {}

-- The images of something on a shelf.
local function objectsOf(shelf: Shelf, value: any): { any }
	if shelf == extras then
		return { value.Object }
	end
	local out = {}
	for i, content in value.pages or { value.content } do
		out[i] = content.Object
	end
	return out
end

local function drop(shelf: Shelf, key: string)
	local entry = shelf.entries[key]
	shelf.bytes -= entry.bytes
	shelf.entries[key] = nil
	dropped[entry.value] = { shelf = shelf, key = key }
end

local function trim(shelf: Shelf)
	if os.clock() - failedAt > RECOVER then
		shelf.room = shelf.full
	end
	while shelf.bytes > shelf.room do
		local oldest: string? = nil
		for key, entry in shelf.entries do
			if not oldest or entry.used < shelf.entries[oldest].used then
				oldest = key
			end
		end
		if not oldest then
			return
		end
		drop(shelf, oldest)
	end
end

local function store(shelf: Shelf, key: string, value: any, bytes: number)
	uses += 1
	shelf.entries[key] = { value = value, bytes = bytes, used = uses }
	shelf.bytes += bytes
	alive[shelf][key] = value
	dropped[value] = nil
	trim(shelf)
end

-- `bytes` is asked for only if it has to go back on the shelf.
local function take(shelf: Shelf, key: string, bytes: (() -> number)?): any
	local entry = shelf.entries[key]
	if entry then
		uses += 1
		entry.used = uses
		return entry.value
	end
	local value = alive[shelf][key]
	if value and bytes then
		store(shelf, key, value, bytes())
	end
	return if bytes then value else nil
end

-- This device holds less than we thought, at least right now.
local function shrink()
	failedAt = os.clock()
	for _, shelf in { bodies, extras } do
		shelf.room = math.max(LEAST, shelf.bytes * 0.75)
		trim(shelf)
	end
end

-- Brighter than this is skin. On these sheets the outlines of skin and leather are darker
-- still; recoloured, they became green, blue and red specks.
local SKIN_FROM = 0.45
local SKIN_FROM_ON: { [string]: number } = { black_wolf = 0.2, awakened_wolf = 0.2 }

-- Peach to brown, plus the rosy shade some units have on the dark side of a face
-- or arm. Hair and clothes in these hues are more saturated.
local function isSkinTone(hue: number, saturation: number, value: number, from: number): boolean
	return (hue <= 40 or hue >= 340) and saturation >= 0.25 and saturation <= 0.76 and value >= from
end

-- The same palette with its hue, saturation and brightness shifted.
local function shifted(palette: { [string]: { number } }, recolor: any, sheetId: string): { [string]: { number } }
	local from = SKIN_FROM_ON[sheetId] or SKIN_FROM
	local out = {}
	for key, rgb in palette do
		local h, s, v = Color3.fromRGB(rgb[1], rgb[2], rgb[3]):ToHSV()
		if recolor.keepSkin and isSkinTone(h * 360, s, v, from) then
			out[key] = rgb
			continue
		end
		local color = Color3.fromHSV(
			(h + recolor.hue / 360) % 1,
			math.clamp(s * recolor.saturation, 0, 1),
			math.clamp(v * recolor.value, 0, 1)
		)
		out[key] = { math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255) }
	end
	return out
end

-- Pixels are run-length encoded as "<count><palette letter>" pairs. Letters missing
-- from the palette (Z) are transparent. Reads bytes, not pieces of string: a big sheet
-- has 80,000 pairs, and a battle loads about 20 sheets. `rows` stops early.
-- Painted art would only get longer that way: it has a character for every pixel instead
-- (its palette goes by byte), and "!" with two digits for a transparent run.
-- `rest` is called now and then, and may yield.
local REST_EVERY = 4096
local function decode(data: any, white: boolean?, rows: number, rest: (() -> ())?): buffer
	local steps = 0
	local size = data.width * rows * 4
	local out = buffer.create(size)
	local packed = table.create(255, 0)
	for key, rgb in data.palette do
		local byte = if type(key) == "number" then key else string.byte(key)
		packed[byte] = if white then 0xFFFFFFFF else rgb[1] + rgb[2] * 0x100 + rgb[3] * 0x10000 + 0xFF000000
	end
	local at = 0
	if data.packed then
		local function digit(byte: number): number
			return if byte > 92 then byte - 36 else byte - 35
		end
		for _, part in data.packed do
			local bytes = buffer.fromstring(part)
			local i, last = 0, buffer.len(bytes)
			while i < last and at < size do
				steps += 1
				if rest and steps % REST_EVERY == 0 then
					rest()
				end
				local byte = buffer.readu8(bytes, i)
				if byte == 33 then
					at += (digit(buffer.readu8(bytes, i + 1)) * 91 + digit(buffer.readu8(bytes, i + 2))) * 4
					i += 3
				else
					buffer.writeu32(out, at, packed[byte])
					at += 4
					i += 1
				end
			end
		end
		return out
	end
	local text = buffer.fromstring(data.pixels)
	local i, last = 0, buffer.len(text)
	while i < last and at < size do
		steps += 1
		if rest and steps % REST_EVERY == 0 then
			rest()
		end
		local count, byte = buffer.readu8(text, i) - 48, buffer.readu8(text, i + 1)
		i += 2
		while byte < 58 do -- another digit
			count = count * 10 + byte - 48
			byte = buffer.readu8(text, i)
			i += 1
		end
		local stop = at + count * 4
		local value = packed[byte]
		if value ~= 0 then
			for j = at, math.min(stop, size) - 4, 4 do
				buffer.writeu32(out, j, value)
			end
		end
		at = stop
	end
	return out
end

-- Nil once the device's image memory is used up: Roblox gives nothing then, or
-- an error. That costs little, so asking again later is fine.
local function toImage(width: number, height: number, pixels: () -> buffer): any
	local size = Vector2.new(width, height)
	local ok, image = pcall(function()
		return AssetService:CreateEditableImage({ Size = size })
	end)
	if not ok or not image then
		shrink()
		return nil
	end
	image:WritePixelsBuffer(Vector2.zero, size, pixels())
	return Content.fromObject(image)
end

local function draw(data: any, white: boolean?, rows: number?): any
	local height = rows or data.height
	return toImage(data.width, height, function()
		return decode(data, white, height)
	end)
end

-- Copies a rectangle from one picture to another.
local function copy(
	from: buffer,
	fromWidth: number,
	x: number,
	y: number,
	to: buffer,
	toWidth: number,
	toX: number,
	toY: number,
	w: number,
	h: number
)
	for row = 0, h - 1 do
		buffer.copy(to, ((toY + row) * toWidth + toX) * 4, from, ((y + row) * fromWidth + x) * 4, w * 4)
	end
end

-- One sheet of a body or of effects that has several.
local function pageOf(data: any, page: number): any
	if not data.pages then
		return data
	end
	local out = table.clone(data.pages[page])
	out.palette = data.palette
	return out
end

local function bytesOf(data: any): number
	if data.pages then
		local total = 0
		for _, page in data.pages do
			total += page.width * page.height * 4
		end
		return total
	end
	return data.width * data.height * 4
end

-- One generated picture as image content; the caller destroys its `Object`. Nil
-- without image memory.
function Sprites.image(data: any): any
	return draw(data)
end

local shared: { [any]: any } = {}

-- A small picture that stays for good, such as the icons. Without image memory it
-- is empty, the second value is false, and the next call tries again.
function Sprites.shared(data: any): (any, boolean)
	local content = shared[data] or draw(data)
	shared[data] = content
	return content or Content.none, content ~= nil
end

-- Generic sheets give one speed per pose; clips give every frame a length.
local function toClip(pose: any): MoveClip.Clip
	if pose.frames then
		return pose
	end
	local frames: { MoveClip.ClipFrame } = {}
	for i = 1, pose.count do
		frames[i] = { ms = 1000 / pose.fps }
	end
	return { start = pose.start, loop = pose.loop, frames = frames, events = {} }
end

-- What Battle/Templates ask for beyond the usual poses, held still: cut from the unit's
-- own Attack and Skill.
local function addPoses(poses: { [string]: MoveClip.Clip }, moves: { [string]: MoveClip.Clip })
	local attack = moves.ATTACK
	if not attack then
		return
	end
	local function contact(clip: MoveClip.Clip): number
		for i, frame in clip.frames do
			if frame.hit then
				return i
			end
		end
		return 1
	end
	local function part(clip: MoveClip.Clip, first: number, last: number): MoveClip.Clip
		return {
			start = clip.start + first - 1,
			loop = false,
			frames = table.move(clip.frames, first, last, 1, {}),
			events = {},
		}
	end
	local cast = moves.SKILL or attack
	local lands, casts = contact(attack), contact(cast)
	poses.WINDUP = poses.WINDUP or part(cast, math.max(1, casts - 1), math.max(1, casts - 1))
	poses.CAST = poses.CAST or part(cast, casts, casts)
	poses.ATTACK = poses.ATTACK or part(attack, lands, #attack.frames)
	poses.CHASE = poses.CHASE or part(attack, lands, lands)
end

local function moduleOf(sheetId: string): Instance?
	local folder = script.Parent:FindFirstChild("SpriteData")
	return if folder then folder:FindFirstChild(sheetId) else nil
end

local function partOf(module: Instance, name: string): any
	local part = module:FindFirstChild(name)
	return if part then (require :: any)(part) else nil
end

-- The body's pixels, in the colours of the skin.
local function bodyOf(sheetId: string, module: Instance, skin: Skin?): any
	local body = partOf(module, "Body") or (require :: any)(module)
	if skin then
		body = table.clone(body)
		body.palette = shifted(body.palette, skin.recolor, sheetId)
	end
	return body
end

local function load(sheetId: string, module: Instance, skin: Skin?): (Sheet?, number)
	local data = (require :: any)(module)
	local body = bodyOf(sheetId, module, skin)
	local pages: { any } = {}
	for i = 1, if body.pages then #body.pages else 1 do
		local page = draw(pageOf(body, i))
		if not page then
			for _, made in pages do
				made.Object:Destroy()
			end
			return nil, 0
		end
		pages[i] = page
	end
	if data.smooth and not data.sharpEffects then
		for _, effect in data.effects do
			effect.smooth = true
		end
	end
	local poses = {}
	for name, pose in data.poses do
		poses[name] = toClip(pose)
	end
	addPoses(poses, data.moves or {})

	return {
		sheetId = sheetId,
		content = pages[1],
		cell = data.cell,
		columns = if body.pages then 1 else body.width // data.cell,
		feetY = data.feetY,
		displaySize = data.displaySize,
		bodyHeight = data.bodyHeight,
		poses = poses,
		moves = table.clone(data.moves or {}),
		drawn = data.moves or {},
		effects = data.effects or {},
		motionCell = data.motionCell or data.cell,
		motionFeet = data.motionFeet or data.feetY,
		motionScale = data.motionScale or data.displaySize / data.cell,
		anchors = data.anchors or {},
		wide = data.wide,
		rects = data.rects,
		pages = if body.pages then pages else nil,
		smooth = data.smooth,
		revert = data.revert,
		skin = skin,
	},
		bytesOf(body)
end

-- What people on the plaza and most figures in menus do. A big unit is 4 to 7 MB with all
-- its poses and about 1 MB with these.
local SMALL_COLUMNS = 8
local SMALL_WIDTH, SMALL_GAP = 640, 2 -- the same for painted art

-- The same sheet with only a few clips in it, packed anew. A long pose keeps a place of
-- its own among the cells and has its two halves after them, as in the big sheet.
local function loadSmall(sheetId: string, module: Instance, skin: Skin?): (Sheet?, number)
	local data = (require :: any)(module)
	local body = bodyOf(sheetId, module, skin)
	local cell = data.cell
	local sources: { number } = {} -- cell in the big sheet, by cell + 1 in this one
	local anchors: { [number]: { number } } = {}
	local wide: { [number]: number } = {}
	local halves: { { cell: number, from: number } } = {}
	local function clip(pose: any): MoveClip.Clip?
		if not pose then
			return nil
		end
		local out = table.clone(toClip(pose))
		local start = out.start
		out.start = #sources
		for i = 0, #out.frames - 1 do
			local from = start + i
			table.insert(sources, from)
			anchors[#sources] = (data.anchors or {})[from + 1]
			local double = (data.wide or {})[from + 1]
			if double then
				table.insert(halves, { cell = #sources, from = double })
			end
		end
		return out
	end
	local poses: { [string]: any }, moves: { [string]: any } = {}, {}
	poses.IDLE, poses.DASH = clip(data.poses.IDLE), clip(data.poses.DASH)
	if data.moves then
		moves.ATTACK = clip(data.moves.ATTACK)
	else
		poses.ATTACK = clip(data.poses.ATTACK)
	end
	for _, half in halves do
		if #sources % SMALL_COLUMNS == SMALL_COLUMNS - 1 then
			table.insert(sources, -1) -- both halves go in one row
		end
		wide[half.cell] = #sources
		table.insert(sources, half.from)
		table.insert(sources, half.from + 1)
	end

	local width, height, content = 0, 0, nil :: any
	local rects: { [number]: { number } }? = nil
	if data.rects then
		-- Frames of any size, in rows.
		local packed: { { number } } = {}
		local x, y, high = 0, 0, 0
		width = SMALL_WIDTH
		for i, from in sources do
			local rect = table.clone(data.rects[from + 1])
			if x + rect[4] > width then
				x, y, high = 0, y + high + SMALL_GAP, 0
			end
			rect[1], rect[2], rect[3] = 1, x, y
			packed[i] = rect
			x += rect[4] + SMALL_GAP
			high = math.max(high, rect[5])
		end
		rects, height = packed, y + high
		content = toImage(width, height, function()
			local out = buffer.create(width * height * 4)
			local pages: { [number]: buffer } = {}
			for i, from in sources do
				local rect, to = data.rects[from + 1], packed[i]
				local page = pageOf(body, rect[1])
				local all = pages[rect[1]] or decode(page, false, page.height)
				pages[rect[1]] = all
				copy(all, page.width, rect[2], rect[3], out, width, to[2], to[3], rect[4], rect[5])
			end
			return out
		end)
	else
		local columns = body.width // cell
		width, height = SMALL_COLUMNS * cell, math.ceil(#sources / SMALL_COLUMNS) * cell
		if width * height >= body.width * body.height then
			return nil, 0 -- nothing to gain
		end
		content = toImage(width, height, function()
			local all, out = decode(body, false, body.height), buffer.create(width * height * 4)
			for i, from in sources do
				if from >= 0 then
					local x, y = (i - 1) % SMALL_COLUMNS * cell, (i - 1) // SMALL_COLUMNS * cell
					copy(all, body.width, from % columns * cell, from // columns * cell, out, width, x, y, cell, cell)
				end
			end
			return out
		end)
	end
	if not content then
		return nil, 0
	end
	return {
		sheetId = sheetId,
		content = content,
		cell = cell,
		columns = SMALL_COLUMNS,
		feetY = data.feetY,
		displaySize = data.displaySize,
		bodyHeight = data.bodyHeight,
		poses = poses,
		moves = moves,
		drawn = data.moves or {},
		effects = {},
		motionCell = data.motionCell or cell,
		motionFeet = data.motionFeet or data.feetY,
		motionScale = data.motionScale or data.displaySize / cell,
		anchors = anchors,
		wide = if next(wide) then wide else nil,
		rects = rects,
		pages = if rects then { content } else nil,
		smooth = data.smooth,
		skin = skin,
		small = true,
	},
		width * height * 4
end

local function getSheet(sheetId: string, skin: Skin?): Sheet?
	local module = moduleOf(sheetId)
	if not module then
		return nil
	end
	local key = if skin then `{sheetId}#{skin.key}` else sheetId
	local known: Sheet? = take(bodies, key, function()
		return bytesOf(partOf(module, "Body") or (require :: any)(module))
	end)
	if known then
		return known
	end
	local ok, sheet, bytes = pcall(load, sheetId, module, skin)
	if not ok then
		warn(`sprite sheet {sheetId} failed to load, using placeholder: {sheet}`)
		return nil
	end
	if sheet then
		store(bodies, key, sheet, bytes)
	end
	return sheet
end

-- The big sheet will do if it is here already.
local function getSmall(sheetId: string, skin: Skin?): Sheet?
	local whole = if skin then `{sheetId}#{skin.key}` else sheetId
	local key = whole .. "~"
	local known: Sheet? = take(bodies, key) or take(bodies, whole)
	if known then
		return known
	end
	local module = moduleOf(sheetId)
	if not module then
		return nil
	end
	local ok, sheet, bytes = pcall(loadSmall, sheetId, module, skin)
	if ok and sheet then
		store(bodies, key, sheet, bytes)
		return sheet
	end
	return getSheet(sheetId, skin)
end

-- A borrowed sheet: the mob's art in other colours. Mobs know one or two moves,
-- so their attack stands in for the rest.
local function getBorrowed(defId: string, manifest: Manifests.Manifest, small: boolean?): Sheet?
	local sheet = (if small then getSmall else getSheet)(
		manifest.sheet,
		{ key = "as_" .. defId, recolor = manifest.recolor }
	)
	if sheet then
		local moves: { [string]: any } = sheet.moves
		for _, slot in { "SKILL", "ULT", "CHASE" } do
			if not sheet.drawn[slot] then -- a small sheet leaves out moves that are drawn
				moves[slot] = moves.ATTACK
			end
		end
	end
	return sheet
end

-- The silhouettes of painted art at half size, a quarter of the memory. Every frame starts on
-- a pixel of its own (`bodyCell` knows where), and a pixel is solid if any of its four was.
local function drawHalf(data: any, rects: { [number]: { number } }, page: number): any
	local width, height = (data.width + 1) // 2, (data.height + 1) // 2
	return toImage(width, height, function()
		local all, out = decode(data, true, data.height), buffer.create(width * height * 4)
		for _, rect in rects do
			if rect[1] ~= page then
				continue
			end
			local left, top = rect[2], rect[3]
			for y = 0, rect[5] - 1 do
				local from = ((top + y) * data.width + left) * 4
				local to = ((top // 2 + y // 2) * width + left // 2) * 4
				for x = 0, rect[4] - 1 do
					if buffer.readu32(all, from + x * 4) ~= 0 then
						buffer.writeu32(out, to + x // 2 * 4, 0xFFFFFFFF)
					end
				end
			end
		end
		return out
	end)
end

local function extra(sheet: Sheet, name: string, skin: Skin?, page: number?): any
	local white = name == "white" or name == "shape"
	local key = `{sheet.sheetId}/{name}{page or 1}` .. (if skin then `#{skin.key}` else "")
	local known = take(extras, key)
	if known then
		return known
	end
	local module = moduleOf(sheet.sheetId) :: Instance
	local data = if white then partOf(module, "Body") or (require :: any)(module) else partOf(module, name)
	if not data then
		return Content.none
	end
	data = pageOf(data, page or 1)
	if skin then
		data = table.clone(data)
		data.palette = shifted(data.palette, skin.recolor, sheet.sheetId)
	end
	local half = if name == "shape" then sheet.rects else nil
	local bytes = if half then (data.width + 1) // 2 * ((data.height + 1) // 2) * 4 else data.width * data.height * 4
	-- An actor may hold it still.
	local content = take(extras, key, function()
		return bytes
	end)
	if not content then
		content = if half then drawHalf(data, half, page or 1) else draw(data, white)
		if content then
			store(extras, key, content, bytes)
		end
	end
	return content or Content.none
end

-- The same sheet in white, to swap for the body's own picture.
function Sprites.white(sheet: Sheet, page: number?): any
	return extra(sheet, "white", nil, page)
end

-- The frames as white silhouettes, for hit flashes and outlines. Painted art has them at
-- half size: place them with `bodyCell` or `showBody`, and `white` set.
function Sprites.shape(sheet: Sheet, page: number?): any
	return extra(sheet, "shape", nil, page)
end

-- Every page of the silhouettes. Whoever keeps the list never has to wait for one of them
-- to be drawn. `rest` is called after each.
function Sprites.whites(sheet: Sheet, rest: (() -> ())?): { any }
	local out = {}
	for page = 1, if sheet.pages then #sheet.pages else 1 do
		out[page] = Sprites.shape(sheet, page)
		if rest then
			rest()
		end
	end
	return out
end

-- One sheet of effects. It exists while somebody holds it: all the effects of a team don't
-- fit in Roblox's image memory, and then it gives nothing without an error in the game.
type EffectPage = {
	key: string,
	sheet: Sheet,
	page: number,
	users: number,
	image: any, -- made, but perhaps not painted yet
	content: any, -- once it is painted
	failed: boolean, -- there was no memory; the next to hold it tries again
	painter: thread?, -- half way through the pixels
}
local effectPages: { [string]: EffectPage } = {}
local queue: { EffectPage } = {}
local working = false
local SLICE = 0.006 -- seconds of a frame that painting ahead may take

local function freeEffects(entry: EffectPage)
	if effectPages[entry.key] == entry then
		effectPages[entry.key] = nil
	end
	if entry.image then
		entry.image:Destroy()
	end
	entry.image, entry.content, entry.painter = nil, nil, nil
end

-- Yields now and then, for `paintEffects`.
local function drawEffects(entry: EffectPage)
	local sheet = entry.sheet
	local data = pageOf(partOf(moduleOf(sheet.sheetId) :: Instance, "Effects"), entry.page)
	-- Many of these sheets are half empty at the bottom.
	local rows = 1
	for _, anim in sheet.effects do
		for _, rect in anim.rects do
			if (rect[3] or 1) == entry.page then
				rows = math.max(rows, math.min(rect[2] + anim.pixels, data.height))
			end
		end
	end
	local size = Vector2.new(data.width, rows)
	local ok, image = pcall(function()
		return AssetService:CreateEditableImage({ Size = size })
	end)
	if not ok or not image then
		entry.failed = true
		shrink()
		return
	end
	entry.image = image
	image:WritePixelsBuffer(Vector2.zero, size, decode(data, false, rows, coroutine.yield))
	entry.content = Content.fromObject(image)
end

-- Paints until it is done, or until `stop` (os.clock). Goes on where it stopped before.
local function paintEffects(entry: EffectPage, stop: number?)
	local painter = entry.painter or coroutine.create(drawEffects)
	entry.painter = painter
	repeat
		local ok, problem = coroutine.resume(painter, entry)
		if not ok then
			warn(`effects of {entry.key} failed to load: {problem}`)
			entry.failed = true
		end
	until coroutine.status(painter) == "dead" or (stop and os.clock() > stop)
	if coroutine.status(painter) == "dead" then
		entry.painter = nil
	end
end

local function work()
	working = true
	local stop = os.clock() + SLICE
	while queue[1] do
		local entry = queue[1]
		if effectPages[entry.key] ~= entry or entry.content or entry.failed then
			table.remove(queue, 1) -- let go of, done, or no memory
		elseif os.clock() > stop then
			task.wait()
			stop = os.clock() + SLICE
		else
			paintEffects(entry, stop)
		end
	end
	working = false
end

-- Keeps the sheets of these effects until the function it returns is called, and paints
-- them a little every frame. The last one to let go frees the memory at once, so whoever
-- shows an effect has to hold it too.
function Sprites.holdEffects(sheet: Sheet, names: { string }): () -> ()
	local held: { [string]: EffectPage } = {}
	for _, name in names do
		for _, rect in sheet.effects[name].rects do
			local page = rect[3] or 1
			local key = `{sheet.sheetId}/{page}`
			if held[key] then
				continue
			end
			local entry = effectPages[key]
			if not entry then
				entry = {
					key = key,
					sheet = sheet,
					page = page,
					users = 0,
					image = nil :: any,
					content = nil :: any,
					failed = true, -- to be queued below
					painter = nil :: thread?,
				}
				effectPages[key] = entry
			end
			if entry.failed then
				entry.failed = false
				table.insert(queue, entry)
			end
			entry.users += 1
			held[key] = entry
		end
	end
	if queue[1] and not working then
		task.spawn(work)
	end
	return function()
		for _, entry in held do
			entry.users -= 1
			if entry.users == 0 then
				freeEffects(entry)
			end
		end
		table.clear(held)
	end
end

-- The pictures of `sheet.revert`, in the colours of the skin: they show the body.
function Sprites.revert(sheet: Sheet): any
	return extra(sheet, "Revert", sheet.skin)
end

-- When a battle or the summon screen has closed, or before the next battle in a row:
-- nothing shows silhouettes or effects then. Destroying them frees their memory at once.
-- `keep` names the units whose extras are needed again right away.
function Sprites.releaseExtras(keep: { [string]: boolean }?)
	for _, entry in table.clone(effectPages) do
		freeEffects(entry)
	end
	local sheets = {}
	for defId in keep or {} do
		sheets[Manifests.sheetOf(defId)] = true
	end
	for key, entry in table.clone(extras.entries) do
		if not sheets[string.match(key, "^[^/]+") :: string] then
			extras.bytes -= entry.bytes
			extras.entries[key] = nil
			alive[extras][key] = nil
			entry.value.Object:Destroy()
		end
	end
end

-- Destroys the images that left the shelves, unless something in `root` shows them.
-- For the moments between two screens or battles, when nobody holds a sheet to show later.
-- Waiting for Luau to collect them could take minutes: to it an image is a few bytes.
function Sprites.sweep(root: Instance)
	if next(dropped) == nil then
		return
	end
	local shown: { [any]: boolean } = {}
	for _, node in root:GetDescendants() do
		if node:IsA("ImageLabel") or node:IsA("ImageButton") then
			local object = (node.ImageContent :: any).Object
			if object then
				shown[object] = true
			end
		end
	end
	for value, from in table.clone(dropped) do
		local objects = objectsOf(from.shelf, value)
		local seen = false
		for _, object in objects do
			seen = seen or shown[object] == true
		end
		if not seen then
			dropped[value] = nil
			if alive[from.shelf][from.key] == value then
				alive[from.shelf][from.key] = nil
			end
			for _, object in objects do
				object:Destroy()
			end
		end
	end
end

-- Whether there is art for a unit, without loading it.
function Sprites.has(defId: string): boolean
	return moduleOf(Manifests.sheetOf(defId)) ~= nil
end

-- `skin` is optional and only changes the body's colours. A unit without its own
-- art comes back in borrowed art (Manifests). Nil if there is no art, or no
-- image memory left for it.
function Sprites.get(defId: string, skin: Skin?): Sheet?
	local manifest = Manifests.borrowed(defId)
	if manifest then
		return getBorrowed(defId, manifest)
	end
	local sheetId = Manifests.sheetOf(defId)
	return getSheet(sheetId, skin) or (if skin then getSheet(sheetId) else nil)
end

-- The same for a figure that stands, runs and attacks: a much smaller picture, with
-- `small` set. Ask `get` for a sheet that has everything else.
function Sprites.small(defId: string, skin: Skin?): Sheet?
	local manifest = Manifests.borrowed(defId)
	if manifest then
		return getBorrowed(defId, manifest, true)
	end
	local sheetId = Manifests.sheetOf(defId)
	return getSmall(sheetId, skin) or (if skin then getSmall(sheetId) else nil)
end

local function getHead(sheetId: string, crop: Crop, skin: Skin?): Head?
	local bytes = crop.size * crop.size * 4
	local key = if skin then `{sheetId}#{skin.key}` else sheetId
	local known: Head? = take(heads, key, function()
		return bytes
	end)
	if known then
		return known
	end
	local module = moduleOf(sheetId)
	if not module then
		return nil
	end
	local ok, result = pcall(function(): Head?
		local page = pageOf(bodyOf(sheetId, module, skin), 1)
		local size = crop.size
		local content = toImage(size, size, function()
			local out = buffer.create(bytes)
			copy(decode(page, false, crop.y + size), page.width, crop.x, crop.y, out, size, 0, 0, size, size)
			return out
		end)
		return if content then { content = content, smooth = (require :: any)(module).smooth } else nil
	end)
	if not ok then
		warn(`portrait of {sheetId} failed to load, using its element: {result}`)
		return nil
	end
	if result then
		store(heads, key, result, bytes)
	end
	return result
end

-- A unit's portrait as a picture of its own, `crop` being where it is on the first
-- sheet (IconData.portraits). Never use `get` for this: lists show dozens of units,
-- and their whole sheets fill the image memory. Nil like `get`.
function Sprites.head(defId: string, crop: Crop, skin: Skin?): Head?
	local manifest = Manifests.borrowed(defId)
	if manifest then
		return getHead(manifest.sheet, crop, { key = "as_" .. defId, recolor = manifest.recolor })
	end
	local sheetId = Manifests.sheetOf(defId)
	return getHead(sheetId, crop, skin) or (if skin then getHead(sheetId, crop) else nil)
end

-- Shows one cell of a sheet. Art faces right; a negative width mirrors it.
function Sprites.show(label: ImageLabel, index: number, cell: number, columns: number, look: number)
	local x, y = index % columns * cell, index // columns * cell
	label.ImageRectOffset = Vector2.new(if look > 0 then x else x + cell, y)
	label.ImageRectSize = Vector2.new(cell * look, cell)
end

local function resample(label: ImageLabel, smooth: boolean?)
	label.ResampleMode = if smooth then Enum.ResamplerMode.Default else Enum.ResamplerMode.Pixelated
end

-- For labels that show a piece of `sheet.content` themselves.
function Sprites.setResample(label: ImageLabel, sheet: { smooth: boolean? })
	resample(label, sheet.smooth)
end

-- The picture a body cell is on, or its silhouette.
function Sprites.page(sheet: Sheet, page: number, white: boolean?): any
	return if white then Sprites.shape(sheet, page) elseif sheet.pages then sheet.pages[page] else sheet.content
end

-- What a label shows for one cell of a body, if a whole cell is `high` tall: rect offset,
-- rect size, anchor point, size and page. A few extended poses need their origin moved to
-- fit a 128px atlas cell, and the longest take two cells side by side: the label is then
-- twice as wide. In painted art it is as big as the frame. `white`: on the silhouettes.
function Sprites.bodyCell(
	index: number,
	sheet: Sheet,
	look: number,
	high: number,
	white: boolean?
): (Vector2, Vector2, Vector2, UDim2, number)
	local cell = sheet.cell
	if sheet.rects then
		local page, x, y, w, h, feetX, feetY = table.unpack(sheet.rects[index + 1])
		local scale = high / cell
		if white then
			local across, down = (w + 1) // 2, (h + 1) // 2 -- half size, see drawHalf
			x //= 2
			w, h = across * 2, down * 2
			return Vector2.new(if look > 0 then x else x + across, y // 2),
				Vector2.new(across * look, down),
				Vector2.new((if look > 0 then feetX else w - feetX) / w, feetY / h),
				UDim2.fromOffset(w * scale, h * scale),
				page
		end
		return Vector2.new(if look > 0 then x else x + w, y),
			Vector2.new(w * look, h),
			Vector2.new((if look > 0 then feetX else w - feetX) / w, feetY / h),
			UDim2.fromOffset(w * scale, h * scale),
			page
	end
	local shift = sheet.anchors[index + 1]
	local double = if sheet.wide then sheet.wide[index + 1] else nil
	local cells = if double then 2 else 1
	local at = double or index
	local x, y = at % sheet.columns * cell, at // sheet.columns * cell
	return Vector2.new(if look > 0 then x else x + cell * cells, y),
		Vector2.new(cell * cells * look, cell),
		Vector2.new(
			0.5 + (if shift then shift[1] * look else 0) / (cell * cells),
			(sheet.feetY + (if shift then shift[2] else 0)) / cell
		),
		UDim2.fromOffset(high * cells, high),
		1
end

-- `white`: the label shows the silhouette. With painted art the label remembers how big a
-- whole cell was, and which page it shows (nil: the first).
function Sprites.showBody(label: ImageLabel, index: number, sheet: Sheet, look: number, white: boolean?)
	local high = label.Size.Y.Offset
	if sheet.rects then
		local whole = label:GetAttribute("Whole") :: number?
		if not whole then
			label:SetAttribute("Whole", high)
			resample(label, sheet.smooth)
		end
		high = whole or high
	end
	local offset, size, anchor, shape, page = Sprites.bodyCell(index, sheet, look, high, white)
	label.ImageRectOffset, label.ImageRectSize, label.AnchorPoint = offset, size, anchor
	if sheet.wide or sheet.rects then
		label.Size = shape
	end
	if sheet.rects and (label:GetAttribute("Page") or 1) ~= page then
		label:SetAttribute("Page", page)
		label.ImageContent = Sprites.page(sheet, page, white)
	end
end

-- Gives a label that `showBody` drew on another sheet of the same unit.
function Sprites.changeSheet(label: ImageLabel, sheet: Sheet)
	label.ImageContent = sheet.content
	label:SetAttribute("Page", nil)
end

-- FX are packed independently of body cells, with a square viewport per clip. The label must
-- hold them (`holdEffects`). If they aren't painted yet, they are now.
function Sprites.showEffect(label: ImageLabel, anim: EffectAnim, index: number, look: number, sheet: Sheet)
	local xy = anim.rects[index + 1]
	local page = xy[3] or 1
	if label:GetAttribute("FxPage") ~= page then
		label:SetAttribute("FxPage", page)
		local entry = effectPages[`{sheet.sheetId}/{page}`]
		if entry and not entry.content and not entry.failed then
			paintEffects(entry)
		end
		label.ImageContent = if entry and entry.content then entry.content else Content.none
		resample(label, anim.smooth)
	end
	label.ImageRectOffset = Vector2.new(if look > 0 then xy[1] else xy[1] + anim.pixels, xy[2])
	label.ImageRectSize = Vector2.new(anim.pixels * look, anim.pixels)
end

return Sprites
