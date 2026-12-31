--!strict
-- The Bag: everything the player owns, in one window. Gear is Units/Bag; items, pets and
-- looks are a grid with the picked one beside it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Bag = require("./Bag")
local CosmeticView = require("../../UI/CosmeticView")
local EarnGuide = require("../../App/EarnGuide")
local Equip = require("../Shop/Equip")
local Grade = require("./Grade")
local Kit = require("../../UI")
local Lead = require("../../App/Lead")
local Owned = require("../Profile/Owned")
local PetText = require("../../Battle/PetText")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local AuctionData = require(ReplicatedStorage.Shared.Data.Auction)
local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local Ledger = require(ReplicatedStorage.Shared.Meta.Ledger)
local Ownership = require(ReplicatedStorage.Shared.Meta.Ownership)
local PetData = require(ReplicatedStorage.Shared.Data.Pets)
local Pets = require(ReplicatedStorage.Shared.Meta.Domains.Pets)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local Inventory = {}

local TOP = 48 -- the row above the grid

-- As the player left them, for as long as they are here.
local lastTab: string? = nil
local lookKind = "ALL"

---------------------------------------------------------------------------
-- A grid on the left, the picked one on the right
---------------------------------------------------------------------------

type Entry = {
	key: string,
	-- Items
	icon: string?,
	unitId: string?, -- extra copies of this unit
	useCopy: boolean?, -- the unit has room for one
	name: string?,
	amount: number?,
	label: string?, -- on the tile, instead of the amount
	about: string?,
	earn: string?, -- the resource EarnGuide explains
	go: { text: string, screen: string, params: { [string]: any }? }?,
	-- Pets
	pet: any,
	helping: boolean?,
	-- Looks
	state: string?,
}
type Shelf = {
	watch: { string },
	list: () -> { Entry },
	tile: (parent: Instance, entry: Entry, props: { [string]: any }) -> GuiObject,
	detail: (parent: Frame, entry: Entry) -> (),
	top: ((parent: Frame, redraw: () -> ()) -> ())?,
	empty: { [string]: any },
}

local function drawShelf(area: Frame, scope: Kit.Scope, shelf: Shelf)
	local top = Kit.group(area, { Name = "Top", Size = UDim2.fromOffset(Bag.LEFT, TOP) })
	local detail = Kit.group(area, {
		Name = "Detail",
		Position = UDim2.fromOffset(Bag.LEFT + 12, 0),
		Size = UDim2.new(1, -Bag.LEFT - 12, 1, 0),
	})
	local empty = Kit.empty(area, shelf.empty)
	local list: { Entry } = {}
	local chosen: string? = nil
	local grid: Kit.Grid
	local function drawDetail()
		detail:ClearAllChildren()
		for _, entry in list do
			if entry.key == chosen then
				shelf.detail(detail, entry)
			end
		end
	end
	local offset = if shelf.top then TOP else 0
	grid = Kit.grid(area, {
		Name = "Things",
		Position = UDim2.fromOffset(0, offset),
		Size = UDim2.new(0, Bag.LEFT, 1, -offset),
		cell = Kit.TILE_SIZE,
		gap = 6,
		columns = 5,
		render = function(parent: Instance, entry: Entry)
			return shelf.tile(parent, entry, {
				Name = "Thing_" .. entry.key,
				selected = entry.key == chosen,
				onPress = function()
					chosen = entry.key
					grid.refresh()
					drawDetail()
				end,
			})
		end,
	})
	local function draw()
		list = shelf.list()
		local here = false
		for _, entry in list do
			here = here or entry.key == chosen
		end
		if not here then
			chosen = if list[1] then list[1].key else nil
		end
		empty.Visible = #list == 0
		top:ClearAllChildren()
		if shelf.top then
			shelf.top(top, draw)
		end
		grid.set(list, true)
		drawDetail()
	end
	scope:add(Store.watch(shelf.watch, draw))
end

-- Name, a line below it and what there is to say, under a picture `y` tall.
local function words(parent: Frame, y: number, name: string, note: string?, text: string, tall: number)
	Kit.body(parent, name, {
		Name = "ThingName",
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 28),
		TextSize = 22,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Center,
		fit = true,
	})
	if note then
		Kit.body(parent, note, {
			Name = "Note",
			Position = UDim2.fromOffset(0, y + 28),
			Size = UDim2.new(1, 0, 0, 22),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
			fit = true,
		})
	end
	Kit.body(parent, text, {
		Name = "About",
		Position = UDim2.fromOffset(8, y + 56),
		Size = UDim2.new(1, -16, 0, tall),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
end

-- The one thing to do with it, at the bottom. `row` 1 is the lowest.
local function action(parent: Frame, row: number, name: string, text: string, kind: string, onPress: (any) -> ())
	Kit.button(parent, {
		Name = name,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -(row - 1) * 58),
		Size = UDim2.new(1, 0, 0, 52),
		kind = kind,
		text = text,
		onPress = onPress,
	})
end

---------------------------------------------------------------------------
-- Items: currencies, materials, extra copies and what came from the shop
---------------------------------------------------------------------------

local USES: { { id: string, text: string } } = {
	{ id = "GOLD", text = "Pays for levels, awakenings and gear upgrades." },
	{ id = "FREE_GEMS", text = "Summon new units with them." },
	{ id = "PAID_GEMS", text = "They only work for the Paid Summon." },
	{ id = "SUMMON_POINTS", text = "Trade them for units, copies and supplies." },
	{ id = "UNIT_XP", text = "Raises the level of your units." },
	{ id = "AWAKEN_MAT", text = "Awakens your units and makes them stronger." },
	{ id = "GEAR_ORE", text = "Upgrades weapons and charms." },
}

local function items(): { Entry }
	local p = Store.profile
	local out: { Entry } = {}
	for _, use in USES do
		local amount = (p.wallet :: any)[use.id] or 0
		if amount > 0 then
			table.insert(out, {
				key = use.id,
				icon = use.id,
				name = Text.resource(use.id),
				amount = amount,
				about = use.text,
				earn = use.id,
			})
		end
	end
	if p.event.tokens > 0 then
		table.insert(out, {
			key = "EVENT_TOKENS",
			icon = "EVENT_TOKENS",
			name = Text.resource("EVENT_TOKENS"),
			amount = p.event.tokens,
			about = "Spend them in the event's shop before it ends.",
			go = { text = "GO TO EVENT", screen = "Event" },
		})
	end
	local tracks = if Pets.isOpen(p, Store.ctx()) then Pets.tracks(p) else 0
	if tracks > 0 then
		table.insert(out, {
			key = "TRACKS",
			icon = "PETS",
			name = "Tracks",
			amount = tracks,
			about = "Every battle you win leaves one. They hatch pets in the Pet Den.",
			go = { text = "GO TO PET DEN", screen = "Pets", params = { tab = "den" } },
		})
	end
	for _, item in Owned.list() do
		table.insert(out, {
			key = item.id,
			icon = item.icon,
			name = item.name,
			label = item.label,
			about = item.text .. ".",
		})
	end
	for _, unitId in Units.order do
		local copies, unit = Upgrades.copies(p, unitId), p.roster[unitId]
		if copies > 0 and unit then
			local room = unit.grade < Economy.GRADE_MAX
			local sells = AuctionData.COPY_WORTH[Units.byId[unitId].rarity] ~= nil
			table.insert(out, {
				key = "copy_" .. unitId,
				unitId = unitId,
				name = Units.byId[unitId].name,
				amount = copies,
				label = `x{copies}`,
				about = if room
					then `Extra copies. Use one to make this unit +{unit.grade + 1}.`
					else `Extra copies. This unit is already +{Economy.GRADE_MAX}.`,
				useCopy = room,
				go = if sells then { text = "GO TO AUCTION", screen = "Auction" } else nil,
			})
		end
	end
	return out
end

local ITEMS: Shelf = {
	watch = { "roster", "wallet", "event", "pets", "counters", "commerce", "copies", "session" },
	list = items,
	empty = {
		icon = "CHEST",
		title = "NOTHING HERE YET",
		text = "Win battles and finish quests to fill your bag.",
	},
	tile = function(parent, entry, props)
		props.resource = entry.icon
		props.amount = entry.amount
		props.text = entry.label
		local root = Kit.itemTile(parent, props).root
		if entry.unitId then
			Kit.portrait(root, entry.unitId, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 8),
				Size = UDim2.fromOffset(56, 56),
			})
		end
		return root
	end,
	detail = function(parent, entry)
		if entry.unitId then
			Kit.portrait(parent, entry.unitId, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 14),
				Size = UDim2.fromOffset(112, 112),
			})
		else
			Kit.icon(parent, entry.icon :: string, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 22),
				Size = UDim2.fromOffset(96, 96),
			})
		end
		words(
			parent,
			136,
			entry.name or "",
			if entry.amount then `You have {Text.number(entry.amount)}` else nil,
			entry.about or "",
			90
		)
		local earn, go = entry.earn, entry.go
		if entry.useCopy then
			local row = if go and Screens.canOpen(go.screen) then 2 else 1
			action(parent, row, "UseCopy", "USE A COPY", "primary", function()
				Grade.open(entry.unitId :: string)
			end)
		end
		if earn then
			action(parent, 1, "GetMore", "HOW TO GET MORE", "secondary", function()
				EarnGuide.open(earn)
			end)
		elseif go and Screens.canOpen(go.screen) then
			action(parent, 1, "Go", go.text, "secondary", function()
				Router.open(go.screen, table.clone(go.params or {}))
			end)
		end
	end,
}

---------------------------------------------------------------------------
-- Pets
---------------------------------------------------------------------------

local PETS: Shelf = {
	watch = { "pets", "story", "session" },
	list = function()
		local p = Store.profile
		local out: { Entry } = {}
		for uid, pet in p.pets.owned do
			table.insert(out, { key = uid, pet = pet, helping = p.pets.active == uid })
		end
		table.sort(out, function(a: Entry, b: Entry): boolean
			if a.helping ~= b.helping then
				return a.helping == true
			elseif a.pet.level ~= b.pet.level then
				return a.pet.level > b.pet.level
			elseif a.pet.petId ~= b.pet.petId then
				return a.pet.petId < b.pet.petId
			end
			return a.key < b.key
		end)
		return out
	end,
	empty = {},
	top = function(parent)
		local count, most = Ledger.petCount(Store.profile), Ledger.petCapacity(Store.ctx())
		Kit.heading(parent, `{count}/{most}`, {
			Name = "Count",
			Size = UDim2.fromOffset(160, 44),
			TextSize = Theme.SMALL,
			TextColor3 = if count >= most then Theme.BAD else Theme.TEXT,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end,
	tile = function(parent, entry, props)
		props.petId = entry.pet.petId
		props.level = entry.pet.level
		props.favorite = entry.pet.favorite
		props.helping = entry.helping
		return Kit.petTile(parent, props).root
	end,
	detail = function(parent, entry)
		local pet, def = entry.pet, PetData.byId[entry.pet.petId]
		Kit.pet(parent, { petId = pet.petId, scale = 1.5, Position = UDim2.new(0.5, 0, 0, 124) })
		local team = table.concat(PetText.team(pet.petId, pet.level), ", ")
		words(
			parent,
			136,
			def.name,
			`Level {pet.level}`,
			`{team} for the whole team. {PetText.start(pet.petId, pet.level)}`,
			84
		)
		if not entry.helping then
			action(parent, 2, "Help", "HELP MY TEAM", "primary", function(button)
				Act.run(button, "Pets.equip", { uid = entry.key }, { good = `{def.name} is helping your team!` })
			end)
		end
		action(parent, 1, "SeePet", "SEE PET", "secondary", function()
			Router.open("Pets", { uid = entry.key, petId = pet.petId })
		end)
	end,
}

---------------------------------------------------------------------------
-- Looks
---------------------------------------------------------------------------

local LOOK_KINDS = {
	{ id = "ALL", text = "ALL LOOKS" },
	{ id = "SKIN", text = "SKINS" },
	{ id = "STYLE", text = "STYLE" },
}

local LOOKS: Shelf = {
	watch = { "cosmetics", "equipped", "roster", "session" },
	list = function()
		local worn: { Entry }, rest: { Entry } = {}, {}
		for _, id in Cosmetics.order do
			local isSkin = Cosmetics.byId[id].kind == "SKIN"
			if
				Ownership.has(Store.profile, Store.session.passes, id)
				and (lookKind == "ALL" or (lookKind == "SKIN") == isSkin)
			then
				local state = Equip.state({ id })
				table.insert(if state == "ON" then worn else rest, { key = id, state = state })
			end
		end
		return table.move(rest, 1, #rest, #worn + 1, worn)
	end,
	empty = {
		icon = "CROWN",
		title = "NO LOOKS YET",
		text = "Quests, events, waves and raids give looks.",
	},
	top = function(parent, redraw)
		Kit.cycle(parent, {
			Name = "Kind",
			Size = UDim2.fromOffset(200, 44),
			icon = "FILTER",
			options = LOOK_KINDS,
			selected = lookKind,
			onPick = function(id: string)
				lookKind = id
				redraw()
			end,
		})
	end,
	tile = function(parent, entry, props)
		props.cosmeticId = entry.key
		local root = Kit.cosmeticTile(parent, props).root
		if entry.state == "ON" then
			Kit.icon(root, "CHECK", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -4, 0, 4),
				Size = UDim2.fromOffset(24, 24),
				ZIndex = 8,
			})
		end
		return root
	end,
	detail = function(parent, entry)
		local def = Cosmetics.byId[entry.key]
		local unitId, skin = Lead.get()
		CosmeticView.new(parent, {
			cosmeticId = entry.key,
			unitId = unitId,
			skin = skin,
			scale = 1,
			Size = UDim2.fromOffset(Bag.WIDE, 190),
		})
		local unit = if def.unitId then Units.byId[def.unitId] else nil
		words(
			parent,
			194,
			def.name,
			if unit then `Skin for {unit.name}` else (Kit.KIND_NAME :: any)[def.kind],
			def.text,
			72
		)
		if entry.state == "NONE" then
			Kit.body(parent, `Get {if unit then unit.name else "the unit"} to wear it.`, {
				Name = "NoUnit",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 44),
				TextColor3 = Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
			return
		end
		local on = entry.state == "ON"
		action(
			parent,
			1,
			if on then "TakeOff" else "PutOn",
			if on then "TAKE OFF" else "PUT ON",
			if on then "secondary" else "primary",
			function(button)
				Equip.set(button, { entry.key }, not on)
			end
		)
	end,
}

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

-- `tab` is gear, items, pets or looks; without it, the one that was open last.
function Inventory.open(tab: string?)
	local list: { Kit.Tab } = {
		{ id = "gear", text = "GEAR", icon = "WEAPON" },
		{ id = "items", text = "ITEMS", icon = "CHEST" },
	}
	if Screens.visible("Pets") then
		table.insert(list, { id = "pets", text = "PETS", icon = "PETS" })
	end
	table.insert(list, { id = "looks", text = "LOOKS", icon = "CROWN" })

	local hasGear = Ftue.unlocked(Store.profile, "GEAR")
	local selected = tab or lastTab or (if hasGear then "gear" else "items")
	if selected == "pets" and not Screens.visible("Pets") then
		selected = "items"
	end
	local window = Kit.window({ title = "BAG", tone = "teal", size = Bag.SIZE })
	local area: Frame? = nil
	local scope = Kit.Scope.new()
	window.scope:add(function()
		scope:clean()
	end)

	local function show(id: string)
		selected, lastTab = id, id
		scope:clean()
		scope = Kit.Scope.new()
		if area then
			area:Destroy()
		end
		local fresh = Kit.group(window.body, { Name = "Tab_" .. id, Size = UDim2.fromScale(1, 1) })
		area = fresh
		if id == "gear" then
			if hasGear then
				Bag.fill(fresh, scope, window.close, {})
			else
				Kit.empty(
					fresh,
					{ icon = "LOCK", title = "NO GEAR YET", text = "Win Stage 1-6 to find your first gear." }
				)
			end
		elseif id == "pets" then
			local shelf = table.clone(PETS)
			shelf.empty = if Screens.canOpen("Pets")
				then { icon = "PETS", title = "NO PETS YET", text = "Win battles, then hatch one in the Pet Den." }
				else { icon = "LOCK", title = "NO PETS YET", text = Screens.lockHint("Pets") }
			drawShelf(fresh, scope, shelf)
		else
			drawShelf(fresh, scope, if id == "items" then ITEMS else LOOKS)
		end
	end

	-- Beside the title, so every tab has the whole window below.
	Kit.tabs(window.body.Parent :: Frame, {
		Name = "BagTabs",
		Position = UDim2.fromOffset(150, 6),
		tabWidth = 160,
		tabs = list,
		selected = selected,
		onSelect = show,
	})
	show(selected)
end

return Inventory
