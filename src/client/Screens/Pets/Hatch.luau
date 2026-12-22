--!strict
-- A new pet hatches: the egg wobbles, cracks, and out it hops.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local PetText = require("../../Battle/PetText")
local Room = require("./Room")
local Store = require("../../App/Store")

local Data = require(ReplicatedStorage.Shared.Data.Pets)

local Theme = Kit.Theme

local Hatch = {}

local WOBBLE, CRACK, OUT = 0.35, 1.1, 1.45 -- when each part starts

-- The newest pet of this kind.
local function newest(petId: string): string?
	local found, at = nil, -1
	for uid, pet in Store.profile.pets.owned do
		if pet.petId == petId and pet.createdAt >= at and pet.level == 1 then
			found, at = uid, pet.createdAt
		end
	end
	return found
end

function Hatch.show(petId: string, new: boolean)
	local def = Data.byId[petId]
	local window = Kit.window({
		title = "SOMETHING IS HATCHING!",
		tone = def.rarity :: any,
		size = Vector2.new(524, 440),
	})
	local body = window.body
	local room = Room.new(body, nil, false)
	room.AnchorPoint = Vector2.new(0.5, 0)
	room.Position = UDim2.fromScale(0.5, 0)
	local egg, setEgg = Room.egg(room, { Position = UDim2.fromOffset(240, 170), ZIndex = 2 })

	local function meet()
		egg:Destroy()
		local pet = Kit.pet(room, {
			petId = petId,
			scale = 2,
			Position = UDim2.fromOffset(240, 170),
			ZIndex = 3,
		})
		pet:hop()
		Kit.Sound.reward()
		local words = Kit.group(body, {
			Name = "Words",
			Position = UDim2.fromOffset(0, 198),
			Size = UDim2.new(1, 0, 1, -198),
		})
		Kit.heading(words, string.upper(def.name), {
			Name = "PetName",
			Size = UDim2.new(1, 0, 0, 34),
			TextSize = Theme.HEADING,
			TextColor3 = Theme.tone(def.rarity).light,
			fit = true,
		})
		Kit.body(words, if new then def.text else "One more! Use it to help another pet grow.", {
			Name = "PetText",
			Position = UDim2.fromOffset(0, 34),
			Size = UDim2.new(1, 0, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Center,
			fit = true,
		})
		Kit.body(words, `Whole team: {table.concat(PetText.team(petId, 1), ", ")}`, {
			Name = "Bonus",
			Position = UDim2.fromOffset(0, 58),
			Size = UDim2.new(1, 0, 0, 24),
			TextColor3 = Theme.GOOD,
			TextXAlignment = Enum.TextXAlignment.Center,
			fit = true,
		})
		local uid = newest(petId)
		local offer = new and uid ~= nil and Store.profile.pets.active ~= uid
		Kit.button(words, {
			Name = "Close",
			AnchorPoint = Vector2.new(if offer then 0 else 0.5, 1),
			Position = UDim2.fromScale(if offer then 0 else 0.5, 1),
			Size = UDim2.fromOffset(if offer then 200 else 260, 54),
			kind = if offer then "quiet" else "primary",
			text = if offer then "LATER" else "NICE!",
			onPress = window.close,
		})
		if offer then
			Kit.button(words, {
				Name = "Help",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.fromScale(1, 1),
				Size = UDim2.fromOffset(270, 54),
				kind = "primary",
				text = "HELP MY TEAM",
				onPress = function(button)
					local options: Act.Options = { good = `{def.name} is helping your team!` }
					if Act.run(button, "Pets.equip", { uid = uid }, options).ok then
						window.close()
					end
				end,
			})
		end
	end

	if Kit.Motion.reduced then
		meet()
		return
	end
	local cracked, out = false, false
	local stop: () -> ()
	stop = Kit.Motion.loop(egg, function(t)
		if t >= OUT and not out then
			out = true
			task.defer(function()
				stop()
				if not window.closed then
					meet()
				end
			end)
		elseif t >= CRACK then
			if not cracked then
				cracked = true
				Kit.Sound.play("crit")
			end
			setEgg(3)
		elseif t >= WOBBLE then
			setEgg(if math.floor(t / 0.11) % 2 == 0 then 1 else 2)
		end
	end)
end

return Hatch
