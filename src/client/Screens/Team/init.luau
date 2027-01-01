--!strict
-- The Team Builder: four places in turn order, the chain they make, and every
-- unit to swap in. Tap a unit then a place, or a place then a unit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local ChainStrip = require("@self/ChainStrip")
local Draft = require("@self/Draft")
local Filters = require("@self/Filters")
local Kit = require("../UI")
local Lineup = require("@self/Lineup")
local Presets = require("@self/Presets")
local Rematch = require("../App/Rematch")
local Router = require("../App/Router")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Swaps = require("@self/Swaps")
local Text = require("../App/Text")
local Tiles = require("../UI/Tiles")

local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local TeamChain = require(ReplicatedStorage.Shared.Meta.TeamChain)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme
local LEFT = 556
local INSET = 9 -- between the tray edge and the first place
local PITCH = 142

-- What the last tap picked up: a place in the team, or a unit from the grid.
type Held = { slot: number?, unitId: string? }

-- Dims a roster card whose unit is already in the team. The place number stays bright.
local function takenShade(card: GuiObject)
	local shade = Instance.new("Frame")
	shade.Name = "Taken"
	shade.BackgroundColor3 = Theme.INK
	shade.BackgroundTransparency = 0.4
	shade.BorderSizePixel = 0
	shade.Position = UDim2.fromOffset(4, 10)
	shade.Size = UDim2.new(1, -8, 1, -14)
	shade.ZIndex = 4
	shade.Parent = card
	Kit.heading(shade, "IN TEAM", {
		Name = "InTeam",
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 0, 24),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		outline = 1,
	})
end

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Team", Size = UDim2.fromScale(1, 1) })
	local function area(name: string, x: number, y: number, width: number, height: number): Frame
		return Kit.group(root, {
			Name = name,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(width, height),
		})
	end
	local presets = area("Presets", 12, 4, LEFT, 44)
	-- The team in use lies on a gold tray of its own, so it never reads as more of the roster.
	Kit.panel(root, {
		Name = "Tray",
		tone = "raised",
		edge = Theme.GOLD,
		Position = UDim2.fromOffset(12, 50),
		Size = UDim2.fromOffset(LEFT, 194),
	})
	Kit.plate(root, {
		Name = "TrayTitle",
		tone = "gold",
		text = "YOUR TEAM",
		textSize = Theme.SMALL,
		width = 180,
		height = 32,
		Position = UDim2.fromOffset(12 + LEFT - 190, 16),
	})
	local places = area("Places", 12, 62, LEFT, 180)
	local chain = area("ChainArea", 12, 246, ChainStrip.SIZE.X, ChainStrip.SIZE.Y)
	local bar = area("Bar", 12, 370, LEFT, 100)

	local params = ctx.params
	params.view = params.view or { filter = {}, sort = "POWER" }
	local view: { filter: Lineup.Filter, sort: Lineup.Sort } = params.view
	local held: Held = {}
	local before: { string }? = nil -- the team before BUILD A CHAIN, for UNDO
	local draft: Draft.Draft
	local grid: Kit.Grid
	local filters: Filters.Bar
	local drawPlaces: () -> ()
	local drawBar: () -> ()

	-- With a place or a hero picked up, every card says what the swap does to the chain.
	local swaps = Swaps.new()
	local now = 0 -- hits of the team on screen
	local listed: { string } = {} -- the units in the grid
	local cards: { [string]: GuiObject } = {}
	local function badge(card: GuiObject?, hits: number)
		if card and card.Parent then
			Tiles.hits(card, hits, hits > now)
		end
	end
	local function drawHits()
		local teams: { { string } }, targets: { number | string } = {}, {}
		local function add(slots: { string }?, target: number | string)
			if slots then
				table.insert(teams, slots)
				table.insert(targets, target)
			end
		end
		local slot = held.slot
		local mover = if slot then draft.slots[slot] else held.unitId
		if mover and mover ~= "" then
			for i = 1, Teams.SIZE do
				add(Swaps.after(draft.slots, mover, i), i)
			end
		end
		if slot then
			for _, unitId in listed do
				add(Swaps.after(draft.slots, unitId, slot), unitId)
			end
		end
		swaps.look(teams, function(i, hits)
			local target = targets[i]
			badge(
				if type(target) == "number"
					then places:FindFirstChild("Place" .. target) :: GuiObject?
					else cards[target],
				hits
			)
		end)
	end

	local function hold(next: Held)
		held = next
		drawPlaces()
		drawBar()
		grid.refresh()
		drawHits()
	end

	-- The unit that is held, in the team or not.
	local function heldUnit(): string?
		if held.slot then
			local unitId = draft.slots[held.slot]
			return if unitId ~= "" then unitId else nil
		end
		return held.unitId
	end

	local function tapPlace(slot: number)
		local from, unitId = held.slot, held.unitId
		held = {}
		if from == slot then
			hold({})
		elseif from then
			before = nil
			draft.swap(from, slot)
		elseif unitId then
			before = nil
			draft.place(slot, unitId)
		else
			hold({ slot = slot })
		end
	end

	local function tapUnit(unitId: string)
		local at = table.find(draft.slots, unitId)
		local gap = table.find(draft.slots, "")
		if held.slot then
			local slot = held.slot
			held = {}
			if at == slot then
				hold({})
				return
			end
			before = nil
			draft.place(slot, unitId)
		elseif held.unitId == unitId then
			hold({})
		elseif not at and gap then
			held, before = {}, nil
			draft.place(gap, unitId) -- an empty place needs no second tap
		else
			hold({ unitId = unitId })
		end
	end

	---------------------------------------------------------------------------
	-- The four places
	---------------------------------------------------------------------------

	local shown: { [number]: string } = {}
	function drawPlaces()
		places:ClearAllChildren()
		local lit = heldUnit()
		for i = 1, Teams.SIZE do
			local unitId = draft.slots[i]
			local at = UDim2.fromOffset(INSET + (i - 1) * PITCH, 0)
			local place: GuiObject
			if unitId ~= "" then
				local unit = Store.profile.roster[unitId]
				place = Kit.unitTile(places, {
					Name = "Place" .. i,
					Position = at,
					unitId = unitId,
					level = unit.level,
					awakening = unit.awakening,
					skin = unit.skin,
					slot = i,
					selected = unitId == lit,
					onPress = function()
						tapPlace(i)
					end,
				}).root
				Kit.body(places, Units.byId[unitId].name, {
					Name = "Name" .. i,
					Position = at + UDim2.fromOffset(-11, 157),
					Size = UDim2.fromOffset(134, 20),
					TextSize = Theme.NOTE,
					TextXAlignment = Enum.TextXAlignment.Center,
					fit = true,
				})
			else
				local empty = Kit.button(places, {
					Name = "Place" .. i,
					Position = at,
					Size = UDim2.fromOffset(Kit.UNIT_SIZE.X, Kit.UNIT_SIZE.Y),
					kind = if held.slot == i then "picked" else "quiet",
					icon = "PLUS",
					onPress = function()
						tapPlace(i)
					end,
				})
				Kit.heading(empty.face, tostring(i), {
					Name = "Number",
					Position = UDim2.fromOffset(0, 8),
					Size = UDim2.new(1, 0, 0, 24),
					TextColor3 = if held.slot == i then Theme.inkOn("snow") else Theme.MUTED,
				})
				place = empty.root
			end
			if shown[i] and shown[i] ~= unitId then
				Kit.Motion.slide(place, 0, -18, 0.18)
			end
			shown[i] = unitId
			if i < Teams.SIZE then
				Kit.icon(places, "ARROW_RIGHT", {
					Name = "Then" .. i,
					Position = at + UDim2.fromOffset(Kit.UNIT_SIZE.X + 3, 66),
					Size = UDim2.fromOffset(24, 24),
				})
			end
		end
	end

	---------------------------------------------------------------------------
	-- The bar below: what to do with the held unit, or with the whole team
	---------------------------------------------------------------------------

	local function unitBar(unitId: string)
		local def = Units.byId[unitId]
		local card = Kit.panel(bar, {
			Name = "Held",
			tone = "raised",
			edge = Theme.GOLD,
			Size = UDim2.fromScale(1, 1),
		})
		Kit.icon(card, def.element, { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(28, 28) })
		Kit.body(card, def.name, {
			Name = "HeldName",
			Position = UDim2.fromOffset(46, 10),
			Size = UDim2.fromOffset(188, 28),
			TextSize = 20,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		Kit.heading(card, `{def.role} • POWER {Text.number(Snapshot.unitPower(Store.profile, unitId))}`, {
			Name = "HeldPower",
			Position = UDim2.fromOffset(14, 42),
			Size = UDim2.fromOffset(130, 20), -- the chase icons may begin at 144
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		Kit.chase(card, unitId, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(234, 40),
			explain = true,
		})
		Kit.body(card, if held.slot then "Tap a unit. Green: longer chain!" else "Tap a place. Green: longer chain!", {
			Name = "Hint",
			Position = UDim2.fromOffset(14, 66),
			Size = UDim2.fromOffset(220, 24),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.GOLD,
			fit = true,
		})
		local x = LEFT - 10
		local function add(name: string, text: string, icon: string, enabled: boolean, onPress: (Kit.Button) -> ())
			x -= 98
			local face = Kit.button(card, {
				Name = name,
				Position = UDim2.fromOffset(x, 12),
				Size = UDim2.fromOffset(94, 76),
				kind = "secondary",
				enabled = enabled,
				onPress = onPress,
			}).face
			Kit.icon(face, icon, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 8),
			})
			Kit.heading(face, text, {
				Position = UDim2.fromOffset(4, 42),
				Size = UDim2.new(1, -8, 0, 22),
				TextSize = Theme.SMALL,
				fit = true,
			})
		end
		if Screens.canOpen("Units") then
			add("Upgrade", "UPGRADE", "ARROW_UP", true, function()
				Router.open("Units", { unitId = unitId })
			end)
		end
		local leads = Store.profile.teams.showcase == unitId
		add("Showcase", if leads then "ON HOME" else "SHOW OFF", "HEART", not leads, function(button)
			local result = Act.run(button, "Teams.setShowcase", { unitId = unitId }, {
				good = `{def.name} now leads your team on the home screen!`,
			})
			if result.ok then
				hold({})
			end
		end)
		if held.slot then
			add("Remove", "TAKE OUT", "MINUS", draft.count() > 1, function()
				local slot = held.slot :: number
				held, before = {}, nil
				draft.slots[slot] = ""
				draft.save()
			end)
		end
	end

	local function teamBar()
		local card = Kit.group(bar, { Name = "Total", Size = UDim2.fromOffset(150, 100) })
		Kit.heading(card, "POWER", {
			Position = UDim2.fromOffset(0, 16),
			Size = UDim2.new(1, 0, 0, 20),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.MUTED,
		})
		Kit.heading(card, Text.number(Snapshot.teamPower(Store.profile, draft.slots)), {
			Name = "TeamPower",
			Position = UDim2.fromOffset(8, 40),
			Size = UDim2.new(1, -16, 0, 40),
			TextSize = Theme.HEADING,
			fit = true,
		})
		local old = before
		Kit.button(bar, {
			Name = if old then "Undo" else "Test",
			Position = UDim2.fromOffset(158, 22),
			Size = UDim2.fromOffset(116, 78), -- its neighbour leans out to 282
			kind = "secondary",
			text = if old then "UNDO" else "TEST TEAM",
			textSize = Theme.SMALL,
			note = if old then "Old order" else "Free practice",
			enabled = old ~= nil or draft.count() > 0,
			onPress = function(button)
				if old then
					before = nil
					draft.slots = old
					draft.save()
					return
				end
				button:setBusy(true)
				draft.settle()
				Router.open("Battle", { stageId = "dummy" })
			end,
		})
		if old then
			Kit.hero(bar, {
				Name = "Test",
				Position = UDim2.fromOffset(282, 14),
				Size = UDim2.fromOffset(280, 86),
				kind = "primary",
				text = "TEST TEAM",
				icon = "PLAY",
				onPress = function(button)
					button:setBusy(true)
					draft.settle()
					Router.open("Battle", { stageId = "dummy" })
				end,
			})
			return
		end
		Kit.hero(bar, {
			Name = "BuildChain",
			Position = UDim2.fromOffset(282, 14),
			Size = UDim2.fromOffset(280, 86),
			kind = "primary",
			text = "BUILD A CHAIN",
			textSize = Theme.LABEL,
			icon = "BOLT",
			iconSize = 32,
			onPress = function(button)
				button:setBusy(true)
				local best = TeamChain.build(Store.profile, function()
					task.wait()
				end)
				if not root.Parent then
					return
				end
				button:setBusy(false)
				if not best then
					return
				elseif table.concat(best.slots, " ") == table.concat(draft.slots, " ") then
					Kit.toast("This is already your best chain!", "good")
					return
				end
				local old: { string } = draft.slots
				before = old
				held = {}
				draft.slots = best.slots
				draft.save()
				Kit.Sound.play("launch")
				local safe = if best.sustain then ", with someone to keep you safe" else ""
				Kit.toast(`{best.hits} hits in a row{safe}!`, "good")
			end,
		})
	end

	function drawBar()
		bar:ClearAllChildren()
		local unitId = heldUnit()
		if unitId then
			unitBar(unitId)
		else
			teamBar()
		end
	end

	---------------------------------------------------------------------------
	-- Every unit
	---------------------------------------------------------------------------

	local right = area("Roster", 580, 4, 372, 468)
	local none = Kit.group(right, {
		Name = "None",
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.new(1, 0, 1, -52),
		Visible = false,
	})
	local function list(keepPlace: boolean)
		local owned = Lineup.owned(view.filter, view.sort)
		listed = owned
		grid.set(owned, keepPlace)
		drawHits()
		none:ClearAllChildren()
		none.Visible = #owned == 0
		if #owned == 0 then
			Kit.empty(none, {
				icon = "FILTER",
				title = "NOBODY FITS",
				text = "None of your units match this filter.",
				button = "SHOW ALL",
				onPress = function()
					table.clear(view.filter :: any)
					filters.refresh()
					list(false)
				end,
			})
		end
	end
	filters = Filters.bar(right, { Size = UDim2.fromOffset(364 - Rematch.room(), 44) }, view, function()
		list(false)
	end)
	Rematch.button(right, 364, function()
		draft.settle()
	end)
	grid = Kit.grid(right, {
		Position = UDim2.fromOffset(0, 50),
		Size = UDim2.new(1, 0, 1, -50),
		cell = Kit.UNIT_SIZE,
		gap = 6,
		columns = 3,
		render = function(parent: Instance, unitId: string)
			local unit = Store.profile.roster[unitId]
			local slot = table.find(draft.slots, unitId)
			local lit = heldUnit() == unitId
			local card = Kit.unitTile(parent, {
				Name = "Unit_" .. unitId,
				unitId = unitId,
				level = unit.level,
				awakening = unit.awakening,
				skin = unit.skin,
				slot = slot,
				selected = lit,
				onPress = function()
					tapUnit(unitId)
				end,
			}).root
			cards[unitId] = card
			if slot and not lit then
				takenShade(card)
			end
			-- Scrolled into view after its swap was played.
			local after = if held.slot then Swaps.after(draft.slots, unitId, held.slot) else nil
			local hits = if after then swaps.known(after) else nil
			if hits then
				Tiles.hits(card, hits, hits > now)
			end
			return card
		end,
	})

	draft = Draft.new(function()
		Presets.draw(presets, draft)
		drawPlaces()
		now = ChainStrip.draw(chain, draft.slots, function(state)
			table.clear(view.filter :: any)
			view.filter.chases = state
			filters.refresh()
			list(false)
		end)
		drawBar()
		grid.refresh()
		drawHits()
	end)
	list(false)
	local first = true
	ctx.scope:add(Store.watch({ "teams", "roster", "gear", "session" }, function()
		if not first then
			swaps.forget()
			list(true)
		end
		first = false
		local index = draft.index
		draft.load()
		if draft.index ~= index then
			before = nil
			hold({})
		end
	end))
	return {
		root = root,
		destroy = function()
			swaps.stop()
			root:Destroy()
		end,
	}
end

return {
	title = "TEAM",
	backdrop = "DOJO",
	build = build,
} :: Screens.Screen
