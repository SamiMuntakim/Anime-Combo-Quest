--!strict
-- The summon moment: light gathers, bursts, and each unit appears as a white
-- shape before its colours come in. By the time this plays the server has long
-- saved the result, so skipping or closing never loses anything.
--
-- The colour of the light is true: it is the best rarity in this summon. A tap
-- hurries things along; a Mythic always gets its cutscene.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticFx = require("../../UI/CosmeticFx")
local Cutscene = require("./Cutscene")
local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local Paint = require("../../UI/Paint")
local Press = require("../../UI/Press")
local Sprites = require("../../Battle/Sprites")
local Text = require("../../App/Text")

local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Reveal = {}

export type Pull = {
	unitId: string,
	rarity: string,
	new: boolean,
	copy: string?, -- an extra copy, now in the bag
	gold: number?, -- it became Gold
}
export type Options = {
	skip: boolean?, -- straight to the result
	again: string?, -- words on the second-summon button; nil leaves it out
	againNote: string?,
	againIcon: string?, -- what it costs
	canSee: ((unitId: string) -> boolean)?,
	onSee: ((unitId: string) -> ())?,
	onAgain: ((button: Kit.Button) -> ())?, -- the reveal stays until `close`
	onClose: (() -> ())?,
}
export type Handle = { close: () -> () }

local CENTER = Vector2.new(480, 262)
local BURST = 0.8 -- seconds: when the light breaks
local ONE_COLOR, ONE_DONE = 1.3, 2 -- one unit: colours in, all words up
local CUT = 0.36 -- ten units: seconds each
local CUT_COLOR = 0.12 -- of which it is a white shape
local HOLD, HOLD_COLOR = 0.9, 0.35 -- a Legendary among ten stays this much longer; when its light breaks
local LAND = 0.22 -- one unit: from above to the ground
local TEN_DONE = BURST + CUT * 10 + 0.25

local RANK: { [string]: number } = { RARE = 1, EPIC = 2, LEGENDARY = 3, MYTHIC = 4 }

local function bestOf(pulls: { Pull }): string
	local best = pulls[1].rarity
	for _, pull in pulls do
		if RANK[pull.rarity] > RANK[best] then
			best = pull.rarity
		end
	end
	return best
end

local function box(parent: Instance, name: string, color: Color3, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end

local function ringPicture(): any
	return Paint.picture("reveal-ring", 64, 64, function(canvas)
		for y = 0, 63 do
			for x = 0, 63 do
				local d = math.sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2)
				local edge = d < 32 and d > 27
				if edge or (d <= 27 and Paint.halftone(x, y, (d - 14) / 13 * 0.8, 6)) then
					Paint.set(canvas, x, y, 0xFFFFFFFF)
				end
			end
		end
	end).content
end

type Light = {
	step: (t: number) -> (),
	color: (tone: string) -> (),
	burst: (tone: string) -> (), -- the colour of the next burst
	stop: () -> (),
}

-- Speed lines, gathering squares, the core and the burst ring.
local function light(parent: Frame, rarity: string): Light
	local tone = Theme.tone(rarity)
	local lines, dots = {}, {}
	for i = 1, 26 do
		local line = box(parent, "Line", tone.base, 2)
		line.Rotation = i / 26 * 360
		lines[i] = line
	end
	for i = 1, 26 do
		dots[i] = box(parent, "Dot", if i % 3 == 0 then tone.shine else tone.light, 4)
	end
	local core = {}
	for i, color in { tone.base, tone.light, Color3.new(1, 1, 1) } do
		core[i] = box(parent, "Core", color, 4 + i)
		core[i].Rotation = 45
	end
	local ring = Icons.image(parent, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5 })
	ring.Position = UDim2.fromOffset(CENTER.X, CENTER.Y)
	ring.ImageContent = ringPicture() or Content.none
	ring.ImageColor3 = tone.shine
	local flash = box(parent, "Flash", tone.shine, 12)
	flash.Position = UDim2.fromScale(0.5, 0.5)
	flash.Size = UDim2.fromScale(3, 3)

	return {
		step = function(t)
			local gather = math.clamp(t / BURST, 0, 1)
			local after = math.max(0, t - BURST)
			for i, line in lines do
				-- Long thin wedges around the middle, jumping like drawn frames.
				local jump = math.floor(t * 14 + i * 3) % 5
				local angle = math.rad(line.Rotation)
				local near = (if t < BURST then 330 - gather * 130 else 190) + jump * 14
				local long = 420
				line.Position = UDim2.fromOffset(
					CENTER.X + math.cos(angle) * (near + long / 2),
					CENTER.Y + math.sin(angle) * (near + long / 2)
				)
				line.Size = UDim2.fromOffset(long, (i % 3 + 1) * 4 + jump)
				line.BackgroundTransparency = if t < BURST then 1 - gather * 0.6 else math.min(0.72, 0.4 + after * 0.3)
			end
			for i, dot in dots do
				-- In from all sides, then out again with the burst.
				local angle = i * 2.4 + t * 1.5
				local far = if t < BURST
					then ((1 - (t * 2.4 + i * 0.37) % 1) ^ 1.5) * 380
					else 40 + (1 - (1 - math.min(after / 0.7, 1)) ^ 3) * (240 + i % 5 * 60)
				local size = if i % 3 == 0 then 12 else 8
				dot.Size = UDim2.fromOffset(size, size)
				dot.Position = UDim2.fromOffset(
					math.floor((CENTER.X + math.cos(angle) * far) / 2) * 2,
					math.floor((CENTER.Y + math.sin(angle) * far) / 2) * 2
				)
				dot.BackgroundTransparency = if t < BURST then 1 - gather else math.min(1, after / 0.7)
			end
			for i, part in core do
				local size = (100 - i * 26) * gather * (1 + math.sin(t * 40 + i) * 0.1)
				part.Visible = t < BURST
				part.Position = UDim2.fromOffset(CENTER.X, CENTER.Y)
				part.Size = UDim2.fromOffset(size, size)
			end
			local open = math.clamp(after / 0.45, 0, 1)
			ring.Visible = after > 0 and open < 1
			ring.Size = UDim2.fromOffset(60 + 900 * open, 60 + 900 * open)
			ring.ImageTransparency = open
			flash.Visible = after > 0 and after < 0.22
			flash.BackgroundTransparency = 0.15 + after / 0.22 * 0.85
		end,
		color = function(name)
			local new = Theme.tone(name)
			for _, line in lines do
				line.BackgroundColor3 = new.base
			end
		end,
		burst = function(name)
			local new = Theme.tone(name)
			ring.ImageColor3, flash.BackgroundColor3 = new.shine, new.shine
			for i, dot in dots do
				dot.BackgroundColor3 = if i % 3 == 0 then new.shine else new.light
			end
		end,
		stop = function()
			flash.Visible, ring.Visible = false, false
			for _, part in core do
				part.Visible = false
			end
			for _, dot in dots do
				dot.Visible = false
			end
		end,
	}
end

-- A unit in the middle that starts as a white shape.
local function actor(parent: Frame, unitId: string, rarity: string, scale: number): (Kit.Figure, () -> ())
	Sprites.ready(unitId, true, parent)
	local figure = Kit.figure(parent, {
		unitId = unitId,
		scale = scale,
		whole = true,
		shadow = false,
		Position = UDim2.fromOffset(CENTER.X, CENTER.Y + 62 * scale),
		ZIndex = 7,
	})
	local image, sheet = figure.image, figure.sheet
	if not image or not sheet then
		return figure, function() end
	end
	local content, color = image.ImageContent, image.ImageColor3
	image.ImageContent = Sprites.white(sheet)
	image.ImageColor3 = Theme.tone(rarity).shine
	local mark = figure.root:FindFirstChild("Icon") :: GuiObject? -- units without art
	if mark then
		mark.Visible = false
	end
	return figure,
		function()
			image.ImageContent = content
			image.ImageColor3 = color
			if mark then
				mark.Visible = true
			end
			local tone = Theme.tone(rarity)
			CosmeticFx.glow(figure.root, 260 * scale, tone.light, tone.base)
		end
end

local function badge(parent: Instance, pull: Pull, props: { [string]: any })
	local spot = Kit.group(parent, props)
	local pill = Kit.pill(spot, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		text = Text.duplicate(pull) or "NEW!",
		tone = if pull.new then "red" elseif pull.copy then "teal" else "raised",
	})
	return spot, pill
end

-- The strip under the unit: new, or what the extra one became.
local function gotPanel(parent: Frame, pull: Pull): { Instance }
	local got = Kit.panel(parent, {
		Name = "Got",
		tone = if pull.new then "red" else "raised",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CENTER.X, 398),
		Size = UDim2.fromOffset(if pull.new then 220 else 430, 40),
		ZIndex = 9,
	})
	if pull.new then
		Kit.heading(got, "NEW UNIT!", { Size = UDim2.fromScale(1, 1) })
	else
		local text = if pull.gold
			then `You have enough copies, so you got {pull.gold} Gold`
			else "Extra copy! It's in your bag"
		Kit.body(got, text, {
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -20, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	Kit.Motion.pop(got, 0.3, 0.3)
	return { got }
end

local function oneResult(parent: Frame, pull: Pull): { Instance }
	local unit = Units.byId[pull.unitId]
	local name = Kit.heading(parent, string.upper(unit.name), {
		Name = "UnitName",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CENTER.X, 30),
		Size = UDim2.fromOffset(700, 52),
		TextSize = Theme.TITLE,
		TextColor3 = Theme.tone(pull.rarity).shine,
		outline = 2,
		ZIndex = 9,
		fit = true,
	})
	local plate = Kit.plate(parent, {
		Name = "RarityPlate",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CENTER.X, 88),
		text = pull.rarity,
		tone = pull.rarity,
		width = 250,
		height = 42,
		ZIndex = 9,
	})
	Kit.Motion.slide(name, -120, 0, 0.18)
	Kit.Motion.slide(plate, 120, 0, 0.18)
	local out: { Instance } = { name, plate }
	for _, thing in gotPanel(parent, pull) do
		table.insert(out, thing)
	end
	return out
end

local GAP, ROW = 14, 184

local function grid(parent: Frame, pulls: { Pull }, options: Options)
	local count = { new = 0, extra = 0 }
	for i, pull in pulls do
		local column, row = (i - 1) % 5, (i - 1) // 5
		local width = Kit.UNIT_SIZE.X
		local spot = Kit.group(parent, {
			Name = "Pull" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(480 + (column - 2) * (width + GAP), 150 + row * ROW),
			Size = UDim2.fromOffset(width, Kit.UNIT_SIZE.Y),
			ZIndex = 9,
		})
		local see = options.canSee and options.canSee(pull.unitId)
		Kit.unitTile(spot, {
			unitId = pull.unitId,
			onPress = if see
				then function()
					(options.onSee :: any)(pull.unitId)
				end
				else nil,
		})
		badge(spot, pull, {
			Name = "Badge",
			Position = UDim2.new(0, 0, 1, -14),
			Size = UDim2.new(1, 0, 0, 28),
			ZIndex = 6,
		})
		count.new += if pull.new then 1 else 0
		count.extra += if pull.new then 0 else 1
		if not Kit.Motion.reduced then
			Kit.Motion.pop(spot, if pull.new then 0.4 else 0.7, 0.16 + i * 0.02)
		end
	end
	local words = {}
	if count.new > 0 then
		table.insert(words, `{count.new} NEW`)
	end
	if count.extra > 0 then
		table.insert(words, `{count.extra} EXTRA`)
	end
	Kit.plate(parent, {
		Name = "Summary",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(480, 8),
		text = if #words > 0 then table.concat(words, "   ") else "SUMMONED!",
		tone = "gold",
		width = 400,
		height = 44,
		textSize = Theme.LABEL,
		ZIndex = 9,
	})
end

-- Shows what `pulls` gave. Doesn't yield.
function Reveal.play(pulls: { Pull }, options: Options): Handle
	local window = Kit.window({
		size = Vector2.new(100, 100),
		sticky = true, -- closed by its own buttons
		onClose = options.onClose,
	});
	(window.body.Parent :: Frame).Visible = false
	local root = window.root
	local dark = box(root, "Dark", Color3.fromRGB(8, 16, 34), 1)
	dark.Position = UDim2.fromScale(0.5, 0.5)
	dark.Size = UDim2.fromScale(3, 3)
	dark.Active = true
	local hurry = Press.button("Hurry")
	hurry.AnchorPoint = Vector2.new(0.5, 0.5)
	hurry.Position = dark.Position
	hurry.Selectable = false
	hurry.Size = dark.Size
	hurry.Parent = root
	local stage = Kit.group(root, { Name = "Reveal", Size = UDim2.fromScale(1, 1), ZIndex = 2 })

	local best, single = bestOf(pulls), #pulls == 1
	local fx = light(stage, best)
	local finished, scene = false, false
	local seen: { [string]: boolean } = {} -- Mythics that had their cutscene
	local skip: Kit.Button? = nil
	local shown: { Instance } = {}
	local current = 0
	local colorIn: (() -> ())? = nil
	local figure: Kit.Figure? = nil

	local function buttons()
		local pull = pulls[1]
		local row = Kit.stack(stage, {
			Name = "Buttons",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(480, 530),
			Size = UDim2.fromOffset(900, 60),
			across = true,
			alignX = "Center",
			gap = 14,
			ZIndex = 10,
		})
		if single and options.canSee and options.canSee(pull.unitId) then
			Kit.button(row, {
				Name = "SeeUnit",
				text = "SEE UNIT",
				Size = UDim2.fromOffset(200, 56),
				LayoutOrder = 1,
				onPress = function()
					(options.onSee :: any)(pull.unitId)
				end,
			})
		end
		local done = Kit.button(row, {
			Name = "Done",
			text = "DONE",
			kind = if options.again then "quiet" else "primary",
			Size = UDim2.fromOffset(180, 56),
			LayoutOrder = 2,
			onPress = window.close,
		})
		local focus = done
		if options.again then
			focus = Kit.button(row, {
				Name = "Again",
				text = options.again,
				note = options.againNote,
				icon = options.againIcon,
				kind = "primary",
				Size = UDim2.fromOffset(300, 56),
				LayoutOrder = 3,
				onPress = options.onAgain,
			})
		end
		Kit.focus(focus.root)
	end

	-- The last picture, however we got here.
	local function finish(quick: boolean)
		if finished then
			return
		end
		finished = true
		window.sticky = false -- back closes the result, as it does every other window
		if skip then
			skip.root:Destroy()
		end
		hurry:Destroy()
		fx.step(10)
		fx.stop()
		fx.color(best)
		if single then
			if not figure then
				figure, colorIn = actor(stage, pulls[1].unitId, best, 2)
			end
			if colorIn then
				colorIn()
				colorIn = nil
			end
			(figure :: Kit.Figure).root.Position = UDim2.fromOffset(CENTER.X, CENTER.Y + 124)
			if #shown == 0 then
				oneResult(stage, pulls[1])
			end
		else
			for _, thing in shown do
				thing:Destroy()
			end
			grid(stage, pulls, options)
		end
		if quick then
			Kit.Sound.reveal(best)
		end
		buttons()
	end

	-- A Mythic among the first `count` pulls that hasn't had its cutscene.
	local function waiting(count: number): string?
		for i = 1, count do
			local pull = pulls[i]
			if pull.rarity == "MYTHIC" and not seen[pull.unitId] then
				return pull.unitId
			end
		end
		return nil
	end
	local function cutscenes(count: number, done: () -> ())
		local unitId = waiting(count)
		scene = unitId ~= nil
		if unitId then
			seen[unitId] = true
			Cutscene.play(stage, unitId, function()
				cutscenes(count, done)
			end)
		else
			done()
		end
	end
	local function toResult()
		cutscenes(#pulls, function()
			finish(true)
		end)
	end

	if options.skip or Kit.Motion.reduced then
		toResult()
		return { close = window.close }
	end

	skip = Kit.button(stage, {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(948, 12),
		Size = UDim2.fromOffset(120, 48),
		text = "SKIP",
		kind = "quiet",
		ZIndex = 20,
		onPress = toResult,
	})
	Kit.focus((skip :: Kit.Button).root)
	Kit.Sound.play("charge")

	-- One quick cut of a ten-summon: shape, colours, name, next.
	local function cut(index: number)
		for _, thing in shown do
			thing:Destroy()
		end
		table.clear(shown)
		-- Ten whole units are more than the image memory holds.
		local gui = root:FindFirstAncestorWhichIsA("ScreenGui")
		if gui then
			Sprites.releaseExtras()
			Sprites.sweep(gui)
		end
		local pull = pulls[index]
		fx.color(pull.rarity)
		local made, paint = actor(stage, pull.unitId, pull.rarity, 2)
		colorIn = paint
		local name = Kit.plate(stage, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(CENTER.X, 418),
			text = string.upper(Units.byId[pull.unitId].name),
			tone = pull.rarity,
			width = 380,
			height = 48,
			ZIndex = 9,
		})
		shown = { made.root, name }
		if pull.new then
			local spot = badge(stage, pull, {
				Position = UDim2.fromOffset(CENTER.X + 90, 150),
				Size = UDim2.fromOffset(100, 28),
				ZIndex = 9,
			})
			table.insert(shown, spot)
		end
		if pull.rarity ~= "LEGENDARY" then
			Kit.Sound.play(if RANK[pull.rarity] >= 3 then "crit" else "hit", 0.9 + index * 0.03)
		end
	end

	-- A Legendary among ten: the shape waits, then the light breaks once more in its colour.
	-- `at` stands still meanwhile, so the rest of the summon only starts later.
	local held: { from: number, at: number, plates: { GuiObject } }? = nil
	local calm = false -- its burst was the last one: only the lines still move
	local function legendary(from: number, at: number)
		Kit.Sound.play("slam")
		fx.burst("LEGENDARY")
		local rank = Kit.plate(stage, {
			Name = "RarityPlate",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(CENTER.X, 40),
			text = "LEGENDARY",
			tone = "LEGENDARY",
			width = 280,
			height = 48,
			ZIndex = 9,
		})
		table.insert(shown, rank)
		local plates: { GuiObject } = {}
		for i, thing in shown do
			if i > 1 then -- the first is the unit itself
				(thing :: GuiObject).Visible = false
				table.insert(plates, thing :: GuiObject)
			end
		end
		held = { from = from, at = at, plates = plates }
		calm = true
	end
	-- Draws it `t` seconds into the reveal; false when it has had its moment.
	local function holding(t: number): boolean
		local moment = held
		if not moment then
			return false
		end
		local since = t - moment.from
		if since >= HOLD then
			held = nil
			return false
		end
		if since >= HOLD_COLOR then
			if colorIn then
				colorIn()
				colorIn = nil
				for _, plate in moment.plates do
					plate.Visible = true
					Kit.Motion.pop(plate, 1.7, 0.3)
				end
				Kit.Sound.reveal("EPIC") -- a short one: its own plays with the result
			end
			fx.step(BURST + since - HOLD_COLOR)
		else
			fx.step(BURST + HOLD + t)
		end
		return true
	end

	-- Taps move `ahead` forward, and cutscenes hold it back.
	local now, ahead = 0, 0
	local function jump(to: number)
		ahead = to + 0.001 - now
	end
	Press.bind(hurry, {
		quiet = true,
		press = function()
			held = nil
			local at = now + ahead
			if at < BURST then
				jump(BURST)
			elseif single then
				jump(ONE_DONE)
			else
				jump(BURST + CUT * ((at - BURST) // CUT + 1))
			end
		end,
	})

	window.scope:add(Kit.Motion.loop(stage, function(t)
		now = t
		local at = t + ahead
		if scene then
			return
		elseif finished then
			fx.step(t + 10)
			return
		end
		if held and holding(t) then
			ahead = held.at - t
			return
		end
		fx.step(if calm then BURST + HOLD + t else at)
		if single then
			if at >= BURST and waiting(1) then
				cutscenes(1, function()
					jump(ONE_COLOR)
				end)
				return
			elseif at >= BURST and not figure then
				figure, colorIn = actor(stage, pulls[1].unitId, best, 2)
				Kit.Sound.play("slam")
			end
			local made = figure
			if made and at < ONE_COLOR then
				-- Lands from above, too big at first.
				local land = math.clamp((at - BURST) / LAND, 0, 1)
				made.root.Position = UDim2.fromOffset(CENTER.X, CENTER.Y + 124 - math.floor((1 - land) ^ 2 * 45) * 2)
			end
			if at >= ONE_COLOR and #shown == 0 then
				if colorIn then
					colorIn()
					colorIn = nil
				end
				shown = oneResult(stage, pulls[1])
				Kit.Sound.reveal(best)
			end
			if at >= ONE_DONE then
				finish(false)
			end
			return
		end
		local index = if at < BURST then 0 else math.min(#pulls, (at - BURST) // CUT + 1)
		if waiting(index) then
			cutscenes(index, function()
				jump(BURST + (index - 1) * CUT)
			end)
		elseif at >= TEN_DONE then
			finish(false)
			Kit.Sound.reveal(best)
		elseif index ~= current then
			current = index
			cut(index)
			if pulls[index].rarity == "LEGENDARY" then
				legendary(t, at)
			end
		elseif colorIn and (at - BURST) % CUT > CUT_COLOR then
			colorIn()
			colorIn = nil
		end
	end))
	return { close = window.close }
end

return Reveal
