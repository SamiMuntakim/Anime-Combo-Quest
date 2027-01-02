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
	guild = "Lair",
	trial = "Yard",
	dummy = "Yard",
} :: { [string]: string }

-- `world`: the chapter a deep wave is in (Data/WaveCrews.world).
function Arenas.pick(stageId: string, world: number?): string
	if world then
		return Arenas.PLACES[`s{world}`]
	end
	return Arenas.PLACES[string.match(stageId, "^[^-]+") or ""] or Arenas.DEFAULT
end

-- How much colour a place has got: 0 is a drawing in grey, 1 is all of it. Only The Blank
-- Page isn't finished from the start: every stage of the chapter paints more of it.
function Arenas.color(stageId: string): number
	local n = string.match(stageId, "^[sh]10%-(%d+)$")
	return if n then math.min(1, 0.1 + (tonumber(n) :: number - 1) * 0.1) else 1
end

local function drain(colors: { [any]: { number } }, color: number): { [any]: { number } }
	local out = {}
	for key, rgb in colors do
		local grey = rgb[1] * 0.3 + rgb[2] * 0.59 + rgb[3] * 0.11
		out[key] = table.create(3, 0)
		for i = 1, 3 do
			out[key][i] = math.round(grey + (rgb[i] - grey) * color)
		end
	end
	return out
end

-- `color`: see Arenas.color. The palette changes, so it takes no extra image memory.
function Arenas.load(name: string, color: number?): Arena
	local arena: Arena = (require :: any)(
		if name == "Lanterns" then script.Parent.ArenaData else script:FindFirstChild(name)
	)
	if not color or color >= 1 then
		return arena
	end
	arena = table.clone(arena)
	arena.palette = drain(arena.palette, color)
	if arena.drift then
		arena.drift = table.clone(arena.drift)
		arena.drift.colors = drain(arena.drift.colors, color)
	end
	return arena
end

return Arenas
