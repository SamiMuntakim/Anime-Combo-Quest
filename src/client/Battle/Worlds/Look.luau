--!strict
-- What a world's file in this folder holds.

export type Borrowed = {
	sheet: string, -- the mob in SpriteData whose art it wears
	hue: number, -- degrees to turn
	saturation: number,
	value: number,
	keepSkin: boolean?, -- default true: faces keep their colour
}

export type Look = {
	standIns: { [string]: Borrowed }, -- by mob id, until the mob has its own art
	staging: { [string]: any }, -- by move id (Battle/MoveStaging)
	tips: { [string]: string }, -- by stage id: shown until the stage is won once
}

return nil
