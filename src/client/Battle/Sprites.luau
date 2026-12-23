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

-- Bodies, "sheet" or "sheet#skin", and what only battles need: "sheet/white" and
-- "sheet/Effects". A big unit is 3.7 MB as a body and up to 7.4 MB of extras.
-- The heaviest story battle needs 26 MB of bodies and 40 MB of extras.
local bodies, extras = newShelf(32 * MB), newShelf(48 * MB)
local failedAt = -RECOVER
-- Sheets somebody still draws from, after they left the shelf.
local alive: { [string]: Sheet } = setmetatable({}, { __mode = "v" }) :: any
local uses = 0
-- Images that left a shelf, by their key there. A label may still show one, so they
-- are destroyed later, in `sweep`.
local dropped: { [any]: string } = {}

local function drop(shelf: Shelf, key: string)
	local entry = shelf.entries[key]
	shelf.bytes -= entry.bytes
	shelf.entries[key] = nil
	dropped[(if shelf == bodies then entry.value.content else entry.value).Object] = key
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

local function take(shelf: Shelf, key: string): any
	local entry = shelf.entries[key]
	if not entry then
		return nil
	end
	uses += 1
	entry.used = uses
	return entry.value
end

local function store(shelf: Shelf, key: string, value: any, bytes: number)
	uses += 1
	shelf.entries[key] = { value = value, bytes = bytes, used = uses }
	shelf.bytes += bytes
	trim(shelf)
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
local function decode(data: any, white: boolean?, rows: number): buffer
	local size = data.width * rows * 4
	local out = buffer.create(size)
	local packed = table.create(255, 0)
	for key, rgb in data.palette do
		packed[string.byte(key)] = if white then 0xFFFFFFFF else rgb[1] + rgb[2] * 0x100 + rgb[3] * 0x10000 + 0xFF000000
	end
	local text = buffer.fromstring(data.pixels)
	local at, i, last = 0, 0, buffer.len(text)
	while i < last and at < size do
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

local function bytesOf(data: any): number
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
	local content = draw(body)
	if not content then
		return nil, 0
	end
	local poses = {}
	for name, pose in data.poses do
		poses[name] = toClip(pose)
	end
	addPoses(poses, data.moves or {})

	return {
		sheetId = sheetId,
		content = content,
		cell = data.cell,
		columns = body.width // data.cell,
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
		revert = data.revert,
		skin = skin,
	},
		bytesOf(body)
end

-- What people on the plaza and most figures in menus do. A big unit is 3.7 MB with all
-- its poses and about 1 MB with these.
local SMALL_COLUMNS = 8

-- The same sheet with only a few clips in it, packed anew. A long pose keeps a place of
-- its own among the cells and has its two halves after them, as in the big sheet.
local function loadSmall(sheetId: string, module: Instance, skin: Skin?): (Sheet?, number)
	local data = (require :: any)(module)
	local body = bodyOf(sheetId, module, skin)
	local cell, columns = data.cell, body.width // data.cell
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

	local width, height = SMALL_COLUMNS * cell, math.ceil(#sources / SMALL_COLUMNS) * cell
	if width * height >= body.width * body.height then
		return nil, 0 -- nothing to gain
	end
	local content = toImage(width, height, function()
		local all, out = decode(body, false, body.height), buffer.create(width * height * 4)
		for i, from in sources do
			if from >= 0 then
				local x, y = (i - 1) % SMALL_COLUMNS * cell, (i - 1) // SMALL_COLUMNS * cell
				copy(all, body.width, from % columns * cell, from // columns * cell, out, width, x, y, cell, cell)
			end
		end
		return out
	end)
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
		skin = skin,
		small = true,
	},
		width * height * 4
end

local function getSheet(sheetId: string, skin: Skin?): Sheet?
	local key = if skin then `{sheetId}#{skin.key}` else sheetId
	local known: Sheet? = take(bodies, key)
	if known then
		return known
	end
	local module = moduleOf(sheetId)
	if not module then
		return nil
	end
	local sheet: Sheet? = alive[key]
	local bytes = 0
	if sheet then
		bytes = bytesOf(partOf(module, "Body") or (require :: any)(module))
	else
		local ok, result, size = pcall(load, sheetId, module, skin)
		if not ok then
			warn(`sprite sheet {sheetId} failed to load, using placeholder: {result}`)
			return nil
		end
		sheet, bytes = result, size
	end
	if sheet then
		alive[key] = sheet
		dropped[sheet.content.Object] = nil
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

local function extra(sheet: Sheet, name: string, white: boolean?, skin: Skin?): any
	local key = `{sheet.sheetId}/{name}` .. (if skin then `#{skin.key}` else "")
	local known = take(extras, key)
	if known then
		return known
	end
	local module = moduleOf(sheet.sheetId) :: Instance
	local data = if white then partOf(module, "Body") or (require :: any)(module) else partOf(module, name)
	if data and skin then
		data = table.clone(data)
		data.palette = shifted(data.palette, skin.recolor, sheet.sheetId)
	end
	if not data then
		return Content.none
	end
	local rows = data.height
	if name == "Effects" then
		-- Many of these sheets are half empty at the bottom.
		rows = 1
		for _, anim in sheet.effects do
			for _, rect in anim.rects do
				rows = math.max(rows, math.min(rect[2] + anim.pixels, data.height))
			end
		end
	end
	local content = draw(data, white, rows)
	if content then
		store(extras, key, content, data.width * rows * 4)
	end
	return content or Content.none
end

-- The same frames as a white silhouette, for hit flashes and outlines.
function Sprites.white(sheet: Sheet): any
	return extra(sheet, "white", true)
end

function Sprites.effects(sheet: Sheet): any
	return extra(sheet, "Effects")
end

-- The pictures of `sheet.revert`, in the colours of the skin: they show the body.
function Sprites.revert(sheet: Sheet): any
	return extra(sheet, "Revert", false, sheet.skin)
end

-- When a battle or the summon screen has closed, or before the next battle in a row:
-- nothing shows silhouettes or effects then. Destroying them frees their memory at once.
-- `keep` names the units whose extras are needed again right away.
function Sprites.releaseExtras(keep: { [string]: boolean }?)
	local sheets = {}
	for defId in keep or {} do
		sheets[Manifests.sheetOf(defId)] = true
	end
	for key, entry in table.clone(extras.entries) do
		if not sheets[string.match(key, "^[^/]+") :: string] then
			extras.bytes -= entry.bytes
			extras.entries[key] = nil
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
	for object, key in table.clone(dropped) do
		if not shown[object] then
			dropped[object] = nil
			local sheet = alive[key]
			if sheet and sheet.content.Object == object then
				alive[key] = nil
			end
			object:Destroy()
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

local heads: { [string]: any } = {}

-- A piece of a unit's sheet as a picture of its own, for portraits: a few kilobytes
-- instead of all its poses. These stay for good. Nil as in `get`.
function Sprites.head(defId: string, skin: Skin?, x: number, y: number, w: number, h: number): any
	local manifest = Manifests.borrowed(defId)
	local colors: Skin? = if manifest then { key = "as_" .. defId, recolor = manifest.recolor } else skin
	local sheetId = Manifests.sheetOf(defId)
	local key = `{sheetId}#{if colors then colors.key else ""}/{x},{y},{w},{h}`
	local module = if heads[key] then nil else moduleOf(sheetId)
	if module then
		local body = bodyOf(sheetId, module, colors)
		heads[key] = toImage(w, h, function()
			local out = buffer.create(w * h * 4)
			copy(decode(body, false, y + h), body.width, x, y, out, w, 0, 0, w, h)
			return out
		end)
	end
	return heads[key]
end

-- Shows one cell of a sheet. Art faces right; a negative width mirrors it.
function Sprites.show(label: ImageLabel, index: number, cell: number, columns: number, look: number)
	local x, y = index % columns * cell, index // columns * cell
	label.ImageRectOffset = Vector2.new(if look > 0 then x else x + cell, y)
	label.ImageRectSize = Vector2.new(cell * look, cell)
end

-- What a label `high` tall shows for one cell of a body: rect offset, rect size, anchor
-- point and size. A few extended poses need their origin moved to fit a 128px atlas
-- cell, and the longest take two cells side by side: the label is then twice as wide.
function Sprites.bodyCell(index: number, sheet: Sheet, look: number, high: number): (Vector2, Vector2, Vector2, UDim2)
	local shift = sheet.anchors[index + 1]
	local double = if sheet.wide then sheet.wide[index + 1] else nil
	local cell, cells = sheet.cell, if double then 2 else 1
	local at = double or index
	local x, y = at % sheet.columns * cell, at // sheet.columns * cell
	return Vector2.new(if look > 0 then x else x + cell * cells, y),
		Vector2.new(cell * cells * look, cell),
		Vector2.new(
			0.5 + (if shift then shift[1] * look else 0) / (cell * cells),
			(sheet.feetY + (if shift then shift[2] else 0)) / cell
		),
		UDim2.fromOffset(high * cells, high)
end

function Sprites.showBody(label: ImageLabel, index: number, sheet: Sheet, look: number)
	local offset, size, anchor, shape = Sprites.bodyCell(index, sheet, look, label.Size.Y.Offset)
	label.ImageRectOffset, label.ImageRectSize, label.AnchorPoint = offset, size, anchor
	if sheet.wide then
		label.Size = shape
	end
end

-- FX are packed independently of body cells, with a square viewport per clip.
function Sprites.showEffect(label: ImageLabel, anim: EffectAnim, index: number, look: number)
	local xy = anim.rects[index + 1]
	label.ImageRectOffset = Vector2.new(if look > 0 then xy[1] else xy[1] + anim.pixels, xy[2])
	label.ImageRectSize = Vector2.new(anim.pixels * look, anim.pixels)
end

return Sprites
