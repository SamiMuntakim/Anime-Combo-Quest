--!strict
-- The menu UI kit in one table. Guide for screen authors:
-- docs/02-visuals-and-audio/ui-kit.md.

local Anchors = require("@self/Anchors")
local Backdrop = require("@self/Backdrop")
local Button = require("@self/Button")
local Dialogue = require("@self/Dialogue")
local Explained = require("@self/Explained")
local Figure = require("@self/Figure")
local Grid = require("@self/Grid")
local Icon = require("@self/Icon")
local Inputs = require("@self/Inputs")
local Label = require("@self/Label")
local Motion = require("@self/Motion")
local Music = require("@self/Music")
local Overlay = require("@self/Overlay")
local PetFigure = require("@self/PetFigure")
local Picker = require("@self/Picker")
local Pips = require("@self/Pips")
local Press = require("@self/Press")
local Rewards = require("@self/Rewards")
local Scope = require("@self/Scope")
local Shapes = require("@self/Shapes")
local Sound = require("@self/Sound")
local Theme = require("@self/Theme")
local Tiles = require("@self/Tiles")
local Widgets = require("@self/Widgets")

export type Button = Button.Button
export type Figure = Figure.Figure
export type Grid = Grid.Grid
export type PetFigure = PetFigure.PetFigure
export type Scope = Scope.Scope
export type Tile = Tiles.Tile
export type RewardEntry = Tiles.RewardEntry
export type Window = Overlay.Window
export type Bar = Widgets.Bar
export type Tab = Widgets.Tab
export type Tabs = Widgets.Tabs
export type Strip = Widgets.Strip

return table.freeze({
	Theme = Theme,
	Motion = Motion,
	Music = Music,
	Sound = Sound,
	Scope = Scope,

	-- Words and pictures
	heading = Label.heading,
	body = Label.body,
	explained = Explained.body,
	icon = Icon.new,
	setIcon = Icon.set,
	portrait = Icon.portrait,
	figure = Figure.new,
	pet = PetFigure.new,
	petFace = PetFigure.face,

	-- Layout
	group = Widgets.group,
	stack = Widgets.stack,
	panel = Widgets.panel,
	plate = Widgets.plate,
	slant = Shapes.slant,
	grid = Grid.new,

	-- Buttons and controls
	button = Button.new,
	hero = Button.hero,
	iconButton = Button.icon,
	priceButton = Button.price,
	tabs = Widgets.tabs,
	cycle = Widgets.cycle,
	picker = Picker.new,
	toggle = Inputs.toggle,
	slider = Inputs.slider,
	textInput = Inputs.text,
	focus = Press.focus,

	-- Small displays
	pill = Widgets.pill,
	bar = Widgets.bar,
	countdown = Widgets.countdown,
	currencies = Widgets.currencies,
	empty = Widgets.empty,
	loading = Widgets.loading,
	dot = Button.dot,

	-- Things a player owns or can get
	unitTile = Tiles.unit,
	grade = Tiles.grade,
	grades = Tiles.grades,
	chase = Tiles.chase,
	pips = Pips.new,
	gearTile = Tiles.gear,
	gearTone = Tiles.gearTone,
	gearIcon = Tiles.gearIcon,
	petTile = Tiles.pet,
	itemTile = Tiles.item,
	cosmeticTile = Tiles.cosmetic,
	rewardTile = Tiles.reward,
	rewardEntries = Tiles.rewardEntries,
	grantedEntries = Tiles.grantedEntries,
	skin = Tiles.skin,
	KIND_NAME = Tiles.KIND_NAME,
	UNIT_SIZE = Tiles.UNIT_SIZE,
	TILE_SIZE = Tiles.TILE_SIZE,

	-- Over the screen
	window = Overlay.window,
	confirm = Overlay.confirm,
	toast = Overlay.toast,
	tip = Overlay.tip,
	rewards = Rewards.show,
	dialogue = Dialogue.play,

	anchor = Anchors.set,
	backdrop = Backdrop.new,
})
