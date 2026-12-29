--!strict
-- The attack of a whole team after a chain with all four heroes in it: their faces slam in one
-- by one, they rush through the enemies as shadows on gold, and everything blows up.
-- Player.playFinish plays it: the cutscene unless it is turned off, and always the blast.

local Clock = require("./Clock")
local Icons = require("./Icons")
local PixelText = require("./PixelText")
local Theme = require("./Theme")

local AllOut = {}

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.fromRGB(14, 8, 22)
local ORANGE, RED = Color3.fromRGB(255, 140, 40), Color3.fromRGB(200, 40, 50)

local FACE_EVERY: number, FACE_SLIDE: number, FACES_HOLD: number = 0.08, 0.07, 0.16
local FACES_AWAY = 0.09
local DASHES, DASH_EVERY, DASH_SECONDS = 8, 0.065, 0.12
local SILENCE = 0.15
local BLAST_SECONDS = 0.36
local BLAST_HOLD = 0.5 -- the damage can be read

-- Quick stripes flying by, for a sense of speed.
local function stripes(
	clock: Clock.Clock,
	parent: Instance,
	area: Vector2,
	color: Color3,
	count: number,
	seconds: number,
	seed: number
)
	local rng = Random.new(seed)
	local bars = {}
	for i = 1, count do
		bars[i] = {
			frame = Theme.frame(parent, {
				Size = UDim2.fromOffset(rng:NextInteger(6, 22) * 10, rng:NextInteger(1, 3) * 4),
				BackgroundColor3 = color,
				BackgroundTransparency = 0.55,
			}),
			x = rng:NextNumber(0, area.X),
			y = math.floor(rng:NextNumber(0, area.Y) / 4) * 4,
			speed = rng:NextNumber(1400, 2600),
		}
	end
	clock:animate(seconds, "linear", function(a: number)
		for _, bar in bars do
			local x = (bar.x + bar.speed * a * seconds) % (area.X + 240) - 240
			bar.frame.Position = UDim2.fromOffset(math.floor(x / 4) * 4, bar.y)
		end
	end)
end

-- What they all aim at.
local function middle(targets: { any }): Vector2
	local center = Vector2.zero
	for _, target in targets do
		center += (target.pos - Vector2.new(0, 55)) / #targets
	end
	return center
end

-- One tall panel per hero, side by side over the whole screen. `wait` is false after a skip.
local function faces(d: any, heroes: { any }, layer: Frame, area: Rect, wait: (seconds: number) -> boolean): { Frame }
	local panels = {}
	local width = area.Width / #heroes
	for i: number, hero in heroes do
		local style = hero.style
		local panel = Theme.frame(layer, {
			Name = "Hero" .. i,
			Size = UDim2.fromOffset(math.ceil(width), area.Height),
			BackgroundColor3 = BLACK,
			ClipsDescendants = true,
			ZIndex = i,
		})
		local inside = Theme.frame(panel, {
			Position = UDim2.fromOffset(4, 0),
			Size = UDim2.new(1, -8, 1, 0),
			BackgroundColor3 = style.main:Lerp(BLACK, 0.35),
			ClipsDescendants = true,
		})
		stripes(d.clock, inside, Vector2.new(width, area.Height) :: Vector2, style.main:Lerp(WHITE, 0.35), 6, 0.6, i)
		Icons.setPortrait(
			Icons.image(inside, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, 6),
				Size = UDim2.fromOffset(450, 450),
				ZIndex = 3,
			}),
			hero.info.defId,
			hero.info.element,
			1
		)
		local fromTop = i % 2 == 1
		local x = area.Min.X + (i - 1) * width
		local home, away = area.Min.Y, if fromTop then area.Min.Y - area.Height else area.Max.Y
		panel.Position = UDim2.fromOffset(x, away)
		d.clock:animate((i - 1) * FACE_EVERY + FACE_SLIDE, "linear", function(a: number)
			local now = a * ((i - 1) * FACE_EVERY + FACE_SLIDE) - (i - 1) * FACE_EVERY
			panel.Position = UDim2.fromOffset(x, away + (home - away) * math.clamp(now / FACE_SLIDE, 0, 1))
		end)
		panels[i] = panel
	end
	for i: number in heroes do
		if not wait(if i == 1 then FACE_SLIDE else FACE_EVERY) then
			break
		end
		d.sfx:play("chase", 1 + i * 0.12)
		d.stage:shake(7)
		local flash = Theme.frame(panels[i], { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 9 })
		d.clock:animate(0.12, "outQuad", function(a: number)
			flash.BackgroundTransparency = 0.6 + 0.4 * a
		end)
	end
	return panels
end

-- A ball of chunky pixels with a ragged edge.
local function ball(parent: Frame, at: Vector2, radius: number, color: Color3, z: number, rng: Random): Frame
	local step = 12
	local root = Theme.frame(parent, {
		Position = UDim2.fromOffset(math.round(at.X), math.round(at.Y)),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		ZIndex = z,
	})
	local rows = math.floor(radius / step)
	for y = -rows, rows do
		local half = math.sqrt(math.max(0, radius * radius - (y * step) ^ 2)) / step
		local left = math.floor(half + rng:NextNumber(-1, 1.6)) * step
		local right = math.floor(half + rng:NextNumber(-1, 1.6)) * step
		if left + right > 0 then
			Theme.frame(root, {
				Position = UDim2.fromOffset(-left, y * step - step / 2),
				Size = UDim2.fromOffset(left + right, step),
				BackgroundColor3 = color,
			})
		end
	end
	return root
end

local LAYERS: { { color: Color3, share: number } } = {
	{ color = Color3.fromRGB(60, 24, 44), share = 1 },
	{ color = RED, share = 0.86 },
	{ color = ORANGE, share = 0.68 },
	{ color = Theme.GOLD, share = 0.48 },
	{ color = WHITE, share = 0.28 },
}

-- One fireball, `late` seconds from now: it bursts open, rises, and burns out from the inside.
local function explode(d: any, at: Vector2, size: number, late: number)
	local rng = Random.new(math.floor(at.X + at.Y))
	for z, each in LAYERS do
		-- Every layer sits a little off the middle, so it reads as fire and not as a target.
		local off = Vector2.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 1)) * size * 0.16
		local shown: Frame? = nil
		local step = -1
		d.clock:animate(late + BLAST_SECONDS, "linear", function(a: number)
			local t = a * (late + BLAST_SECONDS) - late
			local now = math.floor(t / 0.045)
			if now == step and a < 1 then
				return
			end
			step = now
			if shown then
				shown:Destroy()
				shown = nil
			end
			local grow = math.clamp(t / 0.09, 0, 1)
			local fall = math.clamp((t - 0.1 - (#LAYERS - z) * 0.035) / 0.12, 0, 1)
			local radius = size * each.share * (1 - (1 - grow) ^ 2) * (1 - fall)
			if t >= 0 and a < 1 and radius >= 12 then
				local rise = Vector2.new(0, -70 * math.max(0, t))
				shown = ball(d.stage.fx, at + off + rise, radius, each.color, 5 + z, rng)
			end
		end)
	end
end

-- Shows the attack up to the blast. A tap goes straight there. Everyone stands where they
-- stood again when it returns, also if the battle was left in the middle of it (`d.unstage`).
function AllOut.cutscene(d: any, heroes: { any }, targets: { any })
	local clock, stage, fx = d.clock, d.stage, d.fx
	local area = stage.full
	local thread = coroutine.running()
	local skipped, over = false, false

	d:showWords(false)
	stage.hud.Visible = false
	local layer = Theme.frame(stage.canvas, {
		Name = "AllOut",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 45,
	})
	local made: { GuiObject } = { layer }
	local function restore()
		if over then
			return
		end
		over = true
		d.unstage = nil
		for _, thing in made do
			thing:Destroy()
		end
		for _, target in targets do
			if target.white then
				target.white.ImageColor3 = WHITE
				target.white.Visible = false
			end
		end
		for _, hero in heroes do
			hero:teleport(hero.home)
			hero.look = hero.facing
			hero:setPose("IDLE")
			hero:setVisible(true)
		end
		stage.hud.Visible = true
		d:showWords(true)
	end
	d.unstage = restore
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.Position = UDim2.fromOffset(area.Min.X, area.Min.Y)
	skip.Size = UDim2.fromOffset(area.Width, area.Height)
	skip.BackgroundTransparency = 1
	skip.AutoButtonColor = false
	skip.Text = ""
	skip.ZIndex = 20
	skip.Parent = layer
	Theme.label(layer, {
		Name = "SkipWord",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromOffset(stage.safe.Max.X - 12, stage.safe.Max.Y - 8),
		Size = UDim2.fromOffset(160, 26),
		Text = "TAP TO SKIP",
		TextSize = 18,
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 21,
	})
	skip.Activated:Connect(function()
		if not skipped and not over then
			skipped = true
			clock:wake(thread)
		end
	end)
	-- False once somebody wants to get on with it.
	local function wait(seconds: number): boolean
		if not skipped then
			clock:wait(seconds)
		end
		return not skipped
	end

	local function show()
		local panels = faces(d, heroes, layer, area, wait)
		if not wait(FACES_HOLD) then
			return
		end

		-- Behind the panels: enemies as shadows on gold.
		local back = Theme.cover(stage.world, { Name = "Gold", BackgroundColor3 = Theme.GOLD, ZIndex = 1 })
		local lines = Theme.frame(stage.world, {
			Position = UDim2.fromOffset(area.Min.X, area.Min.Y),
			Size = UDim2.fromOffset(area.Width, area.Height),
			BackgroundTransparency = 1,
			ZIndex = 2,
		})
		table.insert(made, back)
		table.insert(made, lines)
		stripes(clock, lines, Vector2.new(area.Width, area.Height), ORANGE, 12, 0.8, 9)
		local function paint(color: Color3)
			for _, target in targets do
				if target.white then
					target.white.ImageColor3 = color
					target.white.Visible = true
				end
			end
		end
		paint(BLACK)
		for _, target in targets do
			target:setSpotlit(true)
		end
		for _, hero in heroes do
			hero:setSpotlit(true)
			hero:setVisible(false)
		end
		for i: number, panel in panels do
			local start = panel.Position
			local away = if i % 2 == 1 then area.Height else -area.Height
			clock:animate(FACES_AWAY, "inQuad", function(a: number)
				panel.Position = start + UDim2.fromOffset(0, away * a)
				panel.Visible = a < 1
			end)
		end
		if not wait(FACES_AWAY) then
			return
		end

		-- The rush, back and forth.
		local center = middle(targets)
		for i = 1, DASHES do
			local hero = heroes[(i - 1) % #heroes + 1]
			local right = i % 2 == 1
			local lean = ({ 90, -70, -30, 60, -90, 20, 110, -40 })[i]
			local reach = Vector2.new(if right then 1000 else -1000, lean * 1.8)
			local run = reach * 0.45
			local feet = center + Vector2.new(0, 50)
			hero:setVisible(true)
			hero:teleport(feet - run)
			hero.look = if right then 1 else -1
			hero:setPose(if i > 4 then "CHASE" else "DASH")
			hero:moveTo(feet + run, DASH_SECONDS, "linear", function()
				hero:setVisible(false)
			end)
			fx:trail(center - reach, center + reach, hero.style.main, 34, 0.22)
			fx:slash(center + Vector2.new((i % 3 - 1) * 60, (i % 4 - 1.5) * 26), i * 47, 190, hero.style.main)
			d.sfx:play("hit", 1 + i * 0.06)
			stage:shake(5)
			if not wait(DASH_EVERY) then
				return
			end
		end
		if not wait(DASH_SECONDS) then
			return
		end

		-- Silence: one cut through everything.
		back.BackgroundColor3 = BLACK
		lines.Visible = false
		paint(WHITE)
		local cut = Theme.frame(stage.fx, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(center.X, center.Y),
			Rotation = -12,
			BackgroundColor3 = Theme.GOLD,
			ZIndex = 8,
		})
		table.insert(made, cut)
		clock:animate(SILENCE, "outQuad", function(a: number)
			cut.Size = UDim2.fromOffset(1400 * a, 6)
		end)
		wait(SILENCE)
	end
	show()
	restore()
end

-- Everything blows up. `land` deals the damage, `total` of it.
function AllOut.blast(d: any, targets: { any }, total: number, land: () -> ())
	local clock, stage, fx = d.clock, d.stage, d.fx
	local center = middle(targets)
	d.sfx:play("ko")
	fx:screenFlash(WHITE, 0.3, 0.2)
	explode(d, center, 190, 0)
	for i: number, target in targets do
		explode(d, target.pos - Vector2.new(0, 40), 95, 0.03 + i * 0.03)
		fx:cracks(target.home, 150)
	end
	fx:ring(center, Theme.GOLD, 330, 0.4)
	fx:burst(center, { Theme.GOLD, ORANGE, WHITE }, { count = 36, speed = 760, life = 0.6, size = 16, gravity = 700 })

	local top = Theme.frame(stage.canvas, {
		Name = "Total",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 46,
	})
	d:showWords(false)
	stage.hud.Visible = false
	local function restore()
		d.unstage = nil
		top:Destroy()
		stage.hud.Visible = true
		d:showWords(true)
	end
	d.unstage = restore
	local function big(text: string, y: number, size: number, color: Color3, late: number)
		local label = Theme.label(top, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(Theme.CANVAS.X / 2, y),
			Size = UDim2.fromOffset(PixelText.measure(text, size) + 40, size + 10),
			Text = text,
			TextSize = size,
			TextColor3 = color,
		})
		local scale = Instance.new("UIScale")
		scale.Parent = label
		clock:animate(late + 0.12, "linear", function(a: number)
			local t = math.clamp((a * (late + 0.12) - late) / 0.12, 0, 1)
			label.Visible = t > 0
			scale.Scale = 2.2 - 1.2 * t
		end)
		return label
	end
	big("FULL TEAM COMBO!", 120, 45, WHITE, 0)
	if total > 0 then
		local sum = big("0", 205, 90, Theme.GOLD, 0.03)
		clock:animate(0.25, "outQuad", function(a: number)
			sum.Text = tostring(math.floor(total * a + 0.5))
		end)
	end
	land()
	clock:wait(BLAST_HOLD)
	restore()
end

return AllOut
