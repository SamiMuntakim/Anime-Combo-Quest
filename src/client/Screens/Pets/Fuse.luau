--!strict
-- Growing a pet: tap the spares to give it, and see what comes out before you
-- pay. It always works.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local EarnGuide = require("../../App/EarnGuide")
local Kit = require("../../UI")
local PetText = require("../../Battle/PetText")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Data = require(ReplicatedStorage.Shared.Data.Pets)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Pets = require(ReplicatedStorage.Shared.Meta.Domains.Pets)

local Theme = Kit.Theme

local Fuse = {}

local SIZE = Vector2.new(860, 456)
local LEFT = 508 -- the grid's width

local function drawResult(parent: Instance, uid: string, uids: { string }, done: () -> ())
	local p = Store.profile
	local pet = p.pets.owned[uid]
	local def = Data.byId[pet.petId]
	local fusion = Pets.fusion(p, uid, uids)
	if not fusion then
		return -- the pet has just gone; the window is closing
	end
	local picked, grows = #uids > 0, fusion.level > pet.level

	local card = Kit.panel(parent, { Name = "Result", tone = "raised", Size = UDim2.new(1, 0, 0, 262) })
	Kit.pet(card, { petId = pet.petId, scale = 1.5, Position = UDim2.fromOffset(66, 112) })
	Kit.heading(card, def.name, {
		Name = "PetName",
		Position = UDim2.fromOffset(128, 14),
		Size = UDim2.new(1, -138, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.tone(def.rarity).light,
		fit = true,
	})
	Kit.heading(card, if grows then `Lv{pet.level} > Lv{fusion.level}` else `Lv{pet.level}`, {
		Name = "Level",
		Position = UDim2.fromOffset(128, 42),
		Size = UDim2.new(1, -138, 0, 30),
		TextSize = Theme.HEADING,
		TextColor3 = if grows then Theme.GOOD else Theme.TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local need = Economy.PET_HEARTS[fusion.level]
	Kit.bar(card, {
		Name = "Hearts",
		Position = UDim2.fromOffset(128, 80),
		Size = UDim2.new(1, -142, 0, 24),
		tone = "pink",
		value = if need then fusion.hearts else 1,
		max = need or 1,
		text = if need then `{fusion.hearts} / {need} HEARTS` else "FULLY GROWN",
	})
	local now, after = PetText.team(pet.petId, pet.level), PetText.team(pet.petId, fusion.level)
	for i, line in now do
		Kit.heading(card, if grows then `{line} > {string.match(after[i], "%+.+$")}` else line, {
			Name = "Bonus" .. i,
			Position = UDim2.fromOffset(16, 126 + (i - 1) * 24),
			Size = UDim2.new(1, -32, 0, 22),
			TextSize = Theme.SMALL,
			TextColor3 = if grows then Theme.GOOD else Theme.TEXT,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
	end
	Kit.explained(card, `{def.start.name}: {PetText.start(pet.petId, fusion.level)}`, {
		Name = "Start",
		Position = UDim2.fromOffset(16, 178),
		Size = UDim2.new(1, -32, 0, 72),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})

	local short = p.wallet.GOLD < fusion.gold
	local price = Kit.group(parent, {
		Name = "Price",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -66),
		Size = UDim2.new(1, 0, 0, 34),
		Visible = picked,
	})
	Kit.icon(price, "GOLD", { Position = UDim2.fromOffset(4, 1) })
	Kit.heading(price, Text.number(fusion.gold), {
		Name = "Gold",
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -44, 1, 0),
		TextColor3 = if short then Theme.BAD else Theme.TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.button(parent, {
		Name = "Fuse",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 60),
		kind = if short then "secondary" else "primary",
		enabled = picked,
		text = if not picked
			then "TAP SOME PETS"
			elseif short then "GET MORE GOLD"
			else `FUSE {Text.plural(#uids, "PET", "PETS")}`,
		note = if picked and not short then "Always works" else nil,
		onPress = function(button)
			if short then
				EarnGuide.open("GOLD")
				return
			end
			local result = Act.run(button, "Pets.fuse", { uid = uid, uids = uids })
			if result.ok then
				Kit.Sound.play(if grows then "levelup" else "upgrade")
				Kit.toast(
					if grows then `{def.name} grew to level {result.data.level}!` else `{def.name} loved that!`,
					"good"
				)
				done()
			end
		end,
	})
end

function Fuse.open(uid: string)
	local def = Data.byId[Store.profile.pets.owned[uid].petId]
	local window = Kit.window({ title = `GROW {string.upper(def.name)}`, tone = "pink", size = SIZE })
	local picked: { string } = {}
	local left = Kit.group(window.body, { Name = "Spares", Size = UDim2.new(0, LEFT, 1, 0) })
	local right = Kit.group(window.body, {
		Name = "Right",
		Position = UDim2.fromOffset(LEFT + 14, 0),
		Size = UDim2.new(1, -LEFT - 14, 1, 0),
	})
	local grid: Kit.Grid? = nil
	local draw: () -> ()

	local function toggle(spare: string)
		local at = table.find(picked, spare)
		if at then
			table.remove(picked, at)
		else
			local with = table.clone(picked)
			table.insert(with, spare)
			local _, err = Pets.fusion(Store.profile, uid, with)
			if err == "MAX_LEVEL" then
				Kit.toast("That's enough to reach the top level!", "info")
				return
			end
			picked = with
		end
		draw()
	end

	function draw()
		local p = Store.profile
		local pet = p.pets.owned[uid]
		if not pet or pet.level >= Data.MAX_LEVEL then
			window.close()
			return
		end
		-- The plainest first: those are the ones to spare.
		local spares: { string } = {}
		local list = Pets.list(p)
		for i = #list, 1, -1 do
			if list[i] ~= uid and not Pets.keeps(p, list[i]) then
				table.insert(spares, list[i])
			end
		end
		for i = #picked, 1, -1 do
			if not table.find(spares, picked[i]) then
				table.remove(picked, i)
			end
		end
		right:ClearAllChildren()
		drawResult(right, uid, picked, function()
			picked = {}
			draw()
		end)
		if grid and #spares > 0 then
			grid.set(spares, true)
			return
		end
		left:ClearAllChildren()
		grid = nil
		if #spares == 0 then
			Kit.empty(left, {
				icon = "PETS",
				title = "NO SPARE PETS",
				text = "Give this pet others you don't need, and it grows. The Pet Den always has more!",
			})
			return
		end
		Kit.body(left, "Tap the pets to give away. The same kind counts double!", {
			Name = "How",
			Size = UDim2.new(1, 0, 0, 26),
			fit = true,
		})
		grid = Kit.grid(left, {
			Name = "Grid",
			Position = UDim2.fromOffset(0, 32),
			Size = UDim2.new(1, 0, 1, -32),
			cell = Kit.TILE_SIZE,
			gap = 5,
			columns = 5,
			items = spares,
			render = function(parent: Instance, spare: string)
				local other = Store.profile.pets.owned[spare]
				local on = table.find(picked, spare) ~= nil
				return Kit.petTile(parent, {
					Name = "Spare_" .. spare,
					petId = other.petId,
					level = other.level,
					hearts = Pets.worth(other, Store.profile.pets.owned[uid].petId),
					selected = on,
					done = on,
					onPress = function()
						toggle(spare)
					end,
				}).root
			end,
		})
	end
	draw()
	window.scope:add(Store.on({ "pets", "wallet" }, draw))
end

return Fuse
