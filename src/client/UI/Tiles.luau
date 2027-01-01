--!strict
-- Cards and tiles for things a player owns or can get: units, gear, resources,
-- rewards and cosmetics.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local BattleSprites = require("../Battle/Sprites")
local Button = require("./Button")
local CosmeticArt = require("./CosmeticArt")
local Icon = require("./Icon")
local Label = require("./Label")
local Motion = require("./Motion")
local MoveText = require("../Battle/MoveText")
local Overlay = require("./Overlay")
local PetFigure = require("./PetFigure")
local Press = require("./Press")
local Props = require("./Props")
local Shapes = require("./Shapes")
local Text = require("../App/Text")
local Theme = require("./Theme")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local Moves = require(ReplicatedStorage.Shared.Data.Moves)
local Pets = require(ReplicatedStorage.Shared.Data.Pets)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Tiles = {}

local STATS = { { "hp", "HP" }, { "atk", "ATK" }, { "def", "DEF" }, { "crit", "CRIT" }, { "spd", "SPD" } }

-- Cosmetic id -> the palette shift Sprites wants, or nil.
function Tiles.skin(cosmeticId: string?): BattleSprites.Skin?
	local def = if cosmeticId then Cosmetics.byId[cosmeticId] else nil
	if def and def.recolor then
		return { key = def.id, recolor = def.recolor }
	end
	return nil
end

export type Tile = {
	root: GuiObject, -- a button when onPress was given
	setSelected: (boolean) -> (),
	setReady: (boolean) -> (),
}

-- The root of a tile: a button if it can be tapped, a frame if not.
local function makeRoot(name: string, props: Props.Props, size: Vector2, options: { string }): GuiObject
	local root: GuiObject
	if props.onPress then
		root = Press.button(name)
	else
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BackgroundTransparency = 1
		root = frame
	end
	root.Size = UDim2.fromOffset(size.X, size.Y)
	Props.apply(root, props, options)
	return root
end

local function finish(root: GuiObject, props: Props.Props, parent: Instance, light: (boolean) -> ()): Tile
	local dot: Frame? = nil
	local selected = false
	local tile: Tile = {
		root = root,
		setSelected = function(on)
			selected = on
			light(on)
		end,
		setReady = function(on)
			if on and not dot then
				dot = Button.dot(root, { Position = UDim2.new(1, -8, 0, 14) })
			elseif dot then
				dot.Visible = on
			end
		end,
	}
	if props.onPress then
		Press.bind(root :: GuiButton, {
			hover = function(on)
				light(on or selected)
			end,
			press = function()
				Props.call(props.onPress, tile)
			end,
		})
	end
	if props.selected then
		tile.setSelected(true)
	end
	if props.ready then
		tile.setReady(true)
	end
	root.Parent = parent
	return tile
end

-- One grade badge, D to S. Each has its own shape.
function Tiles.grade(parent: Instance, grade: string, props: Props.Props): ImageLabel
	return Icon.new(parent, "GRADE_" .. grade, props)
end

-- All grades of a unit in a row: HP A, ATK B, DEF A, CRIT D, SPD S.
-- Options: size (badge size, default 32), labels (default true).
function Tiles.grades(parent: Instance, unitId: string, props: Props.Props): Frame
	local size, labels = props.size or 32, props.labels ~= false
	local pitch = size + (if labels then 52 else 6)
	local root = Instance.new("Frame")
	root.Name = "Grades"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(pitch * #STATS, size)
	Props.apply(root, props, { "size", "labels" })
	local grades = Units.byId[unitId].grades :: any
	for i, stat in STATS do
		local x = (i - 1) * pitch
		if labels then
			Label.heading(root, stat[2], {
				Name = stat[2],
				Position = UDim2.fromOffset(x, 0),
				Size = UDim2.new(0, 46, 1, 0),
				TextSize = Theme.SMALL,
				TextColor3 = Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			x += 50
		end
		Tiles.grade(root, grades[stat[1]], { Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(size, size) })
	end
	root.Parent = parent
	return root
end

-- The arrows of `Tiles.chase` in words.
function Tiles.chaseText(unitId: string): string
	local move = Moves[Units.byId[unitId].kit.CHASE]
	local text = if MoveText.followsAll(move)
		then "Jumps in by itself after any launch."
		else `Jumps in by itself when a teammate's hit leaves the enemy in {MoveText.waitsFor(move)}.`
	local result = MoveText.applies(move)
	return if result
		then `{text} Its own hit ends in {Theme.STATE_LABEL[result]}, for the next one to follow.`
		else text
end

-- What sets a unit's chase off, and what the chase leaves behind: [KD] > [KB]. The mouse
-- over it explains it. Options: size (icon size, default 24), explain (a tap does too).
function Tiles.chase(parent: Instance, unitId: string, props: Props.Props): Frame
	local size = props.size or 24
	local root = Instance.new("Frame")
	root.Name = "Chase"
	root.BackgroundTransparency = 1
	local names: { string } = {}
	local move = Moves[Units.byId[unitId].kit.CHASE]
	-- A link of a chain stands for "any launch": four icons are wider than a card.
	for _, trigger in if MoveText.followsAll(move) then { "LINK" } else move.triggers or {} do
		table.insert(names, trigger)
	end
	local result = MoveText.applies(move)
	if result then
		table.insert(names, "THEN")
		table.insert(names, result)
	end
	local x = 0
	for i, name in names do
		local wide = if name == "THEN" then size * 0.75 else size
		Icon.new(root, name, {
			Name = name .. i,
			Position = UDim2.fromOffset(x, (size - wide) / 2),
			Size = UDim2.fromOffset(wide, wide),
		})
		x += wide
	end
	root.Size = UDim2.fromOffset(x, size)
	Props.apply(root, props, { "size", "explain" })
	root.Parent = parent
	local function hover(on: boolean)
		if not on then
			Overlay.unhint(root)
		elseif UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
			Overlay.hint(root, "CHASE", Tiles.chaseText(unitId))
		end
	end
	if props.explain then
		local tap = Press.button("ExplainChase")
		tap.AnchorPoint = Vector2.new(0.5, 0.5)
		tap.Position = UDim2.fromScale(0.5, 0.5)
		tap.Size = UDim2.new(1, 12, 1, 16) -- for a thumb
		tap.Selectable = false
		tap.ZIndex = 5
		tap.Parent = root
		Press.bind(tap, {
			hover = hover,
			press = function()
				Overlay.unhint(root)
				Overlay.tip(root, "CHASE", Tiles.chaseText(unitId))
			end,
		})
	else
		-- On a card: the card itself is what a tap is for.
		root.MouseEnter:Connect(function()
			hover(true)
		end)
		root.MouseLeave:Connect(function()
			hover(false)
		end)
	end
	return root
end

local function stars(parent: Instance, count: number, x: number, y: number)
	for i = 1, count do
		Icon.new(parent, "STAR", {
			Name = "Awakening" .. i,
			Position = UDim2.fromOffset(x + (i - 1) * 13, y),
			Size = UDim2.fromOffset(16, 16),
			ZIndex = 4,
		})
	end
end

local UNIT = Vector2.new(112, 156)
Tiles.UNIT_SIZE = UNIT

-- A unit card. Options: unitId, level (nil hides it), awakening, skin (cosmetic
-- id), locked (not owned: drawn dark), slot (team number), selected, ready,
-- onPress(tile).
function Tiles.unit(parent: Instance, props: Props.Props): Tile
	local def = Units.byId[props.unitId]
	local rarity = def.rarity
	local tone = Theme.elementTone(def.element)
	local root = makeRoot("Unit", props, UNIT, {
		"unitId",
		"level",
		"awakening",
		"skin",
		"locked",
		"slot",
		"selected",
		"ready",
		"onPress",
	})
	local function picture(lit: boolean)
		return Shapes.cardPicture(rarity, UNIT.X, UNIT.Y, tone, lit)
	end
	local card = Instance.new("ImageLabel")
	card.Name = "Card"
	card.ResampleMode = Enum.ResamplerMode.Pixelated
	card.BorderSizePixel = 0
	card.Size = UDim2.fromScale(1, 1)
	card.ZIndex = 0
	local fallback = Theme.tone(rarity).base
	card.BackgroundColor3 = fallback
	local first = picture(false)
	if first.content then
		card.BackgroundTransparency = 1
		card.ImageContent = first.content
	end
	card.Parent = root

	local art = Icon.portrait(root, props.unitId, {
		Position = UDim2.fromOffset(11, 18),
		Size = UDim2.fromOffset(90, 90),
		ZIndex = 1,
	}, Tiles.skin(props.skin))
	-- The strip under the portrait holds the rarity word and the chase.
	local strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.BackgroundColor3 = Theme.INK
	strip.BorderSizePixel = 0
	strip.Position = UDim2.fromOffset(10, 106)
	strip.Size = UDim2.fromOffset(92, 40)
	strip.ZIndex = 2
	strip.Parent = root
	Label.heading(strip, rarity, {
		Name = "Rarity",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 18),
		TextSize = 18,
		TextColor3 = Theme.tone(rarity).light,
	})
	Tiles.chase(strip, props.unitId, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 16),
	})

	Icon.new(root, def.element, {
		Name = "Element",
		Position = UDim2.fromOffset(6, 12),
		Size = UDim2.fromOffset(32, 32),
		ZIndex = 3,
	})
	-- The best grade, the quickest read of what a unit is good at.
	local best = "D"
	for _, grade in def.grades :: any do
		if grade == "S" or (best ~= "S" and grade < best) then
			best = grade
		end
	end
	Tiles.grade(root, best, {
		Name = "BestGrade",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 12),
		ZIndex = 3,
	})
	if props.level then
		Label.heading(root, `Lv{props.level}`, {
			Name = "Level",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromOffset(100, 106),
			Size = UDim2.fromOffset(60, 18),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Right,
			outline = 1,
			ZIndex = 3,
		})
	end
	-- Three and more would run into the level: they get a row of their own.
	stars(root, props.awakening or 0, 12, if props.level and (props.awakening or 0) >= 3 then 70 else 88)
	if props.locked then
		art.ImageColor3 = Color3.fromRGB(44, 72, 102)
		Icon.new(root, "LOCK", {
			Name = "Locked",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(56, 64),
			ZIndex = 3,
		})
	end
	if props.slot then
		local badge = Instance.new("Frame")
		badge.Name = "Slot"
		badge.AnchorPoint = Vector2.new(0.5, 1)
		badge.BackgroundTransparency = 1
		badge.Position = UDim2.new(0.5, 0, 0, 22)
		badge.Size = UDim2.fromOffset(32, 28)
		badge.ZIndex = 5
		badge.Parent = root
		Shapes.box(badge, { tone = "gold" })
		Label.heading(badge, tostring(props.slot), {
			Size = UDim2.fromScale(1, 1),
			TextSize = Theme.LABEL,
			TextColor3 = Theme.INK,
		})
	end
	return finish(root, props, parent, function(on)
		local shown = picture(on)
		if shown.content then
			card.ImageContent = shown.content
		end
	end)
end

-- Over the rarity word of a unit card, or on an empty place: how many hits the team
-- would chain with this swap. `better` is green, the rest stays quiet. A second call replaces the first.
function Tiles.hits(card: GuiObject, hits: number, better: boolean)
	local old = card:FindFirstChild("SwapHits")
	if old then
		old:Destroy()
	end
	local plate = Instance.new("Frame")
	plate.Name = "SwapHits"
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.BackgroundTransparency = 1
	plate.Position = UDim2.fromOffset(UNIT.X / 2, 114)
	plate.Size = UDim2.fromOffset(100, 24)
	plate.ZIndex = 5
	plate.Parent = card
	Shapes.box(plate, { tone = if better then "green" else "panel" })
	Label.heading(plate, if hits > 0 then `{hits} HITS` else "NO CHAIN", {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		TextSize = Theme.SMALL,
		TextColor3 = if better then Theme.TEXT else Theme.MUTED,
	})
	if better and not old then
		Motion.pop(plate, 1.3, 0.18)
	end
end

local TILE = Vector2.new(92, 92)
Tiles.TILE_SIZE = TILE

-- Gear wears the colours of unit rarities.
function Tiles.gearTone(defId: string): string
	local quality = GearData.byId[defId].quality
	return if quality == "COMMON" then "quiet" else quality
end

-- A unique item has an icon of its own; plain gear is a weapon or a charm.
function Tiles.gearIcon(defId: string): string
	local def = GearData.byId[defId]
	return if def.item then string.upper(def.item) else def.slot
end

-- A square tile: icon, corner text and a strip of words below.
local function square(name: string, parent: Instance, props: Props.Props, options: { string }, look: any): Tile
	local root = makeRoot(name, props, TILE, options)
	local box = Shapes.box(root, { tone = look.tone })
	if look.icon then
		local side = look.iconSize or 48
		Icon.new(root, look.icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, if look.text then -9 else 0),
			Size = UDim2.fromOffset(side, side),
			ImageTransparency = if props.dim then 0.55 else 0,
		})
	end
	if look.text then
		Label.heading(root, look.text, {
			Name = "Text",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -6),
			Size = UDim2.new(1, -10, 0, 18),
			TextSize = look.textSize or Theme.SMALL,
			TextColor3 = look.textColor or Theme.TEXT,
			fit = true,
		})
	end
	if props.done then
		Icon.new(root, "CHECK", {
			Name = "Done",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -9),
			Size = UDim2.fromOffset(48, 48),
			ZIndex = 5,
		})
	end
	return finish(root, props, parent, function(on)
		Shapes.setBox(box, { tone = look.tone, edge = if on then Theme.tone("gold").shine else nil })
	end)
end

-- One piece of gear. Options: defId, level, equippedBy (unit id: shows a small
-- face), favorite, dim, selected, ready, onPress(tile).
function Tiles.gear(parent: Instance, props: Props.Props): Tile
	local def = GearData.byId[props.defId]
	local level = props.level or 0
	local tile = square("Gear", parent, props, {
		"defId",
		"level",
		"equippedBy",
		"favorite",
		"dim",
		"selected",
		"ready",
		"onPress",
	}, {
		tone = Tiles.gearTone(props.defId),
		icon = Tiles.gearIcon(props.defId),
		text = `{if def.main == "CRIT_RATE" then "CRIT" else def.main} +{level}`,
	})
	-- Quality also shows as one to five marks, not only as a colour.
	local marks = table.find(GearData.QUALITIES, def.quality) :: number
	for i = 1, marks do
		local mark = Instance.new("Frame")
		mark.Name = "Mark" .. i
		mark.BackgroundColor3 = Theme.tone(Tiles.gearTone(props.defId)).shine
		mark.BorderSizePixel = 0
		mark.Position = UDim2.fromOffset(10, 4 + i * 8)
		mark.Size = UDim2.fromOffset(6, 6)
		mark.Parent = tile.root
	end
	if props.favorite then
		Icon.new(tile.root, "HEART", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.fromOffset(24, 24),
			ZIndex = 3,
		})
	end
	if props.equippedBy then
		local face = Instance.new("Frame")
		face.Name = "EquippedBy"
		face.BackgroundColor3 = Theme.elementTone(Units.byId[props.equippedBy].element).base
		face.BorderSizePixel = 0
		face.Position = UDim2.new(1, -38, 0, 34)
		face.Size = UDim2.fromOffset(30, 30)
		face.ZIndex = 3
		face.Parent = tile.root
		Icon.portrait(face, props.equippedBy, { Size = UDim2.fromScale(1, 1) })
	end
	return tile
end

-- Pets in rewards stay out of sight until they are switched on. App/Shell keeps
-- this in step with the flag.
Tiles.petsOn = false

-- One pet. Options: petId, level (nil shows its rarity), helping (it is the one
-- that helps), favorite, hearts (what it is worth to a pet that grows), locked
-- (not found yet: only its outline), dim, done, selected, ready, onPress(tile).
function Tiles.pet(parent: Instance, props: Props.Props): Tile
	local def = Pets.byId[props.petId]
	local tile = square("Pet", parent, props, {
		"petId",
		"level",
		"helping",
		"favorite",
		"hearts",
		"locked",
		"dim",
		"done",
		"selected",
		"ready",
		"onPress",
	}, {
		tone = if props.locked then "quiet" else def.rarity,
		text = if props.hearts then `+{props.hearts}` elseif props.level then `Lv{props.level}` else def.rarity,
	})
	local figure = PetFigure.new(tile.root, {
		petId = props.petId,
		still = true,
		shadow = false,
		locked = props.locked,
		Position = UDim2.fromOffset(46, 66),
	})
	if props.dim then
		figure.image.ImageTransparency = 0.55
	end
	if props.locked then
		Label.heading(tile.root, "?", {
			Name = "Unknown",
			Position = UDim2.fromOffset(0, 16),
			Size = UDim2.new(1, 0, 0, 44),
			TextSize = Theme.HEADING,
			TextColor3 = Theme.MUTED,
			ZIndex = 4,
		})
	end
	if props.helping or props.favorite or props.hearts then
		Icon.new(tile.root, if props.helping then "PETS" else "HEART", {
			Name = "Mark",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.fromOffset(if props.helping then 32 else 24, if props.helping then 32 else 24),
			ZIndex = 4,
		})
	end
	return tile
end

local RESOURCE_TONE: { [string]: string } = {
	GOLD = "gold",
	FREE_GEMS = "blue",
	PAID_GEMS = "gold",
	SUMMON_POINTS = "pink",
	UNIT_XP = "green",
	AWAKEN_MAT = "violet",
	GEAR_ORE = "raised",
	EVENT_TOKENS = "pink",
}

-- An amount of something. Options: resource, amount, have (shows "have/amount"
-- and turns red when short), done (ticked off), text (instead of the
-- amount), dim, selected, ready, onPress.
function Tiles.item(parent: Instance, props: Props.Props): Tile
	local text = props.text or Text.short(props.amount or 0)
	local color = Theme.TEXT
	if props.have then
		text = `{Text.short(props.have)}/{text}`
		color = if props.have >= (props.amount or 0) then Theme.GOOD else Theme.BAD
	end
	return square(
		"Item",
		parent,
		props,
		{ "resource", "amount", "have", "text", "done", "dim", "selected", "ready", "onPress" },
		{
			tone = if props.have then "raised" else RESOURCE_TONE[props.resource] or "raised",
			icon = props.resource,
			text = text,
			textColor = color,
		}
	)
end

-- Frames and titles show themselves instead.
local KIND_ICON: { [string]: string } = {
	AURA = "FIRE",
	TRAIL = "WIND",
	FINISHER_SOUND = "SOUND",
	VICTORY_POSE = "HEART",
}
local KIND_NAME: { [string]: string } = {
	SKIN = "Skin",
	FRAME = "Frame",
	TITLE = "Title",
	AURA = "Aura",
	TRAIL = "Trail",
	FINISHER_SOUND = "Sound",
	VICTORY_POSE = "Pose",
}
Tiles.KIND_NAME = KIND_NAME

-- A cosmetic: skins show the unit wearing them. Options: cosmeticId, done, dim,
-- selected, ready, locked (a small lock in the corner), onPress(tile).
function Tiles.cosmetic(parent: Instance, props: Props.Props): Tile
	local def = Cosmetics.byId[props.cosmeticId]
	local isSkin = def.kind == "SKIN" and def.unitId ~= nil
	local tone = if def.tier == "SHOWPIECE"
		then "MYTHIC"
		elseif def.tier == "EDITION" then "EPIC"
		elseif isSkin then "RARE"
		else "teal"
	local options = { "cosmeticId", "done", "dim", "selected", "ready", "locked", "onPress" }
	local tile = square("Cosmetic", parent, props, options, {
		tone = tone,
		icon = if isSkin then nil else KIND_ICON[def.kind],
		text = KIND_NAME[def.kind],
	})
	if isSkin then
		Icon.portrait(tile.root, def.unitId :: string, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(60, 60),
		}, Tiles.skin(def.id))
	elseif def.kind == "FRAME" then
		local box = Instance.new("Frame")
		box.Name = "Frame"
		box.AnchorPoint = Vector2.new(0.5, 0)
		box.BackgroundColor3 = Theme.INK
		box.BorderSizePixel = 0
		box.Position = UDim2.new(0.5, 0, 0, 13)
		box.Size = UDim2.fromOffset(44, 44)
		box.Parent = tile.root
		Icon.new(box, "TEAM", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		CosmeticArt.frame(box, def.id, 44)
	elseif def.kind == "TITLE" then
		CosmeticArt.nameplate(tile.root, def.id, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			-- Below the lock, or it would cover the first letters.
			Position = UDim2.new(0.5, 0, 0, if props.locked then 44 else 36),
			width = 88,
			height = 28,
		})
	elseif def.color then
		-- A swatch of the cosmetic's own colours.
		for i, color in { def.color, def.color2 or def.color } do
			local swatch = Instance.new("Frame")
			swatch.Name = "Swatch" .. i
			swatch.BackgroundColor3 = Theme.toColor(color :: { number })
			swatch.BorderSizePixel = 0
			swatch.Position = UDim2.fromOffset(8 + (i - 1) * 10, 8)
			swatch.Size = UDim2.fromOffset(10, 10)
			swatch.Parent = tile.root
		end
	end
	if props.locked then
		Icon.new(tile.root, "LOCK", {
			Name = "Locked",
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.fromOffset(24, 24),
			ZIndex = 6,
		})
	end
	return tile
end

-- One entry of a reward list, whatever it is.
export type RewardEntry = {
	kind: "resource" | "gear" | "unit" | "pet" | "cosmetic",
	id: string,
	amount: number,
	new: boolean?, -- units and pets: the first of its kind
	extra: string?, -- units: what a duplicate turned into
	level: number?, -- gear, when it is not new
	name: string,
}

-- Flattens a Types.Reward (what could be won) into entries, in a fixed order.
function Tiles.rewardEntries(reward: any): { RewardEntry }
	local out: { RewardEntry } = {}
	local function add(kind: any, id: string, amount: number, name: string)
		table.insert(out, { kind = kind, id = id, amount = amount, name = name })
	end
	for _, id in reward.units or {} do
		add("unit", id, 1, Units.byId[id].name)
	end
	for _, id in if Tiles.petsOn then reward.pets or {} else {} do
		add("pet", id, 1, Pets.byId[id].name)
	end
	for _, id in reward.cosmetics or {} do
		add("cosmetic", id, 1, Cosmetics.byId[id].name)
	end
	for _, item in reward.gear or {} do
		add("gear", item.defId, 1, GearData.byId[item.defId].name)
		out[#out].level = item.level
	end
	for _, id in { "PAID_GEMS", "FREE_GEMS", "GOLD", "SUMMON_POINTS", "UNIT_XP", "AWAKEN_MAT", "GEAR_ORE" } do
		local amount = reward.resources and reward.resources[id]
		if amount and amount > 0 then
			add("resource", id, amount, Text.resource(id))
		end
	end
	for _, pair in { { "eventTokens", "EVENT_TOKENS" }, { "seasonXp", "SEASON_XP" } } do
		local id, amount = pair[2], reward[pair[1]]
		if amount and amount > 0 then
			add("resource", id, amount, Text.resource(id))
		end
	end
	return out
end

-- The same for a Ledger.Granted (what was really given). `gear` is the
-- profile's gear, to look the new uids up in.
function Tiles.grantedEntries(granted: any, gear: { [string]: any }): { RewardEntry }
	local flat = {
		resources = table.clone(granted.resources or {}),
		cosmetics = granted.cosmetics,
		eventTokens = granted.eventTokens,
		seasonXp = granted.seasonXp,
		gear = {},
	}
	for _, uid in granted.gear or {} do
		if gear[uid] then
			table.insert(flat.gear, { defId = gear[uid].defId, level = gear[uid].level })
		end
	end
	local out = Tiles.rewardEntries(flat)
	for i, unit in granted.units or {} do
		local entry: RewardEntry = {
			kind = "unit",
			id = unit.id,
			amount = 1,
			new = unit.new,
			extra = Text.duplicate(unit),
			name = Units.byId[unit.id].name,
		}
		table.insert(out, i, entry)
	end
	for i, pet in granted.pets or {} do
		local entry: RewardEntry =
			{ kind = "pet", id = pet.id, amount = 1, new = pet.new, name = Pets.byId[pet.id].name }
		table.insert(out, i, entry)
	end
	return out
end

-- A 92×92 tile for any entry. Options: entry, done, dim, ready, onPress(tile), and
-- locked for a cosmetic.
function Tiles.reward(parent: Instance, props: Props.Props): Tile
	local entry: RewardEntry = props.entry
	local rest: Props.Props = table.clone(props)
	rest.entry = nil
	if entry.kind == "resource" then
		rest.resource, rest.amount = entry.id, entry.amount
		return Tiles.item(parent, rest)
	elseif entry.kind == "gear" then
		rest.defId, rest.level = entry.id, entry.level or 0
		rest.done = nil
		return Tiles.gear(parent, rest)
	elseif entry.kind == "pet" then
		rest.petId = entry.id
		return Tiles.pet(parent, rest)
	elseif entry.kind == "cosmetic" then
		rest.cosmeticId = entry.id
		return Tiles.cosmetic(parent, rest)
	end
	local def = Units.byId[entry.id]
	local tile = square("UnitReward", parent, rest, { "done", "dim", "ready", "onPress" }, {
		tone = def.rarity,
		text = entry.extra or def.rarity,
	})
	Icon.portrait(tile.root, entry.id, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(60, 60),
	})
	return tile
end

return Tiles
