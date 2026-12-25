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

local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Reveal = {}

export type Pull = {
	unitId: string,
	rarity: string,
	new: boolean,
	grade: number?, -- a duplicate raised the unit to this grade
	copy: string?, -- it became a spare copy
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

type Light = { step: (t: number) -> (), color: (tone: string) -> (), stop: () -> () }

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
		tone = if pull.new then "red" elseif pull.grade then "teal" elseif pull.copy then "gold" else "raised",
	})
	return spot, pill
end

-- The stats going up beside the unit, and its new gem dropping into place.
local function gradeUp(parent: Frame, grade: number): { Instance }
	local out: { Instance } = {}
	local more = Text.percent(Economy.GRADE_STATS)
	for i, stat in { "HP", "ATK", "DEF" } do
		local spot = Kit.group(parent, {
			Name = "Up_" .. stat,
			Position = UDim2.fromOffset(CENTER.X + 120 + i * 18, 178 + i * 40),
			Size = UDim2.fromOffset(130, 32),
			ZIndex = 9,
		})
		Kit.pill(spot, { text = `{stat} +{more}`, tone = "teal", icon = "ARROW_UP" })
		Kit.Motion.slide(spot, -20, 60 + i * 30, 0.2 + i * 0.1)
		table.insert(out, spot)
	end
	local panel = Kit.panel(parent, {
		Name = "Got",
		tone = "teal",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CENTER.X, 390),
		Size = UDim2.fromOffset(440, 72),
		ZIndex = 9,
	})
	Kit.heading(panel, "GRADE UP!", {
		Position = UDim2.fromOffset(18, 8),
		Size = UDim2.fromOffset(220, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.pips(panel, {
		grade = grade,
		fresh = true,
		size = 28,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 10),
	})
	Kit.body(panel, `Grade {grade}: +{Text.percent(Economy.GRADE_STATS * grade)} HP, ATK and DEF in all`, {
		Name = "Total",
		Position = UDim2.fromOffset(18, 42),
		Size = UDim2.new(1, -36, 0, 22),
		TextSize = Theme.NOTE,
		fit = true,
	})
	table.insert(out, panel)
	return out
end

-- The strip under the unit: new, a grade up, or what it became instead.
local function gotPanel(parent: Frame, pull: Pull): { Instance }
	if pull.grade then
		return gradeUp(parent, pull.grade)
	end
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
			then `Already at top grade, so you got {pull.gold} Gold`
			else "Already at top grade, so you keep a spare copy"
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
		outline = 4,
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
	local count = { new = 0, grades = 0 }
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
		count.grades += if pull.grade then 1 else 0
		if not Kit.Motion.reduced then
			Kit.Motion.pop(spot, if pull.new then 0.4 else 0.7, 0.16 + i * 0.02)
		end
	end
	local words = {}
	if count.new > 0 then
		table.insert(words, `{count.new} NEW`)
	end
	if count.grades > 0 then
		table.insert(words, `{count.grades} GRADE UP`)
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
	local dark = box(root, "Dark", Color3.fromRGB(16, 8, 34), 1)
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
			halftone = false,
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
		Kit.Sound.play(if RANK[pull.rarity] >= 3 then "crit" else "hit", 0.9 + index * 0.03)
	end

	-- Taps move `ahead` forward, and cutscenes hold it back.
	local now, ahead = 0, 0
	local function jump(to: number)
		ahead = to + 0.001 - now
	end
	Press.bind(hurry, {
		quiet = true,
		press = function()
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
		fx.step(at)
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
		elseif colorIn and (at - BURST) % CUT > CUT_COLOR then
			colorIn()
			colorIn = nil
		end
	end))
	return { close = window.close }
end

return Reveal
