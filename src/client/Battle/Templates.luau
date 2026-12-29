--!strict
-- Move choreography templates (move-and-vfx-design.md §3.1). MoveDef.template
-- picks one; colours come from Theme.style(unit), so there is no per-unit code.
--
-- Rhythm for signature moves: wind-up → travel → quick light hits → ONE heavy
-- impact (freeze + flash) → launch into the next combo state. A chase takes
-- about 0.8–1.0 s at 1x.

local MoveClip = require("./MoveClip")
local MoveStaging = require("./MoveStaging")
local Theme = require("./Theme")

local Templates = {}

-- `d` is the Player (director): clock, fx, stage, strike(), playHits(), finish(),
-- returnHome(), front(), behind(), spawnClone().
type Template = (d: any, beat: any) -> ()

local WHITE = Color3.new(1, 1, 1)

local function chest(actor: any): Vector2
	local lying = actor.pose == "KNOCKDOWN" or actor.pose == "KO"
	return actor.pos - Vector2.new(0, if lying then 18 else 52)
end

local function hand(actor: any): Vector2
	return actor.pos + Vector2.new(actor.look * 34, -50)
end

-- Vanish in one place and appear in another, leaving a streak.
local function blink(d: any, c: any, to: Vector2, color: Color3, chases: boolean?)
	local from = chest(c)
	d.fx:burst(from, { color, WHITE }, { count = 6, speed = 160, life = 0.2, size = 6 })
	c:teleport(to)
	d.fx:trail(from, chest(c), color, if chases then 20 else 10, if chases then 0.24 else 0.16)
end

local LONG_DASH = 110 -- canvas pixels: shorter steps leave no line

-- A chaser on its way to `to` leaves a line in its own colour.
local function streak(d: any, beat: any, to: Vector2, seconds: number)
	local c = beat.caster
	if beat.kind == "CHASE_TRIGGERED" and (to - c.pos).Magnitude >= LONG_DASH then
		d.fx:dash(chest(c), function()
			return chest(c)
		end, seconds, c.style.main, 20)
	end
end

---------------------------------------------------------------------------
-- Generic templates
---------------------------------------------------------------------------

local function melee(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("DASH")
	d.fx:afterimage(c.pos, c.style.main)
	streak(d, beat, d:front(c, t, 62), 0.14)
	d.clock:await(c:moveTo(d:front(c, t, 62), 0.14, "outQuad"))
	c:setPose("ATTACK")
	d:strike(beat, 0.06)
	d:finish(beat)
	d:returnHome(c)
end

local function airJuggle(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("DASH")
	d.fx:afterimage(c.pos, c.style.main)
	d.clock:await(c:arcTo(d:front(c, t, 56), 0.18, 60))
	c:setPose("ATTACK")
	d:strike(beat, 0.05)
	d:finish(beat)
	d:returnHome(c)
end

local function teleportKick(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	blink(d, c, d:behind(c, t, 58), WHITE)
	c:setLook(-c.facing)
	c:setPose("ATTACK")
	d.clock:wait(0.06)
	d:strike(beat, 0.06)
	d:finish(beat)
	blink(d, c, c.home, WHITE)
	c:setLook(c.facing)
	c:setPose("IDLE")
end

local function groundSlam(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("DASH")
	d.clock:await(c:arcTo(Vector2.new(t.pos.X - c.facing * 20, t.home.Y - 130), 0.16, 30))
	c:setPose("ATTACK")
	d.clock:await(c:moveTo(d:front(c, t, 40), 0.07, "inQuad"))
	d.fx:ring(Vector2.new(t.pos.X, t.home.Y), c.style.main, 110, 0.3)
	d.fx:cracks(Vector2.new(t.pos.X, t.home.Y), 150)
	d:strike(beat, 0.05)
	d:finish(beat)
	d:returnHome(c)
end

local function projectile(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("CAST")
	local n = d:hitCount(beat)
	for i = 1, n do
		d.clock:await(d.fx:projectile(hand(c), chest(t), c.style.main, 0.12))
		d:playHits(beat, i, i == n)
	end
	d:finish(beat)
	c:setPose("IDLE")
end

local function beam(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	local power = beat.staging.power or 1
	c:setPose("WINDUP")
	d:dim(0.45, 0.1)
	d.clock:await(d.fx:orb(function()
		return hand(c)
	end, 6, 26 * power, c.style.main, 0.35 * power))
	c:setPose("CAST")
	local from = hand(c)
	local to = Vector2.new(if c.facing > 0 then d.stage.full.Max.X + 40 else d.stage.full.Min.X - 40, chest(t).Y)
	local outer = d.fx:line(from, to, 46 * power, c.style.main, 3)
	local inner = d.fx:line(from, to, 22 * power, WHITE, 4)
	d.stage:shake(8 * power)
	d:strike(beat, 0.05 * power)
	d.fx:fade({ outer, inner }, 0.2, true)
	d:finish(beat)
	d:dim(0, 0.15)
	c:setPose("IDLE")
end

local function aoeBurst(d: any, beat: any)
	local c = beat.caster
	d:dim(0.45, 0.12)
	c:setPose("CAST")
	for _, target in beat.targets do
		d.fx:ring(chest(target), c.style.main, 90, 0.35)
	end
	d:strike(beat, 0.05)
	d:finish(beat)
	d:dim(0, 0.15)
	c:setPose("IDLE")
end

local function supportPulse(d: any, beat: any)
	local c = beat.caster
	c:setPose("CAST")
	d.fx:ring(chest(c), Theme.HEAL, 50, 0.25)
	d.clock:wait(0.18)
	for _, target in d:recipients(beat) do
		d.fx:ring(chest(target), Theme.HEAL, 70, 0.4)
		d.fx:burst(
			target.pos,
			{ Theme.HEAL, WHITE },
			{ count = 14, speed = 170, life = 0.6, size = 6, angle = -90, spread = 50 }
		)
	end
	d.clock:wait(0.2)
	d:strike(beat, 0.05)
	d:finish(beat)
	d.clock:wait(0.2)
	c:setPose("IDLE")
end

---------------------------------------------------------------------------
-- Signature templates
---------------------------------------------------------------------------

-- Thrown knives, one per hit.
local function knifeThrow(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("WINDUP")
	d.clock:wait(0.12)
	c:setPose("CAST")
	local n = d:hitCount(beat)
	for i = 1, n do
		local from = hand(c) + Vector2.new(0, (i - 2) * 16)
		d.fx:trail(from, chest(t), c.style.main, 5, 0.12)
		d.clock:await(d.fx:projectile(from, chest(t), Color3.fromRGB(225, 230, 240), 0.09))
		d:playHits(beat, i, i == n)
	end
	d:finish(beat)
	c:setPose("IDLE")
end

-- Appears on alternating sides of the target with every hit.
local function blinkSlashes(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("WINDUP")
	d.clock:wait(0.12)
	c:setPose("ATTACK")
	local n = d:hitCount(beat)
	for i = 1, n do
		local side = if i % 2 == 1 then -1 else 1
		local height = if i == n then -80 elseif i % 3 == 0 then -40 else 0
		blink(d, c, t.pos + Vector2.new(side * c.facing * 58, height), c.style.main)
		c:setLook(-side * c.facing)
		d.fx:slash(chest(t), 35 + i * 55, 120, c.style.main)
		d:playHits(beat, i, i == n)
		d.clock:wait(0.08)
	end
	d:finish(beat)
	blink(d, c, c.home, c.style.main)
	c:setLook(c.facing)
	c:setPose("IDLE")
end

-- Marks the target, appears above it, and drives an energy orb down into the ground.
local function orbDive(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	d.clock:await(d.fx:projectile(hand(c), chest(t), Color3.fromRGB(225, 230, 240), 0.1))
	d.fx:ring(chest(t), c.style.main, 36, 0.2)
	blink(d, c, t.pos + Vector2.new(-c.facing * 14, -92), c.style.main)
	c:setPose("WINDUP")
	d:dim(0.35, 0.08)
	local function orbPos(): Vector2
		return c.pos + Vector2.new(c.facing * 12, 2)
	end
	d.fx:orb(orbPos, 4, 28, c.style.dark, 0.62)
	d.clock:wait(0.26)
	c:setPose("CHASE")
	local n = d:hitCount(beat)
	for i = 1, n - 1 do
		d.fx:burst(orbPos(), c.style.burst, { count = 5, speed = 260, life = 0.2, size = 6 })
		d:playHits(beat, i, false)
		d.clock:wait(0.05)
	end
	d:playHits(beat, n, true)
	-- Caster and target plunge together.
	local ground = Vector2.new(t.pos.X, t.home.Y)
	d.fx:trail(chest(t), ground, c.style.dark, 40, 0.25)
	c:moveTo(Vector2.new(c.pos.X, t.home.Y - 40), 0.1, "inQuad")
	d:finish(beat)
	d.fx:screenFlash(c.style.main, 0.45, 0.2)
	d.fx:cracks(ground, 220)
	d.fx:ring(ground, c.style.dark, 150, 0.35)
	d.fx:burst(ground, c.style.burst, { count = 18, speed = 420, life = 0.4, size = 8, angle = -90, spread = 160 })
	d.stage:shake(14)
	d.clock:wait(0.14)
	d:dim(0, 0.12)
	blink(d, c, c.home, c.style.main)
	c:setPose("IDLE")
end

-- Lines of light criss-cross the whole enemy team; the caster is never seen moving.
local function blinkStorm(d: any, beat: any)
	local c = beat.caster
	d:dim(0.6, 0.12)
	c:setPose("WINDUP")
	c:setVisible(false)
	local n = d:hitCount(beat)
	for i = 1, n - 1 do
		for k, target in beat.targets do
			d.fx:slash(chest(target), i * 47 + k * 30, 200, c.style.main)
		end
		d:playHits(beat, i, false)
		d.clock:wait(0.085)
	end
	c:setPos(c.home)
	c:setVisible(true)
	c:setPose("CHASE")
	d.clock:wait(0.2) -- the held breath before everything lands
	d.fx:screenFlash(c.style.main, 0.7, 0.25)
	d:playHits(beat, n, true)
	d:finish(beat)
	d:dim(0, 0.15)
	c:setPose("IDLE")
end

-- Three blade arcs.
local function swordSlashes(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("DASH")
	d.fx:afterimage(c.pos, c.style.main)
	d.clock:await(c:moveTo(d:front(c, t, 58), 0.13, "outQuad"))
	local n = d:hitCount(beat)
	for i = 1, n do
		c:setPose(if i % 2 == 1 then "WINDUP" else "ATTACK")
		d.clock:wait(0.03)
		c:setPose("ATTACK")
		d.fx:slash(chest(t), if i % 2 == 1 then -35 else 40, 110, c.style.main)
		d:playHits(beat, i, i == n)
		d.clock:wait(0.07)
	end
	d:finish(beat)
	d:returnHome(c)
end

-- Gathers lightning in one hand, then tears across the ground and drives it in.
local function lightningRush(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	local color = c.style.main
	c:setPose("WINDUP")
	d:dim(0.45, 0.1)
	local function low(): Vector2
		return c.pos + Vector2.new(-c.look * 20, -26)
	end
	d.fx:crackle(low, 42, color, 0.3)
	d.fx:orb(low, 3, 13, color, 0.3)
	d.clock:wait(0.3)
	local from = c.pos
	c:setPose("DASH")
	d.clock:await(c:moveTo(d:front(c, t, 50), 0.12, "inQuad"))
	d.fx:trail(from - Vector2.new(0, 26), c.pos - Vector2.new(0, 26), color, 22, 0.35)
	d.fx:lightning(from - Vector2.new(0, 6), c.pos - Vector2.new(0, 6), color, 4, 0.3)
	c:setPose("CHASE")
	d.fx:crackle(function()
		return chest(t)
	end, 60, color, 0.32)
	local n = d:hitCount(beat)
	for i = 1, n - 1 do
		d:playHits(beat, i, false)
		d.clock:wait(0.05)
	end
	d.fx:screenFlash(Color3.fromRGB(200, 225, 255), 0.6, 0.15)
	local out = chest(t)
	for k = -1, 1 do
		d.fx:lightning(out, out + Vector2.new(c.facing * 190, k * 60), color, 6, 0.25)
	end
	d:playHits(beat, n, true)
	d.fx:burst(
		out,
		c.style.burst,
		{ count = 16, speed = 520, life = 0.3, size = 7, angle = if c.facing > 0 then 0 else 180, spread = 80 }
	)
	d:finish(beat)
	d:dim(0, 0.12)
	d:returnHome(c)
end

-- Black fire erupts under every enemy.
local function blackFlame(d: any, beat: any)
	local c = beat.caster
	d:dim(0.65, 0.12)
	c:setPose("WINDUP")
	c:setPose("CAST")
	local n = d:hitCount(beat)
	for _, target in beat.targets do
		d.fx:flames(target.pos + Vector2.new(0, 6), c.style.dark, Color3.fromRGB(150, 40, 110), 0.1 * n + 0.25)
	end
	d.clock:wait(0.2)
	d:strike(beat, 0.1)
	d:finish(beat)
	d:dim(0, 0.2)
	c:setPose("IDLE")
end

-- Clones pop out of smoke around the target, take turns, and the real one finishes.
local function cloneBarrage(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("WINDUP")
	d.clock:wait(0.14)
	local n = d:hitCount(beat)
	local spots = {
		Vector2.new(-74, 0),
		Vector2.new(74, 0),
		Vector2.new(-48, -72),
		Vector2.new(48, -72),
	}
	local clones = {}
	for i = 1, math.clamp(n - 1, 1, #spots) do
		local p = t.pos + spots[i]
		p = Vector2.new(math.clamp(p.X, d.stage.safe.Min.X + 30, d.stage.safe.Max.X - 30), p.Y)
		local clone = d:spawnClone(c, p)
		clone:setLook(if p.X < t.pos.X then 1 else -1)
		clone:setPose("DASH")
		d.fx:poof(p - Vector2.new(0, 45))
		clones[i] = clone
	end
	d.clock:wait(0.12)
	for i = 1, n - 1 do
		local clone = clones[(i - 1) % #clones + 1]
		local base = clone.pos
		clone:setPose("ATTACK")
		clone:moveTo(base:Lerp(t.pos, 0.35), 0.04, "outQuad", function()
			clone:moveTo(base, 0.08, "outQuad")
		end)
		d.clock:wait(0.04)
		d:playHits(beat, i, false)
		d.clock:wait(0.035)
	end
	c:setPose("DASH")
	d.fx:afterimage(c.pos, c.style.dark)
	d.clock:await(c:moveTo(d:front(c, t, 46), 0.1, "inQuad"))
	c:setPose("CHASE")
	d.fx:slash(chest(t), -80, 120, c.style.dark)
	d:playHits(beat, n, true)
	d:finish(beat)
	for _, clone in clones do
		d.fx:poof(clone.pos - Vector2.new(0, 45))
		clone:destroy()
	end
	d:returnHome(c)
end

-- A clone helps shape a huge spiral orb, then it goes straight through the target.
local function orbRush(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	d:dim(0.55, 0.12)
	local helper = d:spawnClone(c, c.pos + Vector2.new(c.facing * 62, 0))
	helper:setLook(-c.facing)
	helper:setPose("CAST")
	d.fx:poof(helper.pos - Vector2.new(0, 45))
	c:setPose("WINDUP")
	local n = d:hitCount(beat)
	local total = 0.45 + 0.16 + n * 0.055 + 0.05
	d.fx:orb(function()
		return hand(c)
	end, 6, 38, c.style.main, total)
	d.clock:wait(0.45)
	d.fx:poof(helper.pos - Vector2.new(0, 45))
	helper:destroy()
	c:setPose("DASH")
	local from = chest(c)
	d.clock:await(c:moveTo(d:front(c, t, 66), 0.16, "inQuad"))
	d.fx:trail(from, chest(c), c.style.main, 26, 0.3)
	c:setPose("CHASE")
	for i = 1, n - 1 do
		d.fx:burst(chest(t), c.style.burst, { count = 4, speed = 340, life = 0.22, size = 7 })
		d:playHits(beat, i, false)
		d.clock:wait(0.055)
	end
	d.fx:screenFlash(c.style.main, 0.6, 0.2)
	d:playHits(beat, n, true)
	d.fx:ring(chest(t), c.style.main, 170, 0.35)
	d.fx:burst(chest(t), c.style.burst, { count = 24, speed = 520, life = 0.45, size = 9 })
	d:finish(beat)
	d:dim(0, 0.15)
	d:returnHome(c)
end

-- One super-strength punch: slow wind-up, short dash, enormous impact.
local function powerPunch(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("WINDUP")
	d.fx:orb(function()
		return c.pos + Vector2.new(-c.look * 22, -44)
	end, 3, 12, c.style.dark, 0.28)
	d.clock:wait(0.28)
	c:setPose("DASH")
	d.fx:afterimage(c.pos, c.style.main)
	d.clock:await(c:moveTo(d:front(c, t, 48), 0.11, "inQuad"))
	c:setPose("CHASE")
	local n = d:hitCount(beat)
	for i = 1, n - 1 do
		d:playHits(beat, i, false)
		d.clock:wait(0.07)
	end
	d.fx:screenFlash(WHITE, 0.5, 0.12)
	d:playHits(beat, n, true)
	local impact = chest(t)
	d.fx:ring(impact, c.style.main, 120, 0.3)
	d.fx:trail(impact + Vector2.new(0, 40), impact - Vector2.new(0, 170), c.style.main, 26, 0.3)
	d.fx:burst(impact, c.style.burst, { count = 20, speed = 330, life = 0.7, size = 8, gravity = 260 })
	if not t.airborne then
		d.fx:cracks(Vector2.new(t.pos.X, t.home.Y), 120)
	end
	d:finish(beat)
	d.clock:wait(0.08)
	d:returnHome(c)
end

-- Leaps high and punches the ground so hard the whole enemy side breaks.
local function groundQuake(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	d:dim(0.5, 0.12)
	c:setPose("DASH")
	local landing = d:front(c, t, 60)
	landing = Vector2.new(landing.X, t.home.Y)
	d.clock:await(c:moveTo(landing - Vector2.new(0, 230), 0.24, "outQuad"))
	c:setPose("WINDUP")
	d.clock:wait(0.16)
	c:setPose("CHASE")
	d.clock:await(c:moveTo(landing, 0.08, "inQuad"))
	d.fx:screenFlash(WHITE, 0.6, 0.18)
	d.stage:shake(16)
	for _, target in beat.targets do
		local ground = Vector2.new(target.pos.X, target.home.Y)
		d.fx:cracks(ground, 150)
		d.fx:burst(
			ground,
			c.style.burst,
			{ count = 8, speed = 300, life = 0.7, size = 8, gravity = 300, angle = -90, spread = 100 }
		)
	end
	d:strike(beat, 0.12)
	d:finish(beat)
	d:dim(0, 0.15)
	d.clock:wait(0.1)
	d:returnHome(c)
end

---------------------------------------------------------------------------
-- Moves with their own animation
---------------------------------------------------------------------------

type Step = { frame: number, order: number, action: () -> () }

-- The clip runs the show: travel, hits and effects all follow its frames.
local function authored(d: any, beat: any, clip: MoveClip.Clip)
	local c, t = beat.caster, beat.primary
	local staging: MoveStaging.Staging = beat.staging
	local distance = staging.distance or 70
	if staging.dashIn then
		c:setPose("DASH")
		streak(d, beat, d:front(c, t, distance), 0.13)
		d.clock:await(c:moveTo(d:front(c, t, distance), 0.13, "outQuad"))
	end
	if staging.dim then
		d:dim(staging.dim, 0.12)
	end

	local began = d.clock.now
	local function waitUntil(seconds: number)
		d.clock:wait(began + seconds - d.clock.now)
	end
	c:playClip(clip)
	if staging.over then
		c.depth = t.home.Y
	end
	d.fx:attach(c, clip, beat.targets, staging.effects or {}, beat.moveName, d:affected(beat))
	d.fx:clones(c, clip)
	d.fx:ghosts(c, clip, staging.ghosts or {})

	-- Movement runs on the clock beside the hits, so it can happen before,
	-- between or after them. Dropped if the clip is interrupted.
	-- Kept in one list so a slow frame still runs them in order.
	local steps: { Step } = {}
	local function atFrame(index: number, action: () -> ())
		table.insert(steps, { frame = index, order = #steps, action = action })
	end
	local travel = staging.travel
	if travel then
		atFrame(travel[1], function()
			local seconds = MoveClip.frameStart(clip, travel[2] + 1) - MoveClip.frameStart(clip, travel[1])
			local to = d:front(c, t, distance) + Vector2.new(0, staging.drop or 0)
			streak(d, beat, to, seconds)
			c:moveTo(to, seconds, "inQuad")
		end)
	end
	local wide = staging.wide
	if wide then
		local shot = d.shot
		d.shot = nil
		atFrame(wide + 1, function()
			d.shot = shot
		end)
	end
	local clear = staging.clear
	if clear then
		atFrame(clear[1], function()
			d:showWords(false)
		end)
		atFrame(clear[2] + 1, function()
			d:showWords(true)
		end)
	end
	local ground = t.home.Y
	local focus = Vector2.new(t.pos.X, ground) -- what glides are measured from
	for _, spot in staging.blinks or {} do
		atFrame(spot.frame, function()
			if spot.home then
				c.look = c.facing
				blink(d, c, c.home, c.style.main)
				return
			end
			local target = if spot.target then beat.targets[(spot.target - 1) % #beat.targets + 1] else t
			local at = target.pos
			ground = target.home.Y
			if spot.center then
				at = Vector2.zero
				for _, each in beat.targets do
					at += Vector2.new(each.pos.X, each.home.Y) / #beat.targets
				end
				ground = at.Y
			end
			if spot.target or spot.center then
				focus = Vector2.new(at.X, ground)
			end
			local side = if spot.behind then 1 else -1
			c.look = -side * c.facing -- not setLook, which would end the clip
			blink(
				d,
				c,
				at + Vector2.new(side * c.facing * (spot.distance or 0), -(spot.height or 0)),
				c.style.main,
				beat.kind == "CHASE_TRIGGERED"
			)
		end)
	end
	for _, glide in staging.glides or {} do
		atFrame(glide.first, function()
			local seconds = MoveClip.frameStart(clip, glide.last + 1) - MoveClip.frameStart(clip, glide.first)
			local to = focus - Vector2.new(c.facing * glide.distance, glide.height)
			streak(d, beat, to, seconds)
			c:moveTo(to, seconds, glide.easing or "linear")
		end)
	end
	local sink = staging.sink
	if sink then
		atFrame(sink.frame, function()
			local low = t.home.Y - sink.height
			if t.airborne and t.pos.Y < low then
				t:moveTo(Vector2.new(t.pos.X, low), clip.frames[sink.frame].ms / 1000, "inQuad")
			end
		end)
	end
	local dive = staging.dive
	if dive then
		atFrame(dive, function()
			local seconds = MoveClip.frameStart(clip, (staging.diveLast or dive) + 1) - MoveClip.frameStart(clip, dive)
			local x = if staging.diveDistance then d:front(c, t, staging.diveDistance).X else c.pos.X
			c:moveTo(Vector2.new(x, ground), seconds, "inQuad")
			if t.airborne then
				t:moveTo(Vector2.new(t.pos.X, t.home.Y), seconds, "inQuad")
			end
		end)
	end
	local land = staging.land
	if land then
		atFrame(land, function()
			c:moveTo(Vector2.new(c.pos.X, ground), clip.frames[land].ms / 1000, "inQuad")
		end)
	end
	if #steps > 0 then
		-- On the same frame, a blink comes before a glide or the dive (they are added in that order).
		table.sort(steps, function(x: Step, y: Step)
			return if x.frame == y.frame then x.order < y.order else x.frame < y.frame
		end)
		local nextStep = 1
		d.clock:animate(MoveClip.frameStart(clip, steps[#steps].frame), "linear", function(a)
			while steps[nextStep] and c.clip == clip do
				local step = steps[nextStep]
				if a < 1 and d.clock.now - began < MoveClip.frameStart(clip, step.frame) then
					break
				end
				nextStep += 1
				step.action()
			end
		end)
	end

	local hits = d:hitCount(beat)
	local times = MoveClip.hitTimes(clip, math.max(hits, 1))
	d:soundBlow(beat, times[#times])
	local reveal = staging.reveal
	if reveal then
		waitUntil(MoveClip.frameStart(clip, reveal.frame))
		d:showDodges(beat)
		d:reveal(beat, reveal.status)
	end
	if #beat.dodges > 0 then
		-- Gone from the first contact frame (one hit per frame reaches them all) to the last.
		local first = MoveClip.hitTimes(clip, #clip.frames)[1]
		waitUntil(first)
		d:showDodges(beat, times[#times] - first)
	end
	for i, at in times do
		waitUntil(at)
		if hits > 0 then
			d:playHits(beat, i, i == hits)
		end
	end
	d:finish(beat)
	waitUntil(MoveClip.duration(clip))
	if clear then
		d:showWords(true) -- if the clip was cut short
	end
	if staging.dim then
		d:dim(0, 0.15)
	end
	if staging.blinkHome and c.alive then
		blink(d, c, c.home, c.style.main)
	end
	d:returnHome(c)
end

local REGISTRY: { [string]: Template } = {
	MELEE_DASH_STRIKE = melee,
	AIR_INTERCEPT_JUGGLE = airJuggle,
	BEHIND_TELEPORT_KICK = teleportKick,
	GROUND_SLAM_SHOCKWAVE = groundSlam,
	PROJECTILE_VOLLEY = projectile,
	BEAM_WAVE_FINISHER = beam,
	AOE_DOMAIN_BURST = aoeBurst,
	SUPPORT_AURA_PULSE = supportPulse,
	KNIFE_THROW = knifeThrow,
	BLINK_SLASHES = blinkSlashes,
	ORB_DIVE = orbDive,
	BLINK_STORM = blinkStorm,
	SWORD_SLASHES = swordSlashes,
	LIGHTNING_RUSH = lightningRush,
	BLACK_FLAME = blackFlame,
	CLONE_BARRAGE = cloneBarrage,
	ORB_RUSH = orbRush,
	POWER_PUNCH = powerPunch,
	GROUND_QUAKE = groundQuake,
}

function Templates.has(name: string): boolean
	return REGISTRY[name] ~= nil
end

function Templates.play(d: any, beat: any)
	if beat.clip then
		authored(d, beat, beat.clip)
		return
	end
	local template = REGISTRY[beat.template] or melee
	template(d, beat)
end

return Templates
