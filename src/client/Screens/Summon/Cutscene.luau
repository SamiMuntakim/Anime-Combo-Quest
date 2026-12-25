--!strict
-- The moment a Mythic arrives, about five seconds: its face flies past, it
-- shows its own Ult, and its name lands. A tap moves on. With reduced motion it
-- is one still picture.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleSprites = require("../../Battle/Sprites")
local BattleTheme = require("../../Battle/Theme")
local Fx = require("../../Battle/Fx")
local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local MoveClip = require("../../Battle/MoveClip")
local MoveStaging = require("../../Battle/MoveStaging")
local Paint = require("../../UI/Paint")
local Press = require("../../UI/Press")
local UltSounds = require("../../Battle/UltSounds")

local Moves = require(ReplicatedStorage.Shared.Data.Moves)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Cutscene = {}

local CANVAS = Theme.CANVAS
local FACE = 1.2 -- seconds: the face flies past
local PULL_BACK = 0.35 -- from close up to the whole stage
local NAME = 1.6 -- how long the name stays
local STILL = 2.6 -- the reduced-motion picture
local TAP_AFTER = 0.4 -- so the tap that sped things up doesn't skip this too

-- The Ult is staged on the battle's own canvas, so its effects land where they
-- were drawn for.
local STAGE = BattleTheme.CANVAS
local WIDE = CANVAS.X / STAGE.X
local CLOSE = 2.2
local FEET, FAR = Vector2.new(270, 336), Vector2.new(700, 336)
-- The last picture: the unit in the middle, above its name.
local HERO, HERO_ZOOM = FEET - Vector2.new(0, 36), 1.8

-- Wider than the canvas, for wide phones.
local BACK = Vector2.new(620, 310) -- art pixels
local FLOOR = 216

local function backdrop(rarity: string): any
	local tone = Theme.tone(rarity)
	return Paint.picture("cutscene:" .. rarity, BACK.X, BACK.Y, function(canvas)
		local ink = Theme.INK
		local shades = {
			Paint.pack(ink:Lerp(tone.deep, 0.25)),
			Paint.pack(ink:Lerp(tone.deep, 0.75)),
			Paint.pack(tone.deep:Lerp(tone.base, 0.35)),
		}
		local lit = Paint.pack(tone.base)
		local cx, cy = 230, 140 -- behind the unit
		for y = 0, BACK.Y - 1 do
			for x = 0, BACK.X - 1 do
				local dx, dy = (x - cx) / 250, (y - cy) / 150
				local near = math.max(0, 1 - math.sqrt(dx * dx + dy * dy)) * 2
				if y >= FLOOR then
					near *= 0.7
				end
				local step = math.min(math.floor(near), 1)
				local color = shades[step + (if Paint.dither(x, y, near - step) then 2 else 1)]
				if y < FLOOR and Paint.halftone(x, y, (y / FLOOR - 0.55) * 0.8 * near, 8) then
					color = shades[3]
				elseif y == FLOOR or (y > FLOOR and (y - FLOOR) % 22 == 0) then
					color = if y == FLOOR then lit else shades[2]
				end
				Paint.set(canvas, x, y, color)
			end
		end
	end).content
end

local function cover(parent: Instance, name: string, color: Color3, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(3, 3)
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end

-- The close-up band: colour, streaks and the face.
local function faceBand(parent: Frame, unitId: string): (Frame, (number) -> ())
	local def = Units.byId[unitId]
	local tone, rarity = Theme.elementTone(def.element), Theme.tone(def.rarity)
	local root = Kit.group(parent, { Name = "Face", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	cover(root, "Night", Theme.INK, 1)
	local band = cover(root, "Band", rarity.base, 2)
	for _, side in { -1, 1 } do
		local edge = Instance.new("Frame")
		edge.AnchorPoint = Vector2.new(0, 0.5)
		edge.BackgroundColor3 = rarity.shine
		edge.BorderSizePixel = 0
		edge.Position = UDim2.fromScale(0, if side < 0 then 0 else 1)
		edge.Size = UDim2.new(1, 0, 0, 8)
		edge.Parent = band
	end
	local streaks = {}
	for i = 1, 18 do
		local streak = Instance.new("Frame")
		streak.BackgroundColor3 = if i % 3 == 0 then tone.shine else rarity.light
		streak.BackgroundTransparency = 0.35
		streak.BorderSizePixel = 0
		streak.Size = UDim2.fromOffset(160 + i % 5 * 60, 2 + i % 3 * 2)
		streak.ZIndex = 3
		streak.Parent = root
		streaks[i] = streak
	end
	local face = Kit.portrait(root, unitId, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(384, 384),
		ZIndex = 4,
	})
	local word = Kit.heading(root, def.rarity, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(440, 70),
		TextSize = Theme.HUGE,
		TextColor3 = rarity.shine,
		outline = 5,
		ZIndex = 5,
	})
	return root,
		function(t)
			local open = math.min(t / 0.12, 1)
			band.Size = UDim2.new(3, 0, 0, math.floor(140 * open) * 2)
			-- Fast in, almost still, fast out.
			local slow = 60 - t / FACE * 60
			local out = math.max(0, t - FACE + 0.1) / 0.1
			local arrive = (1 - math.min(t / 0.16, 1)) ^ 2
			face.Position = UDim2.fromOffset(650 + slow + arrive * 700 - out * 900, 262)
			word.Position = UDim2.fromOffset(280 - slow - arrive * 700 + out * 1100, 270)
			for i, streak in streaks do
				local x = 1300 - (t * (1500 + i % 4 * 500) + i * 211) % 1900
				streak.Position = UDim2.fromOffset(math.floor(x / 2) * 2, 140 + i * 37 % 260)
			end
		end
end

local function nameplate(parent: Frame, unitId: string): Frame
	local def = Units.byId[unitId]
	local spot = Kit.group(parent, {
		Name = "NameCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(480, 424),
		Size = UDim2.fromOffset(900, 130),
		ZIndex = 8,
	})
	Kit.heading(spot, string.upper(def.name), {
		Name = "UnitName",
		Size = UDim2.new(1, 0, 0, 76),
		TextSize = Theme.HUGE,
		TextColor3 = Theme.tone(def.rarity).shine,
		outline = 5,
		fit = true,
	})
	Kit.plate(spot, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 80),
		text = def.rarity,
		tone = def.rarity,
		width = 260,
		height = 42,
	})
	return spot
end

-- Plays it on top of everything in `parent`, then calls `done` once.
-- Goes straight to `done` when there is no image memory for the unit.
function Cutscene.play(parent: Frame, unitId: string, done: () -> ())
	if not BattleSprites.ready(unitId, true, parent) then
		task.defer(done)
		return
	end
	local def = Units.byId[unitId]
	local ult = Moves[def.kit.ULT]
	local root = Kit.group(parent, { Name = "Cutscene", Size = UDim2.fromScale(1, 1), ZIndex = 30 })
	cover(root, "Dark", Theme.INK, 1)
	local picture = Icons.image(root, {
		Name = "Backdrop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BACK.X * 2, BACK.Y * 2),
		ZIndex = 2,
	})
	picture.ImageContent = backdrop(def.rarity) or Content.none
	local stage = Kit.group(root, { Name = "Stage", Size = UDim2.fromOffset(STAGE.X, STAGE.Y), ZIndex = 3 })
	local zoom = Instance.new("UIScale")
	zoom.Parent = stage
	local figure = Kit.figure(stage, {
		unitId = unitId,
		whole = true,
		still = Kit.Motion.reduced,
		aura = Theme.tone(def.rarity).light,
		Position = UDim2.fromOffset(FEET.X, FEET.Y),
		ZIndex = 3,
	})
	local sheet = figure.sheet :: BattleSprites.Sheet
	local clip = sheet.moves.ULT
	local actor: any = { sprite = sheet, pos = FEET, look = 1, root = figure.root }

	local function aim(focus: Vector2, scale: number)
		zoom.Scale = scale
		stage.Position =
			UDim2.fromOffset(math.round(CANVAS.X / 2 - focus.X * scale), math.round(CANVAS.Y / 2 - focus.Y * scale))
	end

	local over = false
	local elapsed = 0
	root.Destroying:Once(Kit.Music.duck())
	local function finish()
		if not over then
			over = true
			actor.clip = nil
			root:Destroy()
			done()
		end
	end
	local tap = Press.button("CutsceneTap")
	tap.AnchorPoint = Vector2.new(0.5, 0.5)
	tap.Position = UDim2.fromScale(0.5, 0.5)
	tap.Size = UDim2.fromScale(3, 3)
	tap.ZIndex = 20
	tap.Parent = root
	Press.bind(tap, {
		quiet = true,
		press = function()
			if elapsed > TAP_AFTER then
				finish()
			end
		end,
	})
	Kit.focus(tap)
	Kit.body(root, "Tap to go on", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromOffset(940, 526),
		Size = UDim2.fromOffset(160, 22),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 9,
	})

	if Kit.Motion.reduced then
		aim(HERO, HERO_ZOOM)
		if clip and figure.image then
			local pose = 1
			for i, frame in clip.frames do
				pose = if frame.hit then i else pose
			end
			BattleSprites.showBody(figure.image, clip.start + pose - 1, sheet, 1)
		end
		nameplate(root, unitId)
		Kit.Sound.reveal(def.rarity)
		Kit.Motion.loop(root, function(t)
			elapsed = t
			if t >= STILL then
				finish()
			end
		end, true)
		return
	end

	if clip then
		-- Painted while the face flies past.
		local names = {}
		for i, event in clip.events do
			names[i] = event.effect
		end
		root.Destroying:Once(BattleSprites.holdEffects(sheet, names))
	end
	local face, moveFace = faceBand(root, unitId)
	Kit.Sound.play("ult", 1.2)
	local fx = Fx.new(Kit.Motion.clock, stage, stage, function()
		return STAGE.X
	end)
	-- Close up until the first effect that isn't in the unit's hands.
	local wide, long, hits = 0.6, 1, {} :: { number }
	if clip then
		long = MoveClip.duration(clip)
		hits = MoveClip.hitTimes(clip, math.max(1, ult.hits))
		for _, event in clip.events do
			if type(event.pin) ~= "string" then
				wide = math.clamp(MoveClip.frameStart(clip, event.first) - PULL_BACK, 0.2, wide)
				break
			end
		end
	end
	-- The Ult's own sound starts early enough to land with the last hit.
	local blow = if #hits > 0 then UltSounds.byMove[ult.id] else nil
	local blowAt = if blow then hits[#hits] - Kit.Sound.sfx():lead(blow) else 0
	local started, landed, named = false, 0, false
	local title: Frame? = nil

	Kit.Motion.loop(root, function(t)
		elapsed = t
		if t < FACE then
			moveFace(t)
			aim(FEET - Vector2.new(0, 60), CLOSE)
			return
		end
		local at = t - FACE
		if not started then
			started = true
			face:Destroy()
			Kit.Sound.play("heavy")
			if clip then
				figure:play("ULT")
				actor.clip = clip
				local target = { pos = FAR, home = FAR, root = figure.root, pose = "IDLE" }
				local staging: MoveStaging.Staging = MoveStaging[`{def.id}/{ult.id}`] or MoveStaging[ult.id] or {}
				fx:attach(actor, clip, { target }, staging.effects or {}, ult.name, {})
				fx:clones(actor, clip)
			end
			local card = Kit.group(root, {
				Name = "UltName",
				Position = UDim2.fromOffset(36, 456),
				Size = UDim2.fromOffset(500, 48),
				ZIndex = 7,
			})
			Kit.heading(card, string.upper(ult.name), {
				Size = UDim2.fromScale(1, 1),
				TextSize = Theme.HEADING,
				TextXAlignment = Enum.TextXAlignment.Left,
				outline = 4,
				fit = true,
			})
			Kit.Motion.slide(card, -200, 0, 0.2)
			title = card
		end
		if blow and at >= blowAt then
			Kit.Sound.play(blow, 1, at - blowAt)
			blow = nil
		end
		while hits[landed + 1] and at >= hits[landed + 1] do
			landed += 1
			Kit.Sound.play(if landed == #hits then "slam" else "blast")
			if landed == #hits then
				fx:screenFlash(Theme.tone(def.rarity).shine, 0.35, 0.3)
			end
		end
		local out = math.clamp((at - wide) / PULL_BACK, 0, 1)
		out = 1 - (1 - out) ^ 2
		local scale = (CLOSE + at * 0.25) * (1 - out) + WIDE * out
		local focus = (FEET - Vector2.new(0, 60)):Lerp(STAGE / 2, out)
		-- The stage jumps with the last hit.
		local last = hits[#hits]
		if last and at >= last and at < last + 0.3 then
			local shake = (1 - (at - last) / 0.3) * 8
			focus += Vector2.new(math.sin(at * 90) * shake, math.cos(at * 70) * shake)
		end
		local back = math.clamp((at - long) / PULL_BACK, 0, 1)
		back = 1 - (1 - back) ^ 2
		aim(focus:Lerp(HERO, back), scale + (HERO_ZOOM - scale) * back)
		if at >= long and not named then
			named = true
			if title then
				title:Destroy()
			end
			Kit.Motion.pop(nameplate(root, unitId), 2.4, 0.22)
			Kit.Sound.reveal(def.rarity)
		end
		if at >= long + NAME then
			finish()
		end
	end)
end

return Cutscene
