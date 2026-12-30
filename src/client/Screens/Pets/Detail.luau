--!strict
-- The chosen pet in its room: who it is, what it does and what to do with it.
-- For one that isn't found yet: its outline, and where to get it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Fuse = require("./Fuse")
local Kit = require("../../UI")
local PetText = require("../../Battle/PetText")
local Room = require("./Room")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")
local Ways = require("./Ways")

local Data = require(ReplicatedStorage.Shared.Data.Pets)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Pets = require(ReplicatedStorage.Shared.Meta.Domains.Pets)

local Theme = Kit.Theme

local Detail = {}

local WIDE = Room.SIZE.X

local function drawName(parent: Instance, petId: string)
	local def = Data.byId[petId]
	Kit.plate(parent, {
		Name = "PetName",
		Position = UDim2.fromOffset(6, 202),
		text = string.upper(def.name),
		tone = def.rarity,
		width = 270,
		height = 36,
	})
	Kit.body(parent, def.text, {
		Name = "PetText",
		Position = UDim2.fromOffset(12, 238),
		Size = UDim2.fromOffset(WIDE - 12, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		fit = true,
	})
end

-- One of its two effects: what it is called, and what it does.
local function effect(parent: Instance, y: number, height: number, icon: string, name: string, text: string)
	local row = Kit.panel(parent, {
		Name = "Effect_" .. icon,
		tone = "raised",
		Position = UDim2.fromOffset(6, y),
		Size = UDim2.fromOffset(WIDE, height),
	})
	Kit.icon(row, icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0) })
	Kit.heading(row, name, {
		Name = "Title",
		Position = UDim2.fromOffset(54, 5),
		Size = UDim2.new(1, -66, 0, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.explained(row, text, {
		Name = "Text",
		Position = UDim2.fromOffset(54, 23),
		Size = UDim2.new(1, -66, 1, -28),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
end

local function drawOwned(parent: Instance, uid: string)
	local p = Store.profile
	local pet = p.pets.owned[uid]
	local petId = pet.petId
	local def = Data.byId[petId]
	local helping = p.pets.active == uid
	local room, figure = Room.new(parent, petId, false)
	room.Position = UDim2.fromOffset(6, 6)
	drawName(parent, petId)
	Kit.iconButton(room, "HEART", {
		Name = "Favorite",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(44, 44),
		ZIndex = 3,
		kind = if pet.favorite then "primary" else "quiet",
		onPress = function(button)
			Act.run(button, "Pets.favorite", { uid = uid, on = not pet.favorite })
		end,
	})
	local need = Economy.PET_HEARTS[pet.level]
	Kit.bar(parent, {
		Name = "Hearts",
		Position = UDim2.fromOffset(286, 205),
		Size = UDim2.fromOffset(196, 28),
		tone = "pink",
		value = if need then pet.hearts else 1,
		max = need or 1,
		text = if need then `LV {pet.level}   {pet.hearts}/{need} HEARTS` else `LV {pet.level}   FULLY GROWN`,
	})
	if figure then
		-- Tap it to make it hop.
		local tap = Instance.new("TextButton")
		tap.Name = "Cuddle"
		tap.AnchorPoint = Vector2.new(0.5, 1)
		tap.BackgroundTransparency = 1
		tap.Position = UDim2.fromOffset(240, 176)
		tap.Selectable = false
		tap.Size = UDim2.fromOffset(120, 120)
		tap.Text = ""
		tap.ZIndex = 3
		tap.Parent = room
		tap.Activated:Connect(function()
			figure:hop()
			Kit.Sound.play("tap", 1.4)
		end)
	end

	effect(parent, 260, 44, "TEAM", "WHOLE TEAM, ALL BATTLE", table.concat(PetText.team(petId, pet.level), ",  "))
	effect(
		parent,
		308,
		50,
		"BOLT",
		`{string.upper(def.start.name)}, {PetText.moment(petId)}`,
		PetText.start(petId, pet.level)
	)

	Kit.button(parent, {
		Name = "Help",
		Position = UDim2.fromOffset(6, 362),
		Size = UDim2.fromOffset(226, 48),
		kind = "primary",
		enabled = not helping,
		text = if helping then "HELPING!" else "HELP MY TEAM",
		onPress = function(button)
			local options: Act.Options = { good = `{def.name} is helping your team!` }
			if Act.run(button, "Pets.equip", { uid = uid }, options).ok and figure then
				figure:hop()
			end
		end,
	})
	Kit.button(parent, {
		Name = "Grow",
		Position = UDim2.fromOffset(238, 362),
		Size = UDim2.fromOffset(120, 48),
		kind = "secondary",
		enabled = need ~= nil,
		text = "GROW",
		onPress = function()
			Fuse.open(uid)
		end,
	})
	if helping then
		Kit.button(parent, {
			Name = "Rest",
			Position = UDim2.fromOffset(364, 362),
			Size = UDim2.fromOffset(122, 48),
			kind = "quiet",
			text = "REST",
			onPress = function(button)
				Act.run(button, "Pets.unequip")
			end,
		})
		return
	end
	local stays = pet.favorite or pet.level > 1 or pet.hearts > 0
	Kit.button(parent, {
		Name = "Release",
		Position = UDim2.fromOffset(364, 362),
		Size = UDim2.fromOffset(122, 48),
		kind = "quiet",
		text = "RELEASE",
		textSize = Theme.SMALL,
		enabled = not stays,
		onDenied = function()
			Kit.toast(Text.error(if pet.favorite then "PET_FAVORITE" else "PET_GROWN"), "info")
		end,
		onPress = function(button)
			local gold = Pets.releaseGold(petId)
			local sure = Kit.confirm({
				title = "SAY GOODBYE?",
				text = `{def.name} goes back to the wild. You get {Text.number(gold)} Gold. You could also use it to help another pet grow.`,
				yes = "RELEASE",
				danger = true,
				icon = "GOLD",
			})
			if sure then
				Act.run(button, "Pets.release", { uids = { uid } }, { good = `+{Text.number(gold)} Gold` })
			end
		end,
	})
end

local function drawMissing(parent: Instance, petId: string, openDen: () -> ())
	local room = Room.new(parent, petId, true)
	room.Position = UDim2.fromOffset(6, 6)
	drawName(parent, petId)
	Kit.heading(parent, "HOW TO FIND IT", {
		Name = "HowTitle",
		Position = UDim2.fromOffset(12, 260),
		Size = UDim2.fromOffset(WIDE - 12, 20),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local ways = Ways.of(petId)
	local shown = math.min(#ways, 3)
	for i, way in table.move(ways, 1, shown, 1, {} :: { Ways.Way }) do
		local row = Kit.panel(parent, {
			Name = "Way" .. i,
			tone = "raised",
			Position = UDim2.fromOffset(6, 281 + (i - 1) * 44),
			Size = UDim2.fromOffset(WIDE, 40),
		})
		Kit.icon(row, way.icon, { Position = UDim2.fromOffset(12, 4) })
		Kit.body(row, way.text, {
			Name = "Text",
			Position = UDim2.fromOffset(54, 0),
			Size = UDim2.new(1, -150, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		if Ways.canGo(way) then
			Kit.button(row, {
				Name = "Go",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(80, 40),
				kind = if i == 1 then "primary" else "quiet",
				text = "GO",
				textSize = Theme.SMALL,
				onPress = function()
					if way.screen then
						Router.open(way.screen, way.params)
					else
						openDen()
					end
				end,
			})
		end
	end
	if shown < 3 then
		effect(parent, 369, 42, "TEAM", "IT GIVES THE WHOLE TEAM", table.concat(PetText.team(petId, 1), ",  "))
	end
end

-- `uid` for one the player has, otherwise `petId`.
function Detail.draw(parent: Instance, uid: string?, petId: string?, openDen: () -> ())
	if uid then
		drawOwned(parent, uid)
	elseif petId then
		drawMissing(parent, petId, openDen)
	end
end

return Detail
