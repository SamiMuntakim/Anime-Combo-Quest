--!strict
-- Move choreography templates (move-and-vfx-design.md §3.1). Each one is a
-- reusable "how this kind of move looks": where the caster goes, when the hits
-- land, how it gets back. MoveDef.template picks one; no per-move code.
--
-- Baseline 1x durations follow the review: melee ~450 ms, air juggle ~480 ms,
-- teleport kick ~420 ms, ground slam ~500 ms, AoE ult ~1,000 ms.

local Theme = require("./Theme")

local Templates = {}

-- `d` is the Player (director): clock, fx, stage, strike(), finish(), returnHome(), front(), behind().
type Template = (d: any, beat: any) -> ()

local function melee(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("DASH")
	d.fx:afterimage(c.pos, c.color)
	d.clock:await(c:moveTo(d:front(c, t, 62), 0.14, "outQuad"))
	c:setPose("ATTACK")
	d:strike(beat, 0.05)
	d:finish(beat)
	d:returnHome(c)
end

local function airJuggle(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("DASH")
	d.fx:afterimage(c.pos, c.color)
	d.clock:await(c:arcTo(d:front(c, t, 56), 0.16, 60))
	c:setPose("ATTACK")
	d:strike(beat, 0.045)
	d:finish(beat)
	d:returnHome(c)
end

local function teleportKick(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	d.fx:ring(c.pos - Vector2.new(0, 50), Theme.TEXT, 40, 0.15)
	c:setVisible(false)
	d.clock:wait(0.07)
	c:setPos(d:behind(c, t, 58))
	c:setVisible(true)
	d.fx:ring(c.pos - Vector2.new(0, 50), Theme.TEXT, 40, 0.15)
	c:setPose("ATTACK")
	d.clock:wait(0.05)
	d:strike(beat, 0.05)
	d:finish(beat)
	c:setVisible(false)
	d.clock:wait(0.05)
	c:setPos(c.home)
	c:setPose("IDLE")
	c:setVisible(true)
end

local function groundSlam(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("DASH")
	local above = Vector2.new(t.pos.X - c.facing * 20, t.home.Y - 130)
	d.clock:await(c:arcTo(above, 0.15, 30))
	c:setPose("ATTACK")
	d.clock:await(c:moveTo(d:front(c, t, 40), 0.07, "inQuad"))
	d.fx:ring(Vector2.new(t.pos.X, t.home.Y), c.color, 110, 0.3)
	d.stage:shake(6)
	d:strike(beat, 0.05)
	d:finish(beat)
	d:returnHome(c)
end

local function projectile(d: any, beat: any)
	local c, t = beat.caster, beat.primary
	c:setPose("CAST")
	local hand = c.pos + Vector2.new(c.facing * 40, -50)
	local n = d:hitCount(beat)
	for i = 1, math.max(n, 1) do
		local anim = d.fx:projectile(hand, t.pos - Vector2.new(0, 45), c.color, 0.12)
		d.clock:await(anim)
		d:playHits(beat, i)
	end
	d:finish(beat)
	c:setPose("IDLE")
end

local function aoeBurst(d: any, beat: any)
	local c = beat.caster
	d:dim(0.45, 0.12)
	d.clock:await(d.fx:cutIn(beat.moveName, c.color, 0.55))
	c:setPose("CAST")
	for _, target in beat.targets do
		d.fx:ring(target.pos - Vector2.new(0, 40), c.color, 90, 0.35)
	end
	d.stage:shake(8)
	d:strike(beat, 0.04)
	d:finish(beat)
	d:dim(0, 0.15)
	c:setPose("IDLE")
end

local function supportPulse(d: any, beat: any)
	local c = beat.caster
	c:setPose("CAST")
	for _, target in d:recipients(beat) do
		d.fx:ring(target.pos - Vector2.new(0, 40), Theme.HEAL, 70, 0.35)
	end
	d.clock:wait(0.25)
	d:strike(beat, 0.05)
	d:finish(beat)
	c:setPose("IDLE")
end

local REGISTRY: { [string]: Template } = {
	MELEE_DASH_STRIKE = melee,
	AIR_INTERCEPT_JUGGLE = airJuggle,
	BEHIND_TELEPORT_KICK = teleportKick,
	GROUND_SLAM_SHOCKWAVE = groundSlam,
	PROJECTILE_VOLLEY = projectile,
	BEAM_WAVE_FINISHER = projectile,
	AOE_DOMAIN_BURST = aoeBurst,
	SUPPORT_AURA_PULSE = supportPulse,
}

function Templates.play(d: any, beat: any)
	local template = REGISTRY[beat.template] or melee
	template(d, beat)
end

return Templates
