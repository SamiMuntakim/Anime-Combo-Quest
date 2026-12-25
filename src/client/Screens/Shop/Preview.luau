--!strict
-- A live look at what a product is: the player's own unit wearing the skin, the
-- aura or trail moving, the frame around their portrait, the sound to play.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticArt = require("../../UI/CosmeticArt")
local CosmeticFx = require("../../UI/CosmeticFx")
local CosmeticView = require("../../UI/CosmeticView")
local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local Paint = require("../../UI/Paint")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Products = require(ReplicatedStorage.Shared.Data.Products)
local Profile = require(ReplicatedStorage.Shared.Meta.Profile)
local Purchases = require(ReplicatedStorage.Shared.Meta.Purchases)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Preview = {}

local TIER_TONE = { RECOLOR = "blue", EDITION = "violet", SHOWPIECE = "pink" }
local CATEGORY_TONE: { [string]: string } = {
	CURRENCY = "gold",
	STARTER = "blue",
	VIP = "gold",
	BOOST = "violet",
	COSMETIC = "teal",
	BUNDLE = "pink",
	SLOTS = "quiet",
	HELPER = "green",
	SERVER_TREAT = "violet",
	SEASON = "gold",
}

function Preview.tone(product: Products.ProductDef): string
	if product.category == "SKIN" then
		local def = Cosmetics.byId[(product.grants.cosmetics :: { string })[1]]
		return (TIER_TONE :: any)[def.tier] or "blue"
	elseif product.category == "DIRECT_UNLOCK" then
		return Units.byId[(product.grants.units :: { string })[1]].rarity
	end
	return CATEGORY_TONE[product.category] or "blue"
end

-- A small lit room in the colour of the product: slashes, dots and a floor.
local function room(parent: Instance, tone: string, w: number, h: number, floor: number?)
	local colors = Theme.tone(tone)
	local wide, tall = w // 2, h // 2
	local ground = if floor then floor // 2 else tall
	local picture = Paint.picture(`room:{tone}:{wide}:{tall}:{ground}`, wide, tall, function(canvas)
		local back = colors.deep:Lerp(Theme.INK, 0.35)
		local a, b = Paint.pack(back), Paint.pack(colors.deep:Lerp(colors.base, 0.35))
		local c = Paint.pack(colors.base:Lerp(back, 0.35))
		local top, face = Paint.pack(colors.light:Lerp(colors.deep, 0.35)), Paint.pack(colors.deep:Lerp(Theme.INK, 0.2))
		for y = 0, tall - 1 do
			for x = 0, wide - 1 do
				local color = a
				local slash = x + y // 2 - wide * 0.42
				if y >= ground then
					color = if y < ground + 2 then top elseif (x + y) % 26 == 0 then a else face
				elseif slash > 0 and slash < wide * 0.4 then
					color = if slash > wide * 0.27 and slash < wide * 0.32 then c else b
				elseif Paint.halftone(x, y, (1 - math.abs(slash) / wide) * 0.6 - 0.05, 6) then
					color = b
				end
				Paint.set(canvas, x, y, color)
			end
		end
	end)
	local label = Icons.image(parent, { Name = "Room", Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	Paint.apply(label, picture, colors.deep)
end

local function lead(): string
	local unitId = Store.profile.teams.showcase
	return if Store.profile.roster[unitId] then unitId else Profile.STARTERS[1]
end

local function wearing(unitId: string): string?
	local unit = Store.profile.roster[unitId]
	return unit and unit.skin
end

type Box = { stage: Frame, w: number, h: number, big: boolean }

-- The unit in the middle. In the big view a tap makes it show a move.
local function hero(box: Box, props: { [string]: any })
	local scale = if box.big then 2 elseif box.h >= 170 then 1.5 else 1
	local all: { [string]: any } = {
		scale = scale,
		Position = UDim2.fromOffset(box.w / 2, box.h - (if box.big then 44 else 10)),
		ZIndex = 2,
	}
	for key, value in props do
		all[key] = value
	end
	local figure = Kit.figure(box.stage, all)
	if box.big then
		CosmeticView.stage(box.stage, figure, Vector2.new(220, 260), all.Position)
		Kit.body(box.stage, "Tap to see a move", {
			Name = "TapHint",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -6),
			Size = UDim2.fromOffset(200, 22),
			TextSize = Theme.NOTE,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 5,
		})
	end
end

local function portrait(box: Box, unitId: string, skin: string?, frameId: string?, x: number, y: number, side: number)
	CosmeticView.portrait(box.stage, unitId, skin, frameId, side, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		ZIndex = 4,
	})
end

local BARS = { 0.3, 0.55, 0.85, 0.6, 1, 0.7, 0.9, 0.5, 0.25 }

local function sound(box: Box, cosmeticId: string)
	local accent = Theme.tone("teal")
	local left, floor = box.w / 2 - #BARS * 7, box.h / 2 + (if box.big then 20 else 14)
	local tall = if box.big then 110 else 56
	local bars = {}
	for i, high in BARS do
		local bar = Instance.new("Frame")
		bar.Name = "Bar" .. i
		bar.AnchorPoint = Vector2.new(0, 1)
		bar.BackgroundColor3 = if i % 2 == 0 then accent.light else accent.shine
		bar.BorderSizePixel = 0
		bar.Position = UDim2.fromOffset(left + (i - 1) * 14, floor)
		bar.Size = UDim2.fromOffset(10, high * tall)
		bar.ZIndex = 3
		bar.Parent = box.stage
		bars[i] = bar
	end
	local function play()
		CosmeticFx.finisher(cosmeticId)
		Kit.Motion.run(bars[1], "wave", 1.3, "linear", function(a)
			for i, bar in bars do
				local jump = math.abs(math.sin(a * 22 + i * 1.3)) * (1 - a) + BARS[i] * a
				bar.Size = UDim2.fromOffset(10, math.max(4, math.floor(jump * tall / 2) * 2))
			end
		end)
	end
	if box.h >= 170 then
		Kit.heading(box.stage, "16 HITS!", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(box.w / 2, if box.big then 36 else 8),
			Size = UDim2.new(1, -10, 0, 30),
			TextSize = if box.big then Theme.HEADING else Theme.LABEL,
			TextColor3 = Theme.GOLD,
			ZIndex = 3,
		})
	end
	Kit.button(box.stage, {
		Name = "PlaySound",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if box.big then -28 else -6),
		Size = if box.big then UDim2.fromOffset(200, 54) else UDim2.fromOffset(116, 40),
		text = "PLAY",
		textSize = if box.big then Theme.LABEL else Theme.SMALL,
		icon = "SOUND",
		iconSize = if box.big then 32 else 24,
		kind = "secondary",
		quietPress = true,
		ZIndex = 5,
		onPress = play,
	})
end

local function bigIcon(box: Box, icon: string, words: string, note: string?)
	local side = if box.big then 96 else 48
	local middle = if box.big then box.h / 2 - 40 else box.h / 2 - 20
	Kit.icon(box.stage, icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(box.w / 2, middle),
		Size = UDim2.fromOffset(side, side),
		ZIndex = 3,
	})
	Kit.heading(box.stage, words, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(box.w / 2, middle + side / 2 + 4),
		Size = UDim2.new(1, -16, 0, if box.big then 46 else 30),
		TextSize = if box.big then Theme.TITLE else Theme.HEADING,
		TextColor3 = Theme.GOLD,
		outline = 3,
		ZIndex = 3,
		fit = true,
	})
	if note then
		Kit.body(box.stage, note, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(box.w / 2, middle + side / 2 + (if box.big then 54 else 32)),
			Size = UDim2.new(1, -16, 0, 22),
			TextSize = Theme.NOTE,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 3,
			fit = true,
		})
	end
end

-- Units side by side in what a bundle gives them.
local function parade(box: Box, cosmeticIds: { string })
	local skins, rest = {}, {}
	for _, id in cosmeticIds do
		table.insert(if Cosmetics.byId[id].kind == "SKIN" then skins else rest, id)
	end
	local scale = if box.big and #skins <= 2 then 1.5 else 1
	local middle = if #rest > 0 then box.w / 2 + 50 else box.w / 2 -- the rest stands in a column on the left
	local pitch = math.min(110 * scale, (box.w - 40) / math.max(#skins, 1))
	for i, id in skins do
		local back = i % 2 == 0
		Kit.figure(box.stage, {
			unitId = Cosmetics.byId[id].unitId,
			skin = id,
			scale = scale,
			Position = UDim2.fromOffset(
				middle + (i - (#skins + 1) / 2) * pitch,
				box.h - (if box.big then 60 else 14) - (if back then 22 else 0)
			),
			ZIndex = if back then 2 else 3,
		})
	end
	for i, id in rest do
		Kit.cosmeticTile(box.stage, {
			cosmeticId = id,
			Position = UDim2.fromOffset(8, 8 + (i - 1) * 98),
			ZIndex = 4,
		})
	end
end

local DRAW: { [string]: (box: Box, cosmeticId: string) -> () } = {
	SKIN = function(box, id)
		hero(box, { unitId = Cosmetics.byId[id].unitId, skin = id })
	end,
	AURA = function(box, id)
		hero(box, { unitId = lead(), skin = wearing(lead()), aura = id })
	end,
	TRAIL = function(box, id)
		hero(box, { unitId = lead(), skin = wearing(lead()), trail = id })
	end,
	FRAME = function(box, id)
		portrait(box, lead(), wearing(lead()), id, box.w / 2, box.h / 2, if box.big then 160 else 88)
	end,
	FINISHER_SOUND = sound,
}

-- Every pass in a set, by its icon.
local function passes(box: Box, skuIds: { string })
	local side = if box.big then 80 else 40
	local pitch = side + (if box.big then 24 else 12)
	local top = math.ceil(#skuIds / 2) -- the longer row
	for i, skuId in skuIds do
		local below = i > top
		local count = if below then #skuIds - top else top
		local x = (if below then i - top else i) - (count + 1) / 2
		local tile = Kit.panel(box.stage, {
			Name = "Pass" .. i,
			tone = Preview.tone(Products.byId[skuId]),
			AnchorPoint = Vector2.new(0.5, 0.5),
			-- A little low: the shelf has a tag in the top corner.
			Position = UDim2.fromOffset(
				box.w / 2 + x * pitch,
				box.h / 2 + 12 + (if below then pitch / 2 else -pitch / 2)
			),
			Size = UDim2.fromOffset(side, side),
			ZIndex = 3,
		})
		Kit.icon(tile, Products.byId[skuId].icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(if box.big then 64 else 32, if box.big then 64 else 32),
		})
	end
end

-- What a pass without looks does, in one big word.
local PASS_WORDS: { [string]: { string } } = {
	PASS_DOUBLE_DROPS = { "2X", "plain gear and Forge Ore" },
	PASS_SPEED_3X = { "3X", "battle speed" },
	PASS_SKIP_SUMMON = { "SKIP", "summon animations" },
	PASS_GEAR_BAG = {
		`{Economy.GEAR_SLOTS_FREE} > {Economy.GEAR_SLOTS_FREE + Economy.GEAR_SLOTS_PASS}`,
		"gear slots",
	},
	PASS_PET_BAG = { `{Economy.PET_SLOTS_FREE} > {Economy.PET_SLOTS_FREE + Economy.PET_SLOTS_PASS}`, "pets" },
}

-- Bundles and VIP: the player's profile as it would look, whole.
local function outfit(box: Box, cosmeticIds: { string })
	local by: { [string]: string } = {}
	for _, id in cosmeticIds do
		by[Cosmetics.byId[id].kind] = id
	end
	local skin = by.SKIN and Cosmetics.byId[by.SKIN]
	local unitId = if skin then skin.unitId :: string else lead()
	local feet = box.h - (if box.big then 44 else 14)
	if by.VICTORY_POSE and box.big then
		CosmeticFx.victory(box.stage, by.VICTORY_POSE, { Vector2.new(box.w / 2 + 20, feet) }, 1.2)
	end
	hero(box, {
		unitId = unitId,
		skin = by.SKIN or wearing(unitId),
		aura = by.AURA,
		trail = by.TRAIL,
		Position = UDim2.fromOffset(box.w / 2 + (if box.h >= 170 then 30 else 34), feet),
	})
	-- The same corner a player has on the hub.
	local side = if box.h >= 170 then 72 else 52
	portrait(box, unitId, by.SKIN or wearing(unitId), by.FRAME, 14 + side / 2, 16 + side / 2, side)
	if by.TITLE and box.h >= 170 then
		Kit.body(box.stage, (Players.LocalPlayer :: Player).DisplayName, {
			Position = UDim2.fromOffset(26 + side, 18),
			Size = UDim2.fromOffset(150, 22),
			ZIndex = 4,
			fit = true,
		})
		CosmeticArt.nameplate(box.stage, by.TITLE, {
			Position = UDim2.fromOffset(22 + side, 44),
			height = 30,
			ZIndex = 4,
		})
	end
end

-- Draws a product into a box of `size`. `big` adds things to try. `gave` is what
-- a finished purchase brought; without it, what the next one would.
function Preview.new(
	parent: Instance,
	skuId: string,
	size: Vector2,
	big: boolean,
	props: { [string]: any },
	gave: { [string]: number }?
): Frame
	local product = Products.byId[skuId]
	local grants = Purchases.contents(Store.profile, product, Store.ctx().restricted)
	local resources: { [string]: number } = gave or grants.resources or {}
	local stage = Kit.group(parent, props)
	stage.Name = "Preview"
	stage.Size = UDim2.fromOffset(size.X, size.Y)
	stage.ClipsDescendants = true
	local box: Box = { stage = stage, w = size.X, h = size.Y, big = big }
	local cosmetics = grants.cosmetics
	local flat = not cosmetics and not grants.units and not grants.celebration
	local first = if cosmetics then Cosmetics.byId[cosmetics[1]] else nil
	flat = flat or (first ~= nil and (first.kind == "FINISHER_SOUND" or first.kind == "FRAME"))
	local floor = if flat then nil else size.Y - (if big then 56 else 24)
	room(stage, Preview.tone(product), size.X, size.Y, floor)

	if product.contains and cosmetics then
		parade(box, cosmetics)
	elseif product.contains then
		passes(box, product.contains)
	elseif cosmetics and (product.once or product.category == "VIP") then
		outfit(box, cosmetics)
		-- The first two amounts; the page has the whole list.
		local shown = 0
		for _, id in Economy.RESOURCES do
			local amount = resources[id]
			if amount and shown < 2 then
				Kit.pill(stage, {
					Name = "Amount" .. id,
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.new(0, 8, 1, -8 - shown * 36),
					icon = id,
					text = Text.short(amount),
					ZIndex = 6,
				})
				shown += 1
			end
		end
	elseif first then
		DRAW[first.kind](box, first.id)
	elseif grants.units then
		hero(box, { unitId = grants.units[1] })
	elseif grants.helperWins then
		bigIcon(box, "XP", "DOUBLE XP", `for your next {grants.helperWins} wins`)
	elseif grants.revives then
		bigIcon(box, "HEART", "REVIVE", "for one lost wave")
	elseif PASS_WORDS[skuId] then
		bigIcon(box, product.icon, PASS_WORDS[skuId][1], PASS_WORDS[skuId][2])
	elseif product.category == "CURRENCY" then
		bigIcon(box, "PAID_GEMS", Text.number(resources.PAID_GEMS or 0), "Paid Gems")
	elseif grants.celebration then
		CosmeticFx.fireworks(
			Kit.group(stage, { Position = UDim2.fromOffset(20, 20), Size = UDim2.new(1, -40, 1, -80), ZIndex = 1 }),
			Vector2.new(size.X - 40, size.Y / 2),
			if big then 3 else 2
		)
		hero(box, { unitId = lead(), skin = wearing(lead()) })
	else
		bigIcon(box, product.icon, if grants.season then "PREMIUM" else "")
	end
	return stage
end

return Preview
