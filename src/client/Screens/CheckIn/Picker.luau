--!strict
-- The window for picking a unit: look at each one move, compare, take one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local CosmeticView = require("../../UI/CosmeticView")
local Kit = require("../../UI")
local Store = require("../../App/Store")

local CheckIn = require(ReplicatedStorage.Shared.Meta.Domains.CheckIn)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Moves = require(ReplicatedStorage.Shared.Data.Moves)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local Picker = {}

local STAGE = Vector2.new(286, 396)

-- The choice of this milestone that is still open, or nil.
function Picker.pending(milestone: string?): CheckIn.Pending?
	for _, pending in CheckIn.view(Store.profile, Store.ctx()).pending do
		if milestone == nil or pending.milestone == milestone then
			return pending
		end
	end
	return nil
end

local function drawStage(parent: Frame, unitId: string)
	parent:ClearAllChildren()
	local def = Units.byId[unitId]
	local tone = Theme.elementTone(def.element)
	local view = Kit.panel(parent, { Name = "Stage", Size = UDim2.fromScale(1, 1), edge = tone.light })
	-- Light from above in the unit's own colour.
	for i, width in { 250, 180, 110 } do
		local beam = Instance.new("Frame")
		beam.Name = "Beam" .. i
		beam.AnchorPoint = Vector2.new(0.5, 0)
		beam.BackgroundColor3 = tone.light
		beam.BackgroundTransparency = 0.88
		beam.BorderSizePixel = 0
		beam.Position = UDim2.new(0.5, 0, 0, 4)
		beam.Size = UDim2.new(0, width, 1, -52)
		beam.ZIndex = 0
		beam.Parent = view
	end
	local feet = UDim2.new(0.5, 0, 1, -64)
	local figure = Kit.figure(view, { unitId = unitId, scale = 2, Position = feet, ZIndex = 2 })
	figure:play("ATTACK")
	CosmeticView.stage(view, figure, Vector2.new(220, 270), feet)
	Kit.body(view, "Tap to see the moves", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -10),
		Size = UDim2.new(1, -16, 0, 22),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
end

-- A unit you own turns into something else, the same as in a summon.
local function whatYouGet(unitId: string): string
	if not Store.profile.roster[unitId] then
		return "New for you!"
	end
	local more = Upgrades.duplicate(Store.profile, unitId)
	if more.gold then
		return `You have this one and all the copies it can use. You get {more.gold} Gold.`
	elseif Upgrades.needsCopy(Store.profile, unitId) then
		return `You have this one. You get an extra copy: use it for +1, which is {Economy.GRADE_STATS * 100}% more HP, ATK and DEF.`
	end
	return "You have this one and all the copies it can use. You get one more to keep."
end

local function drawFacts(parent: Frame, unitId: string)
	parent:ClearAllChildren()
	local def = Units.byId[unitId]
	Kit.heading(parent, def.name, {
		Name = "UnitName",
		Size = UDim2.new(1, 0, 0, 32),
		TextSize = Theme.HEADING,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local row = Kit.stack(parent, {
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(1, 0, 0, 28),
		across = true,
	})
	Kit.pill(row, { text = def.rarity, tone = def.rarity, LayoutOrder = 1 })
	Kit.pill(row, { text = def.element, icon = def.element, LayoutOrder = 2 })
	Kit.pill(row, { text = def.role, LayoutOrder = 3 })
	Kit.grades(parent, unitId, { Position = UDim2.fromOffset(0, 71) })
	Kit.chase(parent, unitId, { Position = UDim2.fromOffset(0, 109), explain = true })
	local chase = Moves[def.kit.CHASE]
	Kit.body(parent, `Joins a combo with {chase.name}`, {
		Position = UDim2.fromOffset(100, 107),
		Size = UDim2.new(1, -100, 0, 28),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.body(parent, whatYouGet(unitId), {
		Name = "Gives",
		Position = UDim2.fromOffset(0, 136),
		Size = UDim2.new(1, 0, 0, 24),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.GOLD,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
end

-- Does nothing if there is no open choice. `milestone` nil takes the first.
function Picker.open(milestone: string?)
	local found = Picker.pending(milestone)
	if not found then
		return
	end
	local pending = found :: CheckIn.Pending
	local options = pending.options
	local window = Kit.window({
		title = `PICK YOUR {pending.rarity}`,
		tone = pending.rarity,
		size = Vector2.new(860, 484),
	})
	local body = window.body

	local function take(button: Kit.Button, unitId: string)
		local new = Store.profile.roster[unitId] == nil
		local result = Act.run(button, "CheckIn.choose", { milestone = pending.milestone, unitId = unitId })
		if result.ok then
			window.close()
			Kit.rewards(Kit.grantedEntries(result.data.granted, Store.profile.gear), {
				title = if new then "NEW TEAMMATE!" else "ONE MORE!",
				note = if new then `{Units.byId[unitId].name} is ready to join your team.` else nil,
			})
		end
	end

	local chosen = options[1]
	local stage = Kit.group(body, { Name = "Look", Size = UDim2.fromOffset(STAGE.X, STAGE.Y) })
	local right = Kit.group(body, {
		Name = "Right",
		Position = UDim2.fromOffset(STAGE.X + 20, 0),
		Size = UDim2.new(1, -STAGE.X - 20, 1, 0),
	})
	local cell = Kit.UNIT_SIZE
	local facts = Kit.group(right, {
		Name = "Facts",
		Position = UDim2.fromOffset(4, cell.Y + 14),
		Size = UDim2.new(1, -4, 0, 160),
	})
	local button: Kit.Button
	local cards: Kit.Grid
	local function choose(unitId: string)
		chosen = unitId
		drawStage(stage, unitId)
		drawFacts(facts, unitId)
		if button then
			button:setText(`CHOOSE {string.upper(Units.byId[unitId].name)}`)
		end
	end
	cards = Kit.grid(right, {
		Position = UDim2.fromOffset(-8, -8),
		Size = UDim2.new(1, 16, 0, cell.Y + 20),
		cell = cell,
		gap = 6,
		items = options,
		render = function(parent, unitId)
			return Kit.unitTile(parent, {
				Name = "Unit_" .. unitId,
				unitId = unitId,
				selected = unitId == chosen,
				onPress = function()
					choose(unitId)
					cards.refresh()
				end,
			}).root
		end,
	})
	choose(chosen)
	button = Kit.button(right, {
		Name = "Choose",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 58),
		text = `CHOOSE {string.upper(Units.byId[chosen].name)}`,
		kind = "primary",
		onPress = function(pressed)
			take(pressed, chosen)
		end,
	})
end

return Picker
