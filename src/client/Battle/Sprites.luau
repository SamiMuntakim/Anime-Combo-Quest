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
type Shelf = { entries: { [string]: Entry }, bytes: number, room: number }

local MB = 1e6
local FULL, LEAST = 48 * MB, 16 * MB
local RECOVER = 60 -- seconds without trouble until a shelf may be full again

local function newShelf(room: number): Shelf
	return { entries = {}, bytes = 0, room = room }
end

-- Bodies, "sheet" or "sheet#skin", and what only battles need: "sheet/white" and
-- "sheet/Effects". A big unit is 3.7 MB as a body and up to 7.4 MB of extras.
local bodies, extras = newShelf(FULL), newShelf(FULL)
local failedAt = -RECOVER
-- Sheets somebody still draws from, after they left the shelf.
local alive: { [string]: Sheet } = setmetatable({}, { __mode = "v" }) :: any
local uses = 0

local function drop(shelf: Shelf, key: string)
	shelf.bytes -= shelf.entries[key].bytes
	shelf.entries[key] = nil
end

-- Images are never destroyed here: a label may still show one, and Roblox frees
-- it with its last label.
local function trim(shelf: Shelf)
	if os.clock() - failedAt > RECOVER then
		shelf.room = FULL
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

-- Peach to brown, plus the rosy shade some units have on the dark side of a face
-- or arm. Hair and clothes in these hues are more saturated.
local function isSkinTone(hue: number, saturation: number, value: number): boolean
	return (hue <= 40 or hue >= 340) and saturation >= 0.25 and saturation <= 0.76 and value >= 0.45
end

-- The same palette with its hue, saturation and brightness shifted.
local function shifted(palette: { [string]: { number } }, recolor: any): { [string]: { number } }
	local out = {}
	for key, rgb in palette do
		local h, s, v = Color3.fromRGB(rgb[1], rgb[2], rgb[3]):ToHSV()
		if recolor.keepSkin and isSkinTone(h * 360, s, v) then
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

-- Pixels are run-length encoded as "<count><palette letter>" pairs.
-- Letters missing from the palette (Z) are transparent.
local function decode(data: any, white: boolean?): buffer
	local out = buffer.create(data.width * data.height * 4)
	local packed = {}
	for key, rgb in data.palette do
		packed[key] = if white then 0xFFFFFFFF else rgb[1] + rgb[2] * 0x100 + rgb[3] * 0x10000 + 0xFF000000
	end
	local at = 0
	for run, key in string.gmatch(data.pixels, "(%d+)(%a)") do
		local count = tonumber(run) :: number
		local value = packed[key]
		if value then
			for i = at, at + (count - 1) * 4, 4 do
				buffer.writeu32(out, i, value)
			end
		end
		at += count * 4
	end
	return out
end

-- Nil once the device's image memory is used up: Roblox gives nothing then, or
-- an error. That costs little, so asking again later is fine.
local function draw(data: any, white: boolean?): any
	local size = Vector2.new(data.width, data.height)
	local ok, image = pcall(function()
		return AssetService:CreateEditableImage({ Size = size })
	end)
	if not ok or not image then
		shrink()
		return nil
	end
	image:WritePixelsBuffer(Vector2.zero, size, decode(data, white))
	return Content.fromObject(image)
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

local function load(sheetId: string, module: Instance, skin: Skin?): (Sheet?, number)
	local data = (require :: any)(module)
	local body = partOf(module, "Body") or data
	if skin then
		body = table.clone(body)
		body.palette = shifted(body.palette, skin.recolor)
	end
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
		store(bodies, key, sheet, bytes)
	end
	return sheet
end

-- A borrowed sheet: the mob's art in other colours. Mobs know one or two moves,
-- so their attack stands in for the rest.
local function getBorrowed(defId: string, manifest: Manifests.Manifest): Sheet?
	local sheet = getSheet(manifest.sheet, { key = "as_" .. defId, recolor = manifest.recolor })
	if sheet then
		local moves: { [string]: any } = sheet.moves
		for _, slot in { "SKILL", "ULT", "CHASE" } do
			moves[slot] = moves[slot] or moves.ATTACK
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
		data.palette = shifted(data.palette, skin.recolor)
	end
	local content = if data then draw(data, white) else nil
	if content then
		store(extras, key, content, bytesOf(data))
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

-- When a battle or the summon screen has closed: nothing else shows silhouettes
-- or effects. Destroying them frees their memory at once.
function Sprites.releaseExtras()
	for _, entry in extras.entries do
		entry.value.Object:Destroy()
	end
	extras.entries, extras.bytes = {}, 0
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

-- Shows one cell of a sheet. Art faces right; a negative width mirrors it.
function Sprites.show(label: ImageLabel, index: number, cell: number, columns: number, look: number)
	local x, y = index % columns * cell, index // columns * cell
	label.ImageRectOffset = Vector2.new(if look > 0 then x else x + cell, y)
	label.ImageRectSize = Vector2.new(cell * look, cell)
end

-- A few extended poses need their origin moved to fit a 128px atlas cell, and
-- the longest take two cells side by side: the label is then twice as wide.
function Sprites.showBody(label: ImageLabel, index: number, sheet: Sheet, look: number)
	local shift = sheet.anchors[index + 1]
	local x = if shift then shift[1] * look else 0
	local y = if shift then shift[2] else 0
	local cell = sheet.cell
	local wide = sheet.wide
	if not wide then
		label.AnchorPoint = Vector2.new(0.5 + x / cell, (sheet.feetY + y) / cell)
		Sprites.show(label, index, cell, sheet.columns, look)
		return
	end
	local double = wide[index + 1]
	local cells = if double then 2 else 1
	local high = label.Size.Y.Offset
	label.Size = UDim2.fromOffset(high * cells, high)
	label.AnchorPoint = Vector2.new(0.5 + x / (cell * cells), (sheet.feetY + y) / cell)
	Sprites.show(label, double or index, cell, sheet.columns, look)
	if double then
		label.ImageRectOffset += Vector2.new(if look > 0 then 0 else cell, 0)
		label.ImageRectSize = Vector2.new(2 * cell * look, cell)
	end
end

-- FX are packed independently of body cells, with a square viewport per clip.
function Sprites.showEffect(label: ImageLabel, anim: EffectAnim, index: number, look: number)
	local xy = anim.rects[index + 1]
	label.ImageRectOffset = Vector2.new(if look > 0 then xy[1] else xy[1] + anim.pixels, xy[2])
	label.ImageRectSize = Vector2.new(anim.pixels * look, anim.pixels)
end

return Sprites
