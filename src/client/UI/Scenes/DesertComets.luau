--!strict
-- Desert Comets: dusk over warm dunes, an old gate half under the sand, and a
-- whole flock of comets on its way home.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack

-- Its tail runs up and to the right.
local function comet(canvas: Paint.Canvas, x: number, y: number, size: number, long: number, glow: Color3)
	for i = long, 0, -1 do
		local a = i / long
		local half = math.floor(size * (1 - a) ^ 0.8)
		local color = pack(rgb(255, 250, 224):Lerp(glow, math.min(1, a * 2.2)))
		local cx, cy = x + i, y - i * 2 // 5
		for dy = -half, half do
			if a < 0.35 or Paint.dither(cx, cy + dy, 1.25 - a) then
				Paint.set(canvas, cx, cy + dy, color)
			end
		end
	end
	Brush.disc(canvas, x, y, size + 1, pack(rgb(255, 244, 196)), pack(glow))
	Brush.disc(canvas, x - 1, y, size * 2 // 3, pack(rgb(255, 255, 255)))
end

return function(canvas: Paint.Canvas)
	local horizon = 236
	Brush.sky(
		canvas,
		0,
		horizon,
		{ rgb(24, 18, 72), rgb(74, 40, 122), rgb(168, 66, 128), rgb(244, 124, 92), rgb(255, 200, 112) }
	)
	Brush.stars(canvas, 120, 150, pack(rgb(255, 232, 214)))
	Brush.disc(canvas, 548, 86, 20, pack(rgb(255, 232, 190)))
	Brush.disc(canvas, 558, 80, 18, pack(rgb(62, 34, 112)))
	comet(canvas, 336, 124, 11, 150, rgb(255, 176, 92))
	comet(canvas, 218, 88, 6, 96, rgb(240, 130, 190))
	comet(canvas, 470, 168, 5, 80, rgb(255, 196, 130))
	comet(canvas, 118, 150, 5, 70, rgb(250, 160, 150))
	comet(canvas, 424, 74, 4, 60, rgb(200, 150, 250))
	Brush.disc(canvas, 180, horizon + 4, 42, pack(rgb(255, 238, 160)), pack(rgb(255, 170, 96)))

	-- Table mountains, then dunes with a sharp light side.
	local mesa = pack(rgb(140, 62, 104))
	for _, rock in { { 40, 60, 90 }, { 470, 44, 120 }, { 604, 70, 90 } } do
		Brush.poly(canvas, {
			rock[1] - rock[3] // 2 - 14,
			horizon + 8,
			rock[1] - rock[3] // 2,
			horizon - rock[2],
			rock[1] + rock[3] // 2,
			horizon - rock[2],
			rock[1] + rock[3] // 2 + 16,
			horizon + 8,
		}, mesa)
		Paint.rect(canvas, rock[1] - rock[3] // 2, horizon - rock[2] + 12, rock[3], 3, pack(rgb(170, 78, 108)))
	end
	-- Every dune is a wave with its crest leaning right: a light back and a dark
	-- face that starts at the crest and widens on the way down.
	local function dune(bottom: number, light: Color3, dark: Color3, height: (number) -> number)
		local crest = pack(light:Lerp(rgb(255, 250, 220), 0.5))
		local ripple, front, shade = pack(light:Lerp(dark, 0.6)), pack(light), pack(dark)
		for x = 0, Brush.W - 1 do
			local h = height(x)
			local top = bottom - math.floor(h)
			local falling = height(x + 3) < h
			for y = top, bottom do
				local back = x - (y - top) * 3 // 2 + math.floor(math.sin(y / 6) * 3)
				local face = falling and height(back + 3) < height(back)
				local ridge = math.floor(math.sin(x / 8 + y / 40) * 2)
				local lined = (y - top + ridge) % 9 == 7
				Paint.set(canvas, x, y, if lined then ripple elseif face then shade else front)
			end
			Paint.rect(canvas, x, top, 1, 2, crest)
		end
	end
	Paint.rect(canvas, 0, horizon, Brush.W, 24, pack(rgb(190, 92, 92)))
	dune(290, rgb(238, 146, 92), rgb(190, 92, 92), function(x)
		return 52 + 22 * math.abs(math.sin(x / 92 + 0.4))
	end)

	-- The gate: two pillars, one shorter, and a lintel with a carved comet.
	local stone, lit, dark = pack(rgb(214, 142, 112)), pack(rgb(255, 204, 144)), pack(rgb(134, 70, 92))
	for _, pillar in { { 320, 88 }, { 412, 88 } } do
		Paint.rect(canvas, pillar[1], 270 - pillar[2], 28, pillar[2], stone)
		Paint.rect(canvas, pillar[1], 270 - pillar[2], 6, pillar[2], lit)
		Paint.rect(canvas, pillar[1] + 21, 270 - pillar[2], 7, pillar[2], dark)
		for i = 0, 5 do
			Paint.rect(canvas, pillar[1], 270 - pillar[2] + 13 + i * 14, 28, 1, dark)
		end
	end
	Brush.poly(canvas, { 306, 184, 306, 164, 454, 164, 454, 178, 440, 184 }, stone)
	Paint.rect(canvas, 306, 162, 148, 4, lit)
	Paint.rect(canvas, 306, 182, 130, 2, dark)
	Brush.disc(canvas, 364, 174, 5, lit)
	Paint.rect(canvas, 370, 172, 34, 2, lit)
	Paint.rect(canvas, 370, 176, 24, 1, lit)
	Paint.rect(canvas, 280, 252, 26, 16, stone) -- a fallen block
	Paint.rect(canvas, 280, 252, 26, 3, lit)

	-- A little caravan on the ridge.
	local cloth = { rgb(224, 74, 92), rgb(70, 160, 170), rgb(250, 206, 110) }
	for i = 0, 2 do
		local x = 520 + i * 26
		local y = 226 + i * 2
		Paint.rect(canvas, x, y, 14, 7, dark)
		Brush.poly(canvas, { x - 1, y + 1, x + 7, y - 9, x + 15, y + 1 }, pack(cloth[i + 1]))
		Paint.rect(canvas, x + 1, y + 7, 2, 7, dark)
		Paint.rect(canvas, x + 11, y + 7, 2, 7, dark)
		Brush.line(canvas, x - 1, y + 2, x - 5, y - 5, 2, dark)
		Paint.rect(canvas, x - 9, y - 7, 6, 3, dark)
	end
	dune(330, rgb(250, 176, 104), rgb(208, 112, 90), function(x)
		return 62 + 20 * math.abs(math.sin(x / 120 + 2.2)) + 3 * math.sin(x / 31)
	end)
	dune(Brush.H, rgb(224, 128, 92), rgb(158, 74, 92), function(x)
		return 46 + 24 * math.abs(math.sin(x / 150 + 0.9))
	end)
end
