--!strict
-- What is in a product, as a plain list: an icon and an exact amount for each
-- thing, in this player's own version of it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Text = require("../../App/Text")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Products = require(ReplicatedStorage.Shared.Data.Products)
local Units = require(ReplicatedStorage.Shared.Data.Units)

export type Line = { icon: string, text: string }

local Contents = {}

local ROW = 34

local LOOK_ICON: { [string]: string } = {
	SKIN = "STAR",
	FRAME = "TEAM",
	TITLE = "CROWN",
	AURA = "FIRE",
	TRAIL = "WIND",
	FINISHER_SOUND = "SOUND",
	VICTORY_POSE = "HEART",
}
local LOOK_NAME: { [string]: string } = { SKIN = " skin", TITLE = " nameplate", VICTORY_POSE = " pose" }

function Contents.list(grants: Products.Grants): { Line }
	local out: { Line } = {}
	local function add(icon: string, text: string)
		table.insert(out, { icon = icon, text = text })
	end
	for _, id in Economy.RESOURCES do
		local amount = (grants.resources or {} :: { [string]: number })[id]
		if amount then
			add(id, `{Text.number(amount)} {Text.resource(id)}`)
		end
	end
	if grants.helperWins then
		add("XP", `Double XP for {grants.helperWins} wins`)
	end
	if grants.revives then
		add("HEART", Text.plural(grants.revives, "Wave Revive"))
	end
	for _, skuId in if grants.perks and #grants.perks > 1 then grants.perks else {} do -- a pass is itself
		add(Products.byId[skuId].icon, `{Products.byId[skuId].name} pass`)
	end
	for _, unitId in grants.units or {} do
		add("TEAM", Units.byId[unitId].name)
	end
	for _, id in grants.cosmetics or {} do
		local def = Cosmetics.byId[id]
		add(LOOK_ICON[def.kind], def.name .. (LOOK_NAME[def.kind] or ""))
	end
	return out
end

-- "500 Paid Gems, 1,000 Gems and 2,000 Training XP" for a sentence.
function Contents.words(resources: { [string]: number }): string
	local parts: { string } = {}
	for _, line in Contents.list({ resources = resources }) do
		table.insert(parts, line.text)
	end
	local last = table.remove(parts)
	return if #parts > 0 then `{table.concat(parts, ", ")} and {last}` else last or ""
end

-- Draws the list in two columns and returns how tall it is.
function Contents.draw(parent: Instance, lines: { Line }, y: number, width: number): number
	local columns = if #lines > 1 then 2 else 1
	local wide = width / columns
	for i, line in lines do
		local column, row = (i - 1) % columns, (i - 1) // columns
		local cell = Kit.group(parent, {
			Name = "Part" .. i,
			Position = UDim2.fromOffset(column * wide, y + row * ROW),
			Size = UDim2.fromOffset(wide - 6, ROW),
		})
		Kit.icon(cell, line.icon, { Position = UDim2.fromOffset(2, 1) })
		Kit.body(cell, line.text, {
			Name = "PartName",
			Position = UDim2.fromOffset(40, 0),
			Size = UDim2.new(1, -40, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	return math.ceil(#lines / columns) * ROW
end

return Contents
