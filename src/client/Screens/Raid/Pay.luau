--!strict
-- What a raid can pay the player, as small icons with numbers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Pets = require(ReplicatedStorage.Shared.Data.Pets)
local Raid = require(ReplicatedStorage.Shared.Meta.Domains.Raid)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)

local Theme = Kit.Theme

local Pay = {}

-- The most this raid can pay today: a win as a Raid Hero.
function Pay.best(boss: Raids.BossDef, difficulty: Raids.DifficultyDef): Raid.Payout
	return Raid.payout(Store.profile, Store.ctx(), boss, difficulty, Raids.TIERS[1], true)
end

-- What comes on top of the numbers: { icon, text } for each.
function Pay.extras(payout: Raid.Payout): { { icon: string, text: string } }
	local out = {}
	for _, item in payout.total.gear or {} do
		local def = Gear.byId[item.defId]
		-- A set's name is enough beside its better kind: the cards are narrow.
		local set, quality = if def.set then Gear.sets[def.set].name else "gear", Gear.QUALITY[def.quality].name
		table.insert(
			out,
			{ icon = def.slot, text = if def.set and def.quality == "MASTERWORK" then set else `{quality} {set}` }
		)
	end
	for _, petId in if Store.flag("PETS") then payout.total.pets or {} else {} do
		table.insert(out, { icon = "PETS", text = Pets.byId[petId].name })
	end
	for _, id in payout.total.cosmetics or {} do
		if not Store.profile.cosmetics[id] then
			table.insert(
				out,
				{ icon = "CROWN", text = if string.find(id, "^frame") then "A new frame" else "A new title" }
			)
		end
	end
	return out
end

-- The resources of a payout from left to right, `pitch` apart.
function Pay.row(parent: Instance, payout: Raid.Payout, x: number, y: number, pitch: number, columns: number?)
	local index = 0
	for _, entry in Kit.rewardEntries({ resources = payout.total.resources }) do
		local column = if columns then index % columns else index
		local spot = Kit.group(parent, {
			Name = "Pays" .. entry.id,
			Position = UDim2.fromOffset(x + column * pitch, y + (if columns then index // columns * 28 else 0)),
			Size = UDim2.fromOffset(pitch, 26),
			ZIndex = 3,
		})
		Kit.icon(spot, entry.id, { Position = UDim2.fromOffset(0, 1), Size = UDim2.fromOffset(24, 24) })
		Kit.heading(spot, Text.number(entry.amount), {
			Name = "Amount",
			Position = UDim2.fromOffset(28, 4),
			Size = UDim2.new(1, -30, 0, 18),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		index += 1
	end
end

return Pay
