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

local function entries(): { Entry }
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
	return out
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
			list = entries()
			local here = false
			for _, entry in list do
				here = here or chosen(entry)
			end
			if not here then
				params.uid, params.petId = list[1].uid, list[1].petId
			end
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
