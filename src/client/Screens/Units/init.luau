--!strict
-- Every unit: the ones the player has, the ones still to get, and one of them
-- up close with everything that makes it stronger or prettier.
-- Params: unitId, tab ("level" | "awaken" | "kit" | "gear" | "crest" | "skins").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AwakenTab = require("@self/AwakenTab")
local CosmeticFx = require("../UI/CosmeticFx")
local CrestTab = require("@self/CrestTab")
local Filters = require("./Team/Filters")
local GearTab = require("@self/GearTab")
local GetTab = require("@self/GetTab")
local Grade = require("@self/Grade")
local Guide = require("../App/Guide")
local Inventory = require("@self/Inventory")
local Kit = require("../UI")
local KitTab = require("@self/KitTab")
local LevelTab = require("@self/LevelTab")
local Lineup = require("./Team/Lineup")
local Parts = require("@self/Parts")
local Rematch = require("../App/Rematch")
local Router = require("../App/Router")
local Screens = require("../Screens")
local SkinsTab = require("@self/SkinsTab")
local Store = require("../App/Store")
local Text = require("../App/Text")
local Waiting = require("../App/Waiting")

local Banners = require(ReplicatedStorage.Shared.Data.Banners)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local HeroStories = require(ReplicatedStorage.Shared.Data.HeroStories)
local Ledger = require(ReplicatedStorage.Shared.Meta.Ledger)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local STAND = Vector2.new(214, 412)
local GRADES = { { "hp", "HP" }, { "atk", "ATK" }, { "def", "DEF" }, { "crit", "CRIT" }, { "spd", "SPD" } }
local OWNED = {
	{ id = "level", text = "LEVEL", feature = "LEVELING" },
	{ id = "awaken", text = "AWAKEN", feature = "AWAKEN" },
	{ id = "kit", text = "MOVES" },
	{ id = "gear", text = "GEAR", feature = "GEAR" },
	{ id = "crest", text = "CREST", feature = "CRESTS", hidden = true }, -- not there until it opens
	{ id = "skins", text = "SKINS" },
}
local MISSING = { { id = "get", text = "GET" }, { id = "kit", text = "MOVES" } }
local DRAW: { [string]: (view: Parts.View) -> () } = {
	level = LevelTab.draw,
	awaken = AwakenTab.draw,
	kit = KitTab.draw,
	gear = GearTab.draw,
	crest = CrestTab.draw,
	skins = function(view)
		SkinsTab.draw(view)
	end,
	get = GetTab.draw,
}
-- Where the first-session guide wants the player to be.
local GUIDED: { [string]: string } = { LEVEL_UP = "level", GEAR = "gear", AWAKEN = "awaken" }

local function canAwaken(unitId: string): boolean
	local p = Store.profile
	return Ftue.unlocked(p, "AWAKEN") and Upgrades.canAwaken(p, unitId)
end

-- Units still to get, in roster order.
local function missing(filter: Lineup.Filter): { string }
	local out = {}
	for _, unitId in Banners.pool(Store.session.previewUnits) do
		if not Store.profile.roster[unitId] and Lineup.matches(unitId, filter) then
			table.insert(out, unitId)
		end
	end
	return out
end

local function build(ctx: Screens.Ctx): Screens.Built
	local params = ctx.params
	params.view = params.view or { filter = {}, sort = "POWER" }
	local view: { filter: Lineup.Filter, sort: Lineup.Sort } = params.view
	local step = Guide.step()
	params.tab = params.tab
		or (if step then GUIDED[step.step] else nil)
		or (if Ftue.unlocked(Store.profile, "LEVELING") then "level" else "kit")

	local root = Kit.group(nil :: any, { Name = "Units", Size = UDim2.fromScale(1, 1) })
	local left = Kit.group(root, {
		Name = "Collection",
		Position = UDim2.fromOffset(12, 4),
		Size = UDim2.fromOffset(372, 468),
	})
	local inspector = Kit.group(root, {
		Name = "Inspector",
		Position = UDim2.fromOffset(384, 4),
		Size = UDim2.fromOffset(568, 468),
	})
	local stand = Kit.group(inspector, {
		Name = "Stand",
		Position = UDim2.fromOffset(0, 56),
		Size = UDim2.fromOffset(STAND.X, STAND.Y),
	})
	local area = Kit.group(inspector, {
		Name = "Area",
		Position = UDim2.fromOffset(224, 56),
		Size = UDim2.fromOffset(Parts.SIZE.X, Parts.SIZE.Y),
	})
	local tabRow = Kit.group(inspector, { Name = "TabRow", Size = UDim2.new(1, 0, 0, 44) })

	local chosen = ""
	local grid: Kit.Grid
	local figure: Kit.Figure? = nil
	local figureSpot: Frame? = nil
	local wearing: string? = nil
	local drawAll: () -> ()
	local waiting: { [string]: Waiting.Mark } = {}

	---------------------------------------------------------------------------
	-- The unit itself
	---------------------------------------------------------------------------

	local function drawFigure(skin: string?)
		local spot = figureSpot
		if not spot then
			return
		end
		spot:ClearAllChildren()
		wearing = skin
		local owned = Store.profile.roster[chosen] ~= nil
		local new = Kit.figure(spot, {
			unitId = chosen,
			skin = skin,
			scale = 1.5,
			still = not owned,
			Position = UDim2.fromOffset(STAND.X / 2, 246),
			ZIndex = 3,
		})
		if not owned and new.image then
			new.image.ImageColor3 = Color3.fromRGB(26, 46, 72)
		end
		figure = new
		local tap = Instance.new("TextButton")
		tap.Name = "ShowOff"
		tap.BackgroundTransparency = 1
		tap.Position = UDim2.fromOffset(30, 72)
		tap.Selectable = false
		tap.Size = UDim2.fromOffset(STAND.X - 60, 176)
		tap.Text = ""
		tap.ZIndex = 4
		tap.Parent = spot
		tap.Activated:Connect(function()
			Kit.Sound.play("dash")
			new:play("ATTACK")
		end)
	end

	local cheer: (string?) -> ()

	local function drawStand()
		stand:ClearAllChildren()
		local def = Units.byId[chosen]
		local unit = Store.profile.roster[chosen]
		local card = Kit.panel(stand, {
			Name = "Card",
			Size = UDim2.fromScale(1, 1),
			edge = Theme.tone(def.rarity).light,
		})
		Kit.slant(card, {
			tone = def.rarity,
			width = STAND.X - 12,
			height = 96,
		}, { Name = "Floor", Position = UDim2.fromOffset(6, 168), ZIndex = 1 })
		Kit.icon(card, def.element, { Position = UDim2.fromOffset(10, 10), ZIndex = 5 })
		Kit.body(card, def.name, {
			Name = "UnitName",
			Position = UDim2.fromOffset(48, 6),
			Size = UDim2.fromOffset(STAND.X - 58, 40),
			TextSize = 20,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = 5,
			fit = true,
		})
		Kit.heading(card, def.rarity, {
			Name = "Rarity",
			Position = UDim2.fromOffset(12, 50),
			Size = UDim2.fromOffset(110, 18),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.tone(def.rarity).light,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 5,
		})
		Kit.heading(card, def.role, {
			Name = "Role",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 50),
			Size = UDim2.fromOffset(84, 18),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 5,
		})
		local spares = if unit then Upgrades.copies(Store.profile, chosen) else 0
		if spares > 0 then
			Kit.heading(card, if spares == 1 then "1 COPY" else `{spares} COPIES`, {
				Name = "Spares",
				Position = UDim2.fromOffset(12, 70),
				Size = UDim2.fromOffset(110, 18),
				TextSize = Theme.SMALL,
				TextColor3 = Theme.tone("teal").light,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
			})
		end
		figureSpot = Kit.group(card, { Name = "Spot", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
		drawFigure(if unit then unit.skin else nil)
		if HeroStories.byId[chosen] and Screens.canOpen("HeroStories") then
			Kit.iconButton(card, "HERO_STORIES", {
				Name = "HeroStory",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -10, 0, 74),
				ZIndex = 6,
				onPress = function()
					Router.open("HeroStories", { hero = chosen })
				end,
			})
		end
		if unit then
			for i = 1, #Economy.AWAKEN do
				Kit.icon(card, if i <= unit.awakening then "STAR" else "STAR_EMPTY", {
					Name = "Star" .. i,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(STAND.X / 2 + (i - (#Economy.AWAKEN + 1) / 2) * 30, 276),
					Size = UDim2.fromOffset(28, 28),
					ZIndex = 5,
				})
			end
			Grade.row(card, chosen, {
				Position = UDim2.fromOffset(8, 292),
				Size = UDim2.fromOffset(STAND.X - 16, 42),
				cheer = cheer,
				ZIndex = 5,
			})
		end
		for i, stat in GRADES do
			local x = 10 + (i - 1) % 3 * 67
			local y = 332 + (i - 1) // 3 * 27
			Kit.heading(card, stat[2], {
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(36, 28),
				TextSize = Theme.SMALL,
				TextColor3 = Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			Kit.grade(card, (def.grades :: any)[stat[1]], {
				Name = "Grade_" .. stat[1],
				Position = UDim2.fromOffset(x + 36, y + 1),
				Size = UDim2.fromOffset(26, 26),
			})
		end
		Kit.heading(
			card,
			if unit then `POWER {Text.number(Snapshot.unitPower(Store.profile, chosen))}` else "NOT YOURS YET",
			{
				Name = "Power",
				Position = UDim2.fromOffset(8, 386),
				Size = UDim2.new(1, -16, 0, 22),
				TextSize = Theme.SMALL,
				TextColor3 = if unit then Theme.GOLD else Theme.MUTED,
				fit = true,
			}
		)
	end

	-- A flash and a move when something got better.
	function cheer(cue: string?)
		Kit.Sound.play(cue or "levelup")
		local spot = figureSpot
		if spot then
			CosmeticFx.fireworks(
				Kit.group(spot, { Position = UDim2.fromOffset(20, 70), Size = UDim2.fromOffset(174, 150), ZIndex = 5 }),
				Vector2.new(174, 150),
				1
			)
		end
		if figure then
			figure:play("SKILL")
		end
	end

	---------------------------------------------------------------------------
	-- Tabs
	---------------------------------------------------------------------------

	local function drawTab()
		local owned = Store.profile.roster[chosen] ~= nil
		local tab = params.tab
		if not owned and tab ~= "kit" then
			tab = "get"
		end
		DRAW[tab]({
			unitId = chosen,
			area = area,
			play = function(slot: string)
				Kit.Sound.play("dash")
				if figure then
					figure:play(slot)
				end
			end,
			try = function(skin: string?)
				if skin ~= wearing then
					drawFigure(skin)
				end
			end,
			cheer = cheer,
		})
	end

	local function drawTabs()
		tabRow:ClearAllChildren()
		local owned = Store.profile.roster[chosen] ~= nil
		local current = if owned or params.tab == "kit" then params.tab else "get"
		local list = {}
		local mark = waiting[chosen]
		for _, tab: any in if owned then OWNED else MISSING do
			local locked = tab.feature and not Ftue.unlocked(Store.profile, tab.feature)
			if locked and tab.hidden then
				continue
			end
			table.insert(list, {
				icon = if locked then "LOCK" else nil,
				id = tab.id,
				text = tab.text,
				ready = (tab.id == "crest" and mark ~= nil and mark.crest)
					or (tab.id == "awaken" and canAwaken(chosen))
					or (tab.id == "gear" and mark ~= nil and (mark.WEAPON or mark.CHARM)),
			})
		end
		Kit.tabs(tabRow, {
			tabs = list,
			selected = current,
			tabWidth = if #list > 5 then 109 elseif owned then 126 else 180,
			onSelect = function(id: string)
				local unit = Store.profile.roster[chosen]
				params.tab = if id == "get" then "level" else id
				local own = if unit then unit.skin else nil
				if wearing ~= own then
					drawFigure(own) -- a skin that was only being tried
				end
				drawTab()
				Kit.Motion.slide(area, 20, 0, 0.12)
			end,
		})
	end

	---------------------------------------------------------------------------
	-- The collection
	---------------------------------------------------------------------------

	local bagRow = Kit.group(left, {
		Name = "BagRow",
		Position = UDim2.fromOffset(0, 414),
		Size = UDim2.fromOffset(364, 54),
	})
	local function drawBag()
		bagRow:ClearAllChildren()
		local unlocked = Ftue.unlocked(Store.profile, "GEAR")
		Kit.button(bagRow, {
			Name = "Bag",
			Size = UDim2.fromScale(1, 1),
			kind = "quiet",
			enabled = unlocked,
			onDenied = function()
				Kit.toast("Win Stage 1-6 to open the gear bag.", "info")
			end,
			icon = if unlocked then "WEAPON" else "LOCK",
			text = if not unlocked
				then "GEAR BAG  •  WIN STAGE 1-6"
				else `GEAR BAG {Ledger.gearCount(Store.profile)}/{Ledger.gearCapacity(Store.ctx())}`,
			textSize = Theme.SMALL,
			onPress = function()
				Inventory.open("gear")
			end,
		})
	end

	local function choose(unitId: string)
		if unitId ~= chosen then
			chosen = unitId
			params.unitId = unitId
			grid.refresh()
			drawTabs()
			drawStand()
			drawTab()
			Kit.Motion.slide(stand, -16, 0, 0.14)
		end
	end

	local filters: Filters.Bar
	local none = Kit.group(left, {
		Name = "None",
		Position = UDim2.fromOffset(0, 60),
		Size = UDim2.fromOffset(364, 300),
		Visible = false,
	})
	local function units(): { string }
		local out = Lineup.owned(view.filter, view.sort)
		for _, unitId in missing(view.filter) do
			table.insert(out, unitId)
		end
		return out
	end
	local function list(keepPlace: boolean)
		local shown = units()
		grid.set(shown, keepPlace)
		none:ClearAllChildren()
		none.Visible = #shown == 0
		if #shown == 0 then
			Kit.empty(none, {
				icon = "FILTER",
				title = "NOBODY FITS",
				text = "No unit matches this filter.",
				button = "SHOW ALL",
				onPress = function()
					table.clear(view.filter :: any)
					filters.refresh()
					list(false)
				end,
			})
		end
	end
	filters = Filters.bar(left, { Size = UDim2.fromOffset(364 - Rematch.room(), 44) }, view, function()
		list(false)
	end)
	Rematch.button(left, 364)
	grid = Kit.grid(left, {
		Position = UDim2.fromOffset(0, 50),
		Size = UDim2.new(1, 0, 1, -108),
		cell = Kit.UNIT_SIZE,
		gap = 6,
		columns = 3,
		render = function(parent: Instance, unitId: string)
			local unit = Store.profile.roster[unitId]
			return Kit.unitTile(parent, {
				Name = "Unit_" .. unitId,
				unitId = unitId,
				level = if unit then unit.level else nil,
				awakening = if unit then unit.awakening else nil,
				skin = if unit then unit.skin else nil,
				locked = unit == nil,
				selected = unitId == chosen,
				ready = waiting[unitId] ~= nil,
				onPress = function()
					choose(unitId)
				end,
			}).root
		end,
	})

	function drawAll()
		waiting = Waiting.all(Store.profile)
		drawBag()
		list(true)
		drawTabs()
		drawStand()
		drawTab()
	end

	local first = units()
	local wanted = params.unitId
	chosen = if wanted and Banners.obtainable(wanted, Store.session.previewUnits)
		then wanted
		else first[1] or Lineup.owned({}, "POWER")[1] or missing({})[1]
	params.unitId = chosen
	ctx.scope:add(Store.watch({ "roster", "copies", "gear", "wallet", "session", "story" }, drawAll))
	return {
		root = root,
		onOpen = function()
			local at = table.find(units(), chosen)
			if at and at > 6 then
				grid.scrollTo(at)
			end
		end,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "UNITS",
	backdrop = "DOJO",
	wallet = { "GOLD", "UNIT_XP", "AWAKEN_MAT" },
	build = build,
} :: Screens.Screen
