--!strict
-- Every cosmetic. Looks only: a cosmetic never changes a battle. Shop.luau
-- holds what is sold, Earned.luau what is won by playing.

local Earned = require("@self/Earned")
local Shop = require("@self/Shop")
local Types = require("../Meta/Types")

export type Tier = "RECOLOR" | "EDITION" | "SHOWPIECE"

-- Palette shift for a skin. Unit art is palette-based, so a recolor needs no
-- new sprites.
export type Recolor = {
	hue: number, -- degrees to turn, -180..180
	saturation: number, -- multiplier
	value: number, -- multiplier
	keepSkin: boolean, -- leave skin tones alone
}

export type CosmeticDef = {
	id: string, -- never reuse or rename; saved in profiles
	kind: Types.CosmeticKind,
	name: string,
	text: string, -- one plain sentence about what it looks or sounds like
	tier: Tier?, -- skins
	unitId: string?, -- skins
	recolor: Recolor?, -- skins
	color: Color3Like?, -- frames, titles, auras, trails
	color2: Color3Like?,
	sound: string?, -- FINISHER_SOUND: key in the client's SoundIds
	source: string, -- where it comes from, in the player's words
}

-- Plain numbers, 0-255: Data/ also loads outside Roblox.
export type Color3Like = { number }

local byId: { [string]: CosmeticDef } = {}
local order: { string } = {}
for _, list in { Shop, Earned } :: { { any } } do
	for _, def in list do
		assert(byId[def.id] == nil, `duplicate cosmetic id {def.id}`)
		byId[def.id] = def
		table.insert(order, def.id)
	end
end

return table.freeze({ byId = table.freeze(byId), order = table.freeze(order) })
