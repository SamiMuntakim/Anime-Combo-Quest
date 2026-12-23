--!strict
-- What a world's file in this folder holds, and the spots its staging uses.

export type Borrowed = {
	sheet: string, -- the mob in SpriteData whose art it wears
	hue: number, -- degrees to turn
	saturation: number,
	value: number,
	keepSkin: boolean?, -- default true: faces keep their colour
}

type Rgb = { number }

export type Look = {
	standIns: { [string]: Borrowed }, -- by mob id, until the mob has its own art
	-- By move id (Battle/MoveStaging). Only what differs: a move without an entry is
	-- staged like the same move of the art's owner.
	staging: { [string]: any },
	-- By mob id: the colours of its effects, instead of its element's. `dark` is for shadows
	-- and black fire.
	styles: { [string]: { main: Rgb, dark: Rgb } }?,
	tips: { [string]: string }, -- by stage id: shown until the stage is won once
}

local Look = {}

-- Canvas pixels from a unit's feet; up is below zero. The content tests read these files
-- in plain Lune, where Vector2 is missing and nobody looks at the spot.
function Look.at(x: number, y: number): any
	return if Vector2 then Vector2.new(x, y) else { X = x, Y = y }
end

Look.CHEST = Look.at(0, -52)
Look.HEAD = Look.at(0, -66)

return Look
