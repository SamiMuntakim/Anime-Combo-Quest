--!strict
-- How something for sale looks and reads: tiles, names, what it does, and what
-- buying it would mean for the player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearText = require("../Units/GearText")
local Kit = require("../../UI")
local Press = require("../../UI/Press")
local Shapes = require("../../UI/Shapes")
local Text = require("../../App/Text")

local Auction = require(ReplicatedStorage.Shared.Meta.Domains.Auction)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local State = require(ReplicatedStorage.Shared.Meta.State.Auction)
local Types = require(ReplicatedStorage.Shared.Meta.Types)
local Units = require(ReplicatedStorage.Shared.Data.Units)

type Item = State.Goods

local Theme = Kit.Theme

local Goods = {}

local QUALITY_TONE: { [string]: string } =
	{ COMMON = "quiet", REFINED = "RARE", MASTERWORK = "LEGENDARY", ASTRAL = "MYTHIC" }

function Goods.tone(item: Item): string
	return if item.kind == "COPY" then Units.byId[item.id].rarity else QUALITY_TONE[GearData.byId[item.id].quality]
end

-- "Yellow Flash" or "Storm Edge +3"
function Goods.name(item: Item): string
	local level = item.level or 0
	return Auction.itemName(item) .. (if level > 0 then ` +{level}` else "")
end

-- "Legendary unit copy", "Refined weapon" or "Astral weapon, Snail Shell set"
function Goods.kind(item: Item): string
	if item.kind == "COPY" then
		local rarity = Units.byId[item.id].rarity
		return `{string.sub(rarity, 1, 1)}{string.lower(string.sub(rarity, 2))} unit copy`
	end
	return GearText.kind(item.id)
end

local function asGear(item: Item): Types.GearInstance
	return {
		defId = item.id,
		level = item.level or 0,
		secondary = (item.secondary or "CRIT_RATE") :: Types.StatId,
		origin = "",
		paidDerived = item.paid,
		bound = false,
		favorite = false,
		createdAt = 0,
	}
end

function Goods.stats(item: Item): { GearText.Line }
	return GearText.lines(asGear(item))
end

-- The art alone, centred on `props.Position`.
function Goods.picture(parent: Instance, item: Item, size: number, props: { [string]: any }): ImageLabel
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Size = UDim2.fromOffset(size, size)
	if item.kind == "COPY" then
		return Kit.portrait(parent, item.id, props)
	end
	return Kit.icon(parent, GearData.byId[item.id].slot, props)
end

-- A 92×92 tile. Options: selected, onPress.
function Goods.tile(parent: Instance, item: Item, props: { [string]: any }): GuiObject
	if item.kind == "GEAR" then
		props.defId, props.level = item.id, item.level
		return Kit.gearTile(parent, props).root
	end
	local tone = Goods.tone(item)
	local root = Goods.box(parent, tone, props)
	root.Size = UDim2.fromOffset(Kit.TILE_SIZE.X, Kit.TILE_SIZE.Y)
	Goods.picture(root, item, 64, { Position = UDim2.fromOffset(46, 38) })
	Kit.heading(root, "COPY", {
		Name = "Text",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(1, -10, 0, 18),
		TextSize = Theme.SMALL,
		ZIndex = 3,
	})
	return root
end

-- A coloured box that can be tapped. Options: selected, onPress, and any
-- property of the root.
function Goods.box(parent: Instance, tone: string, props: { [string]: any }): GuiObject
	local root: GuiObject
	if props.onPress then
		root = Press.button("Goods")
	else
		root = Kit.group(nil :: any, { Name = "Goods" })
	end
	local function style(on: boolean): Shapes.BoxStyle
		return { tone = tone, edge = if on then Theme.tone("gold").shine else nil }
	end
	local box = Shapes.box(root, style(props.selected == true))
	for key, value in props do
		if string.match(key, "^%u") then
			(root :: any)[key] = value
		end
	end
	if props.onPress then
		Press.bind(root :: GuiButton, {
			hover = function(on)
				Shapes.setBox(box, style(on or props.selected == true))
			end,
			press = props.onPress,
		})
	end
	root.Parent = parent
	return root
end

-- Gold with its coin in front, for price tags.
function Goods.price(parent: Instance, gold: number, props: { [string]: any }): Frame
	local tag = Kit.group(parent, { Name = "Price", BackgroundTransparency = 0, BackgroundColor3 = Theme.INK })
	local color, size = props.color, props.textSize
	props.color, props.textSize = nil, nil
	for key, value in props do
		(tag :: any)[key] = value
	end
	Kit.icon(tag, "GOLD", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 6, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
	})
	Kit.heading(tag, Text.number(gold), {
		Name = "Gold",
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -36, 1, 0),
		TextSize = size or Theme.SMALL,
		TextColor3 = color or Theme.GOLD,
		fit = true,
	})
	return tag
end

export type Meaning = { icon: string, title: string, text: string, good: boolean }

-- The unit on the active team that gains the most from a piece of gear.
local function bestWearer(p: Types.Profile, item: Item): (string?, number, number)
	local with = table.clone(p)
	with.gear = table.clone(p.gear)
	with.gear["market"] = asGear(item)
	local worn: any = if GearData.byId[item.id].slot == "WEAPON" then { weapon = "market" } else { charm = "market" }
	local best: string?, before, after = nil, 0, 0
	for _, unitId in p.teams.presets[p.teams.active].slots do
		if p.roster[unitId] then
			local now, new = Snapshot.unitPower(p, unitId), Snapshot.unitPower(with, unitId, worn)
			if new - now > after - before then
				best, before, after = unitId, now, new
			end
		end
	end
	return best, before, after
end

-- What buying this would mean, said before the player pays.
function Goods.meaning(p: Types.Profile, item: Item): Meaning
	local outcome = Auction.outcome(p, item)
	local name = Auction.itemName(item)
	if outcome.kind == "NEW" then
		return { icon = "SUMMON", title = "NEW UNIT!", text = `{name} joins you at level 1.`, good = true }
	elseif outcome.kind == "GRADE" then
		local grade = outcome.grade :: number
		return {
			icon = "ARROW_UP",
			title = `GRADE {grade}`,
			text = `Your {name} gets +{Text.percent(grade * Economy.GRADE_STATS)} HP, ATK and DEF in all.`,
			good = true,
		}
	elseif outcome.kind == "COPY" then
		return {
			icon = "SWAP",
			title = "ONE MORE SPARE",
			text = `Your {name} is at the top grade. You can only sell this copy again.`,
			good = false,
		}
	end
	local unitId, before, after = bestWearer(p, item)
	if unitId then
		return {
			icon = "TEAM",
			title = `POWER +{Text.number(after - before)}`,
			text = `{Units.byId[unitId].name} would go from {Text.number(before)} to {Text.number(after)}.`,
			good = true,
		}
	end
	local set = GearText.set(item.id)
	if set then
		return { icon = "TEAM", title = "PART OF A SET", text = `Both {set.name} pieces: {set.text}`, good = false }
	end
	return { icon = "TEAM", title = "NO UPGRADE", text = "Your team already wears better gear.", good = false }
end

return Goods
