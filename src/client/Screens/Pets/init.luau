--!strict
-- Pets: everyone who lives with you, the ones still out there, and the Den
-- where new ones hatch.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Den = require("@self/Den")
local Detail = require("@self/Detail")
local Kit = require("../UI")
local Ready = require("../App/Ready")
local Screens = require("../Screens")
local ShopLink = require("../App/ShopLink")
local Store = require("../App/Store")

local Data = require(ReplicatedStorage.Shared.Data.Pets)
local Ledger = require(ReplicatedStorage.Shared.Meta.Ledger)
local Pets = require(ReplicatedStorage.Shared.Meta.Domains.Pets)

local Theme = Kit.Theme

-- A tile: a pet the player has, or a kind they haven't found.
type Entry = { uid: string?, petId: string }

local SHOW = {
	{ id = "ALL", text = "ALL" },
	{ id = "MINE", text = "MINE" },
	{ id = "MISSING", text = "NOT FOUND" },
	{ id = "FAVORITE", text = "HEARTS" },
}
local SORT = {
	{ id = "NEW", text = "RAREST" },
	{ id = "LEVEL", text = "LEVEL" },
	{ id = "HP", text = "HELPS HP" },
	{ id = "ATK", text = "HELPS ATK" },
	{ id = "DEF", text = "HELPS DEF" },
	{ id = "CRIT", text = "HELPS CRIT" },
	{ id = "HEAL", text = "HELPS HEALS" },
}
local HELPS: { [string]: Data.TeamStat } = { HP = "hp", ATK = "atk", DEF = "def", CRIT = "critRate", HEAL = "healing" }

local function entries(show: string, sort: string): { Entry }
	local p, out, have = Store.profile, {}, {}
	for _, uid in Pets.list(p) do
		local petId = p.pets.owned[uid].petId
		have[petId] = true
		table.insert(out, { uid = uid, petId = petId })
	end
	for _, petId in Data.order do
		if not have[petId] then
			table.insert(out, { petId = petId })
		end
	end
	local place: { [Entry]: number }, list = {}, {}
	for i, entry in out do
		local pet = if entry.uid then p.pets.owned[entry.uid] else nil
		local shown = show == "ALL"
			or (show == "MINE" and pet ~= nil)
			or (show == "MISSING" and pet == nil)
			or (show == "FAVORITE" and pet ~= nil and pet.favorite)
		if shown then
			place[entry] = i
			table.insert(list, entry)
		end
	end
	local stat = HELPS[sort]
	if sort == "NEW" then
		return list
	end
	local function worth(entry: Entry): number
		local pet = if entry.uid then p.pets.owned[entry.uid] else nil
		if stat then
			return Data.byId[entry.petId].team[stat] or 0
		end
		return if pet then pet.level else 0
	end
	table.sort(list, function(a, b)
		-- The player's own first; a pet that isn't here helps with nothing yet.
		if (a.uid == nil) ~= (b.uid == nil) then
			return b.uid == nil
		end
		local x, y = worth(a), worth(b)
		return if x == y then place[a] < place[b] else x > y
	end)
	return list
end

return {
	title = "PETS",
	tone = "pink",
	backdrop = "STUDY",
	wallet = { "GOLD" },
	build = function(ctx: Screens.Ctx): Screens.Built
		local params = ctx.params
		local root = Kit.group(nil :: any, { Name = "Pets", Size = UDim2.fromScale(1, 1) })
		local home = Kit.group(root, { Name = "Home", Size = UDim2.fromScale(1, 1) })
		local den = Kit.group(root, { Name = "Den", Size = UDim2.fromScale(1, 1) })
		local top = Kit.group(home, {
			Name = "Top",
			Position = UDim2.fromOffset(24, 56),
			Size = UDim2.fromOffset(400, 44),
		})
		local card = Kit.panel(home, {
			Name = "Card",
			Position = UDim2.fromOffset(444, 54),
			Size = UDim2.fromOffset(492, 414),
		})
		local detail = Kit.group(card, { Name = "Detail", Size = UDim2.fromScale(1, 1) })
		local list: { Entry } = {}
		local draw: () -> ()

		local function chosen(entry: Entry): boolean
			return if params.uid then entry.uid == params.uid else entry.uid == nil and entry.petId == params.petId
		end
		local grid = Kit.grid(home, {
			Name = "Pets",
			Position = UDim2.fromOffset(24, 104),
			Size = UDim2.fromOffset(412, 364),
			cell = Kit.TILE_SIZE,
			gap = 8,
			columns = 4,
			render = function(parent: Instance, entry: Entry)
				local p = Store.profile
				local pet = if entry.uid then p.pets.owned[entry.uid] else nil
				return Kit.petTile(parent, {
					Name = "Pet_" .. entry.petId,
					petId = entry.petId,
					level = if pet then pet.level else nil,
					helping = entry.uid ~= nil and entry.uid == p.pets.active,
					favorite = pet and pet.favorite,
					locked = pet == nil,
					selected = chosen(entry),
					onPress = function()
						params.uid, params.petId = entry.uid, entry.petId
						draw()
					end,
				}).root
			end,
		})

		local tabs = Kit.tabs(root, {
			Name = "Tabs",
			Position = UDim2.fromOffset(24, 4),
			tabs = { { id = "home", text = "MY PETS" }, { id = "den", text = "PET DEN" } },
			selected = params.tab or "home",
			tabWidth = 190,
			onSelect = function(id: string)
				params.tab = id
				draw()
			end,
		})

		local none = Kit.body(home, "No pets here. Tap the gold button to see all of them.", {
			Name = "NoPets",
			Position = UDim2.fromOffset(44, 130),
			Size = UDim2.fromOffset(360, 80),
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		none.Visible = false
		Kit.cycle(home, {
			Name = "Show",
			Position = UDim2.fromOffset(556, 4),
			Size = UDim2.fromOffset(180, 44),
			icon = "FILTER",
			options = SHOW,
			selected = params.show,
			onPick = function(id: string)
				params.show = id
				draw()
				grid.scrollTo(1)
			end,
		})
		Kit.cycle(home, {
			Name = "Sort",
			Position = UDim2.fromOffset(744, 4),
			Size = UDim2.fromOffset(192, 44),
			icon = "SORT",
			options = SORT,
			selected = params.sort,
			onPick = function(id: string)
				params.sort = id
				draw()
				grid.scrollTo(1)
			end,
		})

		local function drawTop()
			top:ClearAllChildren()
			local p = Store.profile
			local count, most = Ledger.petCount(p), Ledger.petCapacity(Store.ctx())
			local found = 0
			for _ in p.pets.found do
				found += 1
			end
			Kit.heading(top, `{found}/{#Data.order} FOUND`, {
				Name = "Found",
				Size = UDim2.fromOffset(180, 44),
				TextColor3 = Theme.GOLD,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local more = ShopLink.can("PASS_PET_BAG")
			Kit.heading(top, `ROOM {count}/{most}`, {
				Name = "Room",
				Position = UDim2.fromOffset(196, 0),
				Size = UDim2.fromOffset(if more then 148 else 200, 44),
				TextSize = Theme.SMALL,
				TextColor3 = if count >= most then Theme.BAD else Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			if more then
				Kit.iconButton(top, "PLUS", {
					Name = "MoreRoom",
					Position = UDim2.fromOffset(354, 0),
					Size = UDim2.fromOffset(44, 44),
					iconSize = 24,
					onPress = function()
						ShopLink.open("PASS_PET_BAG", "pets")
					end,
				})
			end
		end

		local function openDen()
			tabs.select("den")
			params.tab = "den"
			draw()
		end

		function draw()
			local inDen = params.tab == "den"
			home.Visible, den.Visible = not inDen, inDen
			tabs.setReady("den", Ready.check("Pets"))
			den:ClearAllChildren()
			if inDen then
				Den.draw(den)
				return
			end
			list = entries(params.show or "ALL", params.sort or "NEW")
			local here = false
			for _, entry in list do
				here = here or chosen(entry)
			end
			if not here then
				-- (An empty list keeps the card of the last one.)
				local first = list[1] or entries("ALL", "NEW")[1]
				params.uid, params.petId = first.uid, first.petId
			end
			none.Visible = #list == 0
			drawTop()
			grid.set(list, true)
			detail:ClearAllChildren()
			Detail.draw(detail, params.uid, params.petId, openDen)
		end
		ctx.scope:add(Store.watch({ "pets", "wallet", "session" }, draw))
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
