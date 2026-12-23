--!strict
-- Which backdrop a battle has. Sami's lantern quarter is Battle/ArenaData; the
-- others are the modules in this folder, drawn by tools/ui/draw_arenas.py.
-- Only the one on screen is read and turned into an image (Battle/Stage).

export type Strip = { -- moving parts: the frames after the still picture, one below the other
	x: number,
	y: number,
	width: number,
	height: number, -- of all frames together
	frames: number,
	ms: number,
	pixels: string,
}

export type Drift = { -- small things in the air
	count: number,
	colors: { { number } },
	size: number, -- in art pixels
	length: number?, -- if taller than wide
	fall: number, -- canvas pixels a second; below zero rises
	side: number,
	sway: number, -- canvas pixels
}

export type Arena = {
	width: number,
	height: number,
	floor: number, -- art row where the ground begins
	palette: { [string]: { number } },
	pixels: string,
	strip: Strip?,
	drift: Drift?,
}

local Arenas = {}

Arenas.DEFAULT = "Lanterns"

-- By the first part of the stage id: "s1-05" is "s1", "arena-2" is "arena".
-- "h1" is chapter 1 in Hard Mode. A new chapter is a new line here.
Arenas.PLACES = {
	prologue = "Lanterns",
	event = "Lanterns",
	s1 = "Harbor",
	h1 = "Harbor",
	s2 = "Village",
	h2 = "Village",
	s3 = "PalebellCourt",
	h3 = "PalebellCourt",
	s4 = "MidnightRailway",
	h4 = "MidnightRailway",
	s5 = "CurseboundAcademy",
	h5 = "CurseboundAcademy",
	s6 = "LastRampart",
	h6 = "LastRampart",
	s7 = "CapelineCity",
	h7 = "CapelineCity",
	s8 = "CloudpeakTournament",
	h8 = "CloudpeakTournament",
	s9 = "EclipseKeep",
	h9 = "EclipseKeep",
	s10 = "BlankPage",
	h10 = "BlankPage",
	wave = "Storm",
	arena = "Colosseum",
	raid = "Lair",
	trial = "Yard",
	dummy = "Yard",
} :: { [string]: string }

function Arenas.pick(stageId: string): string
	return Arenas.PLACES[string.match(stageId, "^[^-]+") or ""] or Arenas.DEFAULT
end

function Arenas.load(name: string): Arena
	return (require :: any)(if name == "Lanterns" then script.Parent.ArenaData else script:FindFirstChild(name))
end

return Arenas
