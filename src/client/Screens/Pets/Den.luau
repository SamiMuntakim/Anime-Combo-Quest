--!strict
-- The Pet Den: three pets a week wait in their nests. Won battles leave tracks,
-- and enough of them hatch the one you pick.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Hatch = require("./Hatch")
local Kit = require("../../UI")
local PetText = require("../../Battle/PetText")
local Room = require("./Room")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Data = require(ReplicatedStorage.Shared.Data.Pets)
local Ledger = require(ReplicatedStorage.Shared.Meta.Ledger)
local Pets = require(ReplicatedStorage.Shared.Meta.Domains.Pets)

local Theme = Kit.Theme

local Den = {}

local CARD = Vector2.new(296, 312)

local function drawTop(parent: Instance, view: Pets.DenView)
	local top = Kit.panel(parent, {
		Name = "Tracks",
		Position = UDim2.fromOffset(24, 56),
		Size = UDim2.fromOffset(912, 58),
	})
	Kit.icon(top, "PETS", { Position = UDim2.fromOffset(12, 5), Size = UDim2.fromOffset(48, 48) })
	Kit.heading(top, Text.plural(view.tracks, "TRACK", "TRACKS"), {
		Name = "Count",
		Position = UDim2.fromOffset(68, 0),
		Size = UDim2.fromOffset(180, 58),
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.body(top, "Every battle you win leaves a track. You keep them for as long as you like.", {
		Name = "How",
		Position = UDim2.fromOffset(256, 0),
		Size = UDim2.fromOffset(344, 58),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.countdown(top, {
		Name = "NextWeek",
		Position = UDim2.fromOffset(612, 6),
		Size = UDim2.fromOffset(172, 46),
		endsAt = view.endsAt,
		now = Store.now,
		prefix = "New pets in ",
		doneText = "New pets are here!",
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextWrapped = true,
	})
	for i, petId in view.next do
		Kit.petFace(top, petId, {
			Name = "Next" .. i,
			Position = UDim2.fromOffset(796 + (i - 1) * 36, 13),
		})
	end
end

local function drawOffer(parent: Instance, index: number, view: Pets.DenView, offer: Pets.Offer)
	local p = Store.profile
	local def = Data.byId[offer.petId]
	local tone = Theme.tone(def.rarity)
	local full = Ledger.petCount(p) >= Ledger.petCapacity(Store.ctx())
	local card = Kit.panel(parent, {
		Name = "Offer_" .. offer.petId,
		edge = tone.light,
		Position = UDim2.fromOffset(24 + (index - 1) * (CARD.X + 12), 124),
		Size = UDim2.fromOffset(CARD.X, CARD.Y + 32),
	})
	Kit.plate(card, {
		Name = "PetName",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		text = string.upper(def.name),
		tone = def.rarity,
		width = CARD.X - 28,
		height = 36,
	})
	Room.nest(card, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 142) })
	local waiting = not offer.taken
	Kit.pet(card, {
		petId = offer.petId,
		scale = 1.5,
		shadow = false,
		still = not waiting,
		Position = UDim2.new(0.5, 0, 0, 166),
		ZIndex = 2,
	})
	if not p.pets.found[offer.petId] then
		Kit.pill(card, { Name = "New", text = "NEW", tone = "pink", Position = UDim2.fromOffset(16, 52) })
	end
	Kit.heading(card, table.concat(PetText.team(offer.petId, 1), "   "), {
		Name = "Bonus",
		Position = UDim2.fromOffset(14, 200),
		Size = UDim2.new(1, -28, 0, 20),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOOD,
		fit = true,
	})
	Kit.explained(card, PetText.start(offer.petId, 1), {
		Name = "Start",
		Position = UDim2.fromOffset(14, 220),
		Size = UDim2.new(1, -28, 0, 40),
		TextSize = Theme.NOTE,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if offer.taken then
		local done = Kit.panel(card, {
			Name = "Taken",
			tone = "green",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -14),
			Size = UDim2.fromOffset(CARD.X - 28, 54),
		})
		Kit.icon(done, "CHECK", { Position = UDim2.fromOffset(16, 11) })
		Kit.heading(done, "HATCHED!", {
			Position = UDim2.fromOffset(54, 0),
			Size = UDim2.new(1, -70, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		return
	end
	if offer.ready then
		Kit.button(card, {
			Name = "Hatch",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.fromOffset(CARD.X - 28, 62),
			kind = "primary",
			text = "HATCH",
			note = if full then "Your pet home is full" else `Uses {offer.cost} tracks`,
			ready = not full,
			onPress = function(button)
				local result = Act.run(button, "Pets.hatch", { petId = offer.petId })
				if result.ok then
					local pet = result.data.granted.pets[1]
					Hatch.show(pet.id, pet.new)
				end
			end,
		})
		return
	end
	Kit.bar(card, {
		Name = "Progress",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -38),
		Size = UDim2.fromOffset(CARD.X - 28, 28),
		value = view.tracks,
		max = offer.cost,
		text = `{Text.number(view.tracks)} / {offer.cost} TRACKS`,
	})
	Kit.body(card, `{offer.cost - view.tracks} more to hatch it`, {
		Name = "More",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -28, 0, 22),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
end

function Den.draw(parent: Instance)
	local view = Pets.den(Store.profile, Store.ctx())
	drawTop(parent, view)
	for i, offer in view.offers do
		drawOffer(parent, i, view, offer)
	end
end

return Den
