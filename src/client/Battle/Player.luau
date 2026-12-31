--!strict
-- Plays a BattleSim event log on screen. The log is the single source of truth:
-- HP, states and deaths shown here come straight from events, never from local
-- simulation, so playback can't disagree with the server.
--
-- Events are grouped into "beats": an ACTION_CAST, CHASE_TRIGGERED or
-- COUNTERATTACK_TRIGGERED plus the hits and effects that follow it. A move
-- template animates each beat; other events are handled one by one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Actor = require("./Actor")
local AllOut = require("./AllOut")
local BattleStats = require("./BattleStats")
local Callouts = require("./Callouts")
local ChainEnd = require("./ChainEnd")
local Clock = require("./Clock")
local Fx = require("./Fx")
local Hud = require("./Hud")
local Manifests = require("./Manifests")
local MoveClip = require("./MoveClip")
local MoveStaging = require("./MoveStaging")
local Pet = require("./Pet")
local Rush = require("./Rush")
local Sfx = require("./Sfx")
local Sprites = require("./Sprites")
local Stage = require("./Stage")
local Templates = require("./Templates")
local Theme = require("./Theme")
local UltSounds = require("./UltSounds")

local Moves = require(ReplicatedStorage.Shared.Data.Moves)

type Event = { [string]: any }

-- Seconds without another knockout sound: after one, and after the hit that ends the battle.
local KO_QUIET, FINAL_QUIET = 0.5, 2
local KO_SECONDS = 0.9 -- how long the word stays

export type Beat = {
	kind: string,
	caster: Actor.Actor,
	primary: Actor.Actor,
	targets: { Actor.Actor },
	moveName: string,
	trigger: string?, -- the launch a chase jumps in on
	title: string?, -- said instead of the move's name
	template: string,
	moveId: string?,
	clip: MoveClip.Clip?, -- the caster's own animation for this move, if it has one
	staging: MoveStaging.Staging,
	hits: { Event },
	after: { Event },
	dodges: { Event },
	blow: string?, -- an Ult's own sound, until it has been played
	broken: { Event }, -- statuses the first hit ends
	hp: { [string]: number }, -- of everyone it touched, once it is over
}

-- `aside`: beside the middle of the screen, clear of the big words there.
type Shot = { a: Actor.Actor, b: Actor.Actor?, zoom: number, aside: boolean? }

local ASIDE = 205 -- canvas pixels
local CRIT_SPARK = Color3.fromRGB(255, 130, 50)
-- Half as wide as a bar, less what may stick under a button; and how much may from below.
local BAR_HALF, BAR_SLACK = 46, 8
local CALLOUT = 18
local BAR_WIDTH, BAR_HEIGHT = 124, 34
local NUMBER_RISE = 74 -- how far over its foot a damage number gets: its height and its way up
-- Left of the HP in a bar, or right of it for an enemy this close to the hit counter in the middle.
local NUMBER_LEFT, NUMBER_RIGHT, NUMBER_NEAR = 34, 60, 170

local Player = {}
Player.__index = Player

export type Player = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		stage: Stage.Stage,
		hud: Hud.Hud,
		fx: Fx.Fx,
		sfx: Sfx.Sfx,
		stats: BattleStats.BattleStats,
		shot: Shot?, -- what the camera follows
		starter: Actor.Actor?, -- of the chain that runs
		team: { [Actor.Actor]: boolean }, -- who was part of this turn's combo
		cutscenes: boolean, -- a full team combo shows its cutscene
		unstage: (() -> ())?, -- puts back what that is hiding
		finalHit: Event?, -- the hit that ends the battle
		actors: { [string]: Actor.Actor },
		pets: { [string]: Pet.Pet }, -- by side
		combo: number,
		lastCaster: Actor.Actor?,
		hitting: Actor.Actor?, -- whom the move playing now is aimed at
		quietUntil: number, -- a knockout makes no sound of its own before this real time
		immuneAt: { [Actor.Actor]: number }, -- when IMMUNE was last said over a unit
		clangAt: number, -- when something was last heard to bounce off
		boonAt: { [string]: number }, -- when a boon's name was last said
		critBeat: Beat?, -- the last move with a critical hit,
		critOn: { [Actor.Actor]: boolean }, -- and on whom it has shown that
		favored: string?, -- whose passive just went off in this move, for the healing that follows
		clones: { Actor.Actor },
		tallies: { [Actor.Actor]: Fx.Tally }, -- damage totals for the move playing now
		callouts: Callouts.Callouts,
		links: number, -- chases in this chain so far
		chainDamage: number?, -- of the chain that ends now, if nothing has told it yet
		onEnd: ((won: boolean) -> boolean)?, -- true if it plays the closing music
		onPassive: ((unitId: string) -> ())?,
		onHit: ((by: Actor.Actor, target: Actor.Actor, hit: Event, combo: number) -> ())?,
		prey: { [string]: Actor.Actor }, -- whom each hunter is after, by its unit id
		skins: { [string]: Sprites.Skin }, -- by unit id, "A1"
		during: (() -> ())?, -- lets go of the effects of the move playing now,
		ahead: (() -> ())?, -- and of the next one
	},
	Player
))

local BEAT_START = {
	ACTION_CAST = true,
	CHASE_TRIGGERED = true,
	COUNTERATTACK_TRIGGERED = true,
	ECHO_TRIGGERED = true,
	TEAM_FINISH = true,
}
local BEAT_END = {
	TURN_START = true,
	TURN_END = true,
	CHAIN_END = true,
	BATTLE_END = true,
	ROUND_START = true,
	FORM_ENDED = true,
	PHASE_STARTED = true,
	FIELD_TRIGGERED = true,
}

function Player.new(clock: Clock.Clock, stage: Stage.Stage, hud: Hud.Hud, fx: Fx.Fx, sfx: Sfx.Sfx): Player
	local self = setmetatable({
		clock = clock,
		stage = stage,
		hud = hud,
		fx = fx,
		sfx = sfx,
		stats = BattleStats.new(),
		shot = nil :: Shot?,
		starter = nil :: Actor.Actor?,
		team = {},
		cutscenes = true,
		unstage = nil :: (() -> ())?,
		finalHit = nil :: Event?,
		actors = {},
		pets = {},
		combo = 0,
		lastCaster = nil :: Actor.Actor?,
		hitting = nil :: Actor.Actor?,
		quietUntil = 0,
		immuneAt = {},
		clangAt = -1,
		boonAt = {},
		critBeat = nil :: Beat?,
		critOn = {},
		favored = nil :: string?,
		clones = {},
		tallies = {},
		callouts = Callouts.new(clock, stage, function(x, half)
			return hud:floor(x, half, true)
		end),
		links = 0,
		chainDamage = nil :: number?,
		onEnd = nil :: ((boolean) -> boolean)?,
		onPassive = nil :: ((unitId: string) -> ())?,
		onHit = nil :: ((Actor.Actor, Actor.Actor, Event, number) -> ())?,
		prey = {},
		skins = {},
		during = nil :: (() -> ())?,
		ahead = nil :: (() -> ())?,
	}, Player)
	fx.front = stage.numbers
	table.insert(clock.onStep, function()
		for _, actor in self.actors do
			actor:updateFrame()
		end
		for _, clone in self.clones do
			clone:updateFrame()
		end
		for _, pet in self.pets do
			pet:update()
		end
		self:aimCamera()
		self:clearBars()
		self.callouts:update()
	end)
	local rush = Rush.new(clock, stage, sfx)
	table.insert(clock.onStep, function()
		local yours = hud.acting ~= nil and string.sub(hud.acting, 1, 1) == "A"
		rush:update(if yours then hud.comboValue else 0, hud.combo.Visible and hud.words.Visible)
	end)
	-- Units spread out on wider screens, so follow the screen when it changes.
	stage:whenFit(function()
		for _, actor in self.actors do
			local waiting = (actor.pos - actor.home).Magnitude < 1
			actor.home = stage:home(actor.info.side, actor.info.slot, actor:height())
			if waiting then
				actor:teleport(actor.home)
			end
		end
		for side, pet in self.pets do
			pet:place(stage, side)
		end
	end)
	return self
end

function Player.pause(self: Player, seconds: number)
	self.clock:wait(seconds)
end

-- Keeps the followed units in shot, however far apart they are.
function Player.aimCamera(self: Player)
	local shot = self.shot
	if not shot then
		self.stage:look()
		return
	end
	local center, zoom = shot.a.pos, shot.zoom
	if shot.aside then
		center += Vector2.new(shot.a.facing * ASIDE / zoom, 0)
	end
	if shot.b then
		center = center:Lerp(shot.b.pos, 0.4)
		zoom = math.min(zoom, Theme.CANVAS.X / (math.abs(shot.a.pos.X - shot.b.pos.X) + 280))
	end
	self.stage:look(center - Vector2.new(0, 60), zoom)
end

-- Close shots push the fighters' health bars under the buttons: those come down to where
-- they can be read, with room for one callout above.
function Player.clearBars(self: Player)
	local stage, zoom = self.stage, self.stage.view.zoom
	local hitting = self.hitting
	for _, actor in self.actors do
		local close = false
		if hitting and actor == self.lastCaster and actor ~= hitting then
			local apart = actor.pos - hitting.pos
			close = math.abs(apart.X) < BAR_WIDTH and math.abs(apart.Y) < 60 and (actor.pos - actor.home).Magnitude > 20
		end
		actor:setClose(close)
		if actor.overlay.Visible then
			local at = stage:toScreen(actor:barTop())
			local floor = self.hud:floor(at.X, BAR_HALF * zoom)
			actor:lowerBar(if at.Y < floor - BAR_SLACK then (floor + CALLOUT - at.Y) / zoom else 0)
		end
	end
end

-- Floating words over a unit.
function Player.callout(self: Player, actor: Actor.Actor, text: string, color: Color3?, glyph: string?)
	self.callouts:add(actor, text, color, glyph)
end

---------------------------------------------------------------------------
-- Director API used by Templates
---------------------------------------------------------------------------

-- Spot right in front of the target, on the caster's side.
function Player.front(_self: Player, caster: Actor.Actor, target: Actor.Actor, distance: number): Vector2
	return target.pos - Vector2.new(caster.facing * distance, 0)
end

function Player.behind(_self: Player, caster: Actor.Actor, target: Actor.Actor, distance: number): Vector2
	return target.pos + Vector2.new(caster.facing * distance, 0)
end

function Player.hitCount(_self: Player, beat: Beat): number
	local n = 0
	for _, e in beat.hits do
		n = math.max(n, e.hitIndex or 1)
	end
	return n
end

function Player.recipients(self: Player, beat: Beat): { Actor.Actor }
	local seen, out = {}, {}
	for _, e in beat.after do
		local id = e.target
		if id and self.actors[id] and not seen[id] then
			seen[id] = true
			table.insert(out, self.actors[id])
		end
	end
	return out
end

function Player.dim(self: Player, to: number, duration: number)
	local dim = self.stage.dim
	local from = 1 - dim.BackgroundTransparency
	self.clock:animate(duration, "linear", function(a)
		dim.BackgroundTransparency = 1 - (from + (to - from) * a)
	end)
end

function Player.returnHome(_self: Player, actor: Actor.Actor)
	if not actor.alive then
		return
	end
	if (actor.pos - actor.home).Magnitude < 1 then
		actor:teleport(actor.home) -- on a very slow frame, a run may have been about to start
		actor:setLook(actor.facing)
		actor:setPose("IDLE")
		return
	end
	actor:setLook(-actor.facing)
	actor:setPose("DASH")
	actor:moveTo(actor.home, 0.18, "outQuad", function()
		actor:setLook(actor.facing)
		actor:setPose("IDLE")
	end)
end

-- A temporary copy of a unit (smoke clones). The template destroys it.
function Player.spawnClone(self: Player, actor: Actor.Actor, pos: Vector2): Actor.Actor
	local clone = Actor.new(self.clock, self.stage.world, self.stage.overlays, actor.info, pos)
	clone.overlay.Visible = false
	for i = #self.clones, 1, -1 do
		if not self.clones[i].root.Parent then
			table.remove(self.clones, i)
		end
	end
	table.insert(self.clones, clone)
	return clone
end

local function revertStaging(sheet: Sprites.Sheet): MoveStaging.Staging
	return MoveStaging[`{sheet.sheetId}_revert`] or {}
end

-- A unit changes back to itself, if its art shows how. It has to be home by then.
function Player.playRevert(self: Player, actor: Actor.Actor)
	local motion = actor.motion
	if motion and not motion.cancelled then
		self.clock:await(motion)
	end
	local sheet = actor.sprite
	local clip: MoveClip.Clip? = if sheet then sheet.moves.REVERT else nil
	if sheet and clip then
		local staging = revertStaging(sheet)
		self.sfx:play("dash")
		actor:playClip(clip)
		self.fx:attach(actor, clip, {}, staging.effects or {}, nil, {})
		self.clock:wait(MoveClip.duration(clip))
	end
	if clip and actor.clip == clip then
		actor:setPose("IDLE") -- first: its own sheet has no frames for the change
	end
	actor:setForm(nil)
	self.hud:setForm(actor.info.id, nil)
end

-- What a unit's own art shows when it dodges: the effect of its Skill that is staged for it.
local function dodgeEffect(actor: Actor.Actor): string?
	local sheet = actor.sprite
	if not sheet then
		return nil
	end
	local staging = MoveStaging[`{sheet.sheetId}_skill`] or MoveStaging[`{actor.info.defId}_skill`]
	for effect, placement in if staging then staging.effects or {} else {} do
		if placement.at == "DODGE" and sheet.effects[effect] then
			return effect
		end
	end
	return nil
end

-- Units that dodge the move vanish as it lands, for `seconds` and a moment more.
-- Runs once per beat.
function Player.showDodges(self: Player, beat: Beat, seconds: number?)
	for _, e in beat.dodges do
		local actor = self.actors[e.target]
		actor:setStatus("DODGE", false)
		self.sfx:play("dodge")
		self:callout(actor, "DODGE!", Color3.fromRGB(150, 230, 255), "DODGE")
		local middle = actor.pos - Vector2.new(0, 48)
		local effect = dodgeEffect(actor)
		if effect then
			self.fx:once(actor, effect, middle)
		else
			self.fx:poof(middle)
		end
		self.clock:animate((seconds or 0) + 0.3, "linear", function(a)
			actor.root.Visible = a >= 1
		end)
	end
	table.clear(beat.dodges)
end

-- Plays an Ult's own sound so that its blow lands in `seconds` of battle time. The wind-up is in
-- the file: it starts early, or is cut short when there is no time for it.
function Player.soundBlow(self: Player, beat: Beat, seconds: number)
	local cue = beat.blow
	if not cue then
		return
	end
	beat.blow = nil
	local early = seconds / self.clock.timeScale - self.sfx:lead(cue) -- sounds don't speed up with the battle
	if early <= 0 then
		self.sfx:play(cue, 1, -early)
		return
	end
	task.spawn(function()
		self.clock:wait(early * self.clock.timeScale)
		self.sfx:play(cue)
	end)
end

-- What the first hit of a move does to Freeze, Sleep and Mark. Runs once per beat.
function Player.showBroken(self: Player, beat: Beat)
	for _, e in beat.broken do
		self:handle(e)
	end
	table.clear(beat.broken)
end

-- Somebody's Lifeline takes a blow: whoever tied it swaps a rock into the patient's place. Waits
-- until the rock stands there; the blow then cracks it, and the patient is back a moment later.
function Player.playRescue(self: Player, e: Event)
	local patient, by = self.actors[e.target], self.actors[e.by]
	patient:setStatus("LIFELINE", false)
	local sheet = if by then by.sprite else nil
	local clip: MoveClip.Clip? = if sheet then sheet.moves.RESCUE else nil
	local swap, back = 0.15, 0.2
	self.sfx:play("dodge")
	if by and sheet and clip then
		local staging: MoveStaging.Staging = MoveStaging[`{sheet.sheetId}_rescue`] or {}
		-- He can't gesture while he is the patient, or down.
		if by ~= patient and by.pose == "IDLE" then
			by:playClip(clip)
			self.fx:attach(by, clip, { patient }, staging.effects or {}, nil, {})
			self.clock:animate(MoveClip.duration(clip), "linear", function(a)
				if a >= 1 and by.clip == clip then
					by:setPose("IDLE")
				end
			end)
		else
			self.fx:once(by, "rock", patient.pos - Vector2.new(0, 36), 0.57)
		end
	end
	self.clock:wait(swap)
	self:callout(patient, "SAVED!", Theme.STATUS.LIFELINE.color, "LIFELINE")
	self.clock:animate(back, "linear", function(a)
		patient.root.Visible = a >= 1
	end)
end

-- A clip of its own that some units have for the moment their passive answers.
function Player.playReaction(self: Player, actor: Actor.Actor)
	local clip: MoveClip.Clip? = if actor.sprite then actor.sprite.moves.REACT else nil
	if not clip or not actor.alive or actor.pose ~= "IDLE" then
		return
	end
	actor:playClip(clip)
	self.fx:attach(actor, clip, { actor }, {}, nil, {})
	self.clock:animate(MoveClip.duration(clip), "linear", function(a)
		if a >= 1 and actor.clip == clip then
			actor:setPose("IDLE")
		end
	end)
end

-- Plays every hit with this hitIndex (several targets for AoE moves). Only the
-- heavy hit of a move freezes the screen; light hits stay quick.
function Player.playHits(self: Player, beat: Beat, index: number, heavy: boolean?)
	if heavy then
		self:soundBlow(beat, 0)
	end
	local crit, final = false, false
	self:showBroken(beat)
	for _, e in beat.hits do
		if e.type == "ALLY_RESCUED" and (e.hitIndex or 1) == index then
			self:playRescue(e)
		end
	end
	for _, e in beat.hits do
		if (e.hitIndex or 1) == index then
			self:applyHit(beat, e)
			crit = crit or e.isCrit == true
			final = final or e == self.finalHit
		end
	end
	-- Every hit of a combo sounds a little higher than the last.
	local pitch = Sfx.climb(self.combo)
	self.sfx:play(if heavy then "heavy" else "hit", pitch)
	if crit and (heavy or index == 1) then
		self.sfx:play("crit", pitch)
	end
	if final then
		self:finalBlow(self.actors[(self.finalHit :: Event).target])
	elseif heavy then
		local finish = beat.kind == "TEAM_FINISH"
		self.clock:hitstop(if finish then 0.06 elseif crit then 0.11 else 0.08)
		self.stage:shake(if finish then 18 elseif crit then 12 else 9)
	else
		self.stage:shake(if crit then 3 else 1.5)
	end
end

-- The hit that wins the battle: slow motion, close in on the loser.
function Player.finalBlow(self: Player, actor: Actor.Actor)
	self.finalHit = nil
	self.sfx:play("ko")
	self.quietUntil = self.clock.real + FINAL_QUIET
	self.stage:shake(14)
	-- When the enemies win, the one who did it stays in the picture.
	self.shot = if actor.info.side == "B" then { a = actor, b = nil, zoom = 1.7 } else nil
	self.fx:screenFlash(Color3.new(1, 1, 1), 0.35, 0.12)
	self.clock:hitstop(0.12)
	self.clock:slowMotion(0.22, 1.5)
end

-- Where a damage number goes that belongs at `at`: beside the HP if it would rise over them,
-- so both can be read.
function Player.numberSpot(self: Player, actor: Actor.Actor, at: Vector2): Vector2
	local bar = actor:barTop().Y + actor.lowered
	local covers = at.Y > bar and at.Y - NUMBER_RISE < bar + BAR_HEIGHT + actor.chipsHeight
	if not covers then
		return at
	end
	local off = self.stage:toScreen(at).X - Theme.CANVAS.X / 2
	return at + Vector2.new(if off > 0 and off < NUMBER_NEAR then NUMBER_RIGHT else -NUMBER_LEFT, 0)
end

function Player.tally(self: Player, actor: Actor.Actor): Fx.Tally
	local tally = self.tallies[actor]
	if not tally then
		tally = self.fx:tally()
		self.tallies[actor] = tally
	end
	return tally
end

function Player.closeTallies(self: Player)
	for _, tally in self.tallies do
		tally:close()
	end
	table.clear(self.tallies)
end

-- The first critical hit a move lands on somebody cuts through them, whoever drew the move.
function Player.critImpact(self: Player, beat: Beat, target: Actor.Actor, impact: Vector2)
	if self.critBeat ~= beat then
		self.critBeat = beat
		table.clear(self.critOn)
	end
	if self.critOn[target] or beat.kind == "TEAM_FINISH" then -- that one blows everything up anyway
		return
	end
	self.critOn[target] = true
	self.fx:slash(impact, beat.caster.facing * -35, 130, Theme.CRIT)
	self.fx:burst(impact, { Theme.CRIT, CRIT_SPARK, Color3.new(1, 1, 1) }, {
		count = 9,
		speed = 460,
		life = 0.35,
		size = 9,
	})
end

-- `beat` is nil for hits that aren't part of a move: a pet's.
function Player.applyHit(self: Player, beat: Beat?, e: Event)
	if e.type == "ALLY_RESCUED" then
		return -- the rock took it (playRescue)
	end
	if e.type == "GUARD_REDIRECT" then
		local guardian = self.actors[e.guardian]
		guardian:setHp(e.hp)
		if (e.shieldAbsorbed or 0) > 0 then
			guardian:setShield(math.max(0, guardian.shield - e.shieldAbsorbed))
		end
		guardian:flash()
		self:tally(guardian):add(self:numberSpot(guardian, guardian.pos - Vector2.new(0, 110)), e.damage, "glance")
		return
	end
	local target = self.actors[e.target]
	target:setHp(e.hp)
	if (e.shieldAbsorbed or 0) > 0 then
		target:setShield(math.max(0, target.shield - e.shieldAbsorbed))
	end
	target:flash()
	local lying = target.pose == "KNOCKDOWN" or target.pose == "KO"
	local impact = target.pos - Vector2.new(0, if lying then 20 else 55)
	-- Moves with their own art bring their own impact effects.
	if not beat or not beat.clip then
		self.fx:spark(impact, if e.isCrit then Theme.CRIT else Color3.new(1, 1, 1), if e.isCrit then 34 else 24)
	end
	if beat and e.isCrit then
		self:critImpact(beat, target, impact)
	end
	local finish = beat ~= nil and beat.kind == "TEAM_FINISH"
	self:tally(target):add(
		self:numberSpot(target, impact - Vector2.new(0, 30)),
		e.damage,
		if finish then "finish" elseif e.isCrit then "crit" elseif e.isGlancing then "glance" else "damage"
	)
	if e.capped then
		self:callout(target, "TOO TOUGH!", Theme.GLANCE)
	end
	if target.pose == "IDLE" then
		target:setPose("HURT")
		self.clock:animate(0.12, "linear", function(a)
			if a >= 1 and (target.pose :: string) == "HURT" then
				target:setPose("IDLE")
			end
		end)
	end
	if not beat then
		return
	end
	if target == beat.primary then
		self.combo += 1
		self.hud:setCombo(self.combo)
		self.callouts:update() -- a hitstop may hold everything right now
	end
	if self.onHit then
		self.onHit(beat.caster, target, e, self.combo)
	end
end

-- Raises the counter to what the log says. Hits that were left when their target went down count
-- for the chain, its star and the best combo, but never land on the screen.
function Player.catchUp(self: Player, comboCount: number?)
	if comboCount and comboCount > self.combo then
		self.combo = comboCount
		self.hud:setCombo(comboCount)
	end
end

-- A hit that belongs to no move: of a passive, a boss phase or the battlefield.
function Player.looseHit(self: Player, e: Event)
	local actor = self.actors[e.target or e.guardian]
	actor:setHp(e.hp)
	if (e.shieldAbsorbed or 0) > 0 then
		actor:setShield(math.max(0, actor.shield - e.shieldAbsorbed))
	end
	actor:flash()
	local middle = actor.pos - Vector2.new(0, 55)
	self.fx:spark(middle, Color3.new(1, 1, 1), 24)
	self.fx:number(middle - Vector2.new(0, 30), e.damage, "damage")
	self.sfx:play("hit")
	if e == self.finalHit then
		self:finalBlow(actor)
	end
	self:pause(0.12)
end

-- Lands all hits, spaced `spacing` seconds apart.
function Player.strike(self: Player, beat: Beat, spacing: number)
	local n = self:hitCount(beat)
	for i = 1, n do
		self:playHits(beat, i, i == n)
		if i < n then
			self.clock:wait(spacing)
		end
	end
end

-- Moves a unit into its combo-state position (launched, popped, slammed, blasted).
function Player.applyComboState(self: Player, target: Actor.Actor, state: string, by: Actor.Actor?): any
	target:setComboState(state)
	local x = target.pos.X
	local ground = target.home.Y
	local away = if by then by.facing else -target.facing
	local offset = Theme.STATE_OFFSET[state]
	if state == "HIGH_FLOAT" or state == "LOW_FLOAT" then
		self.sfx:play("launch", if state == "HIGH_FLOAT" then 1 else 1.2)
		if self.shot then
			self.shot = { a = target, b = by, zoom = math.min(self.shot.zoom + 0.15, 1.6) }
		end
		local again = state == "HIGH_FLOAT" and target.airborne and target.pos.Y <= ground + offset.Y + 10
		target.airborne = true
		target:setPose("AIR")
		if again then -- already up there: thrown higher, then falls back to the same height
			return target:arcTo(Vector2.new(x, ground + offset.Y), 0.3, 60)
		end
		return target:moveTo(Vector2.new(x, ground + offset.Y), if state == "HIGH_FLOAT" then 0.16 else 0.1, "outQuad")
	elseif state == "KNOCKDOWN" then
		target.airborne = false
		target:setPose("KNOCKDOWN")
		self.sfx:play("slam")
		self.fx:ring(Vector2.new(x, ground), Color3.fromRGB(200, 180, 150), 70, 0.25)
		self.stage:shake(6)
		return target:moveTo(Vector2.new(x, ground), 0.1, "inQuad")
	else -- KNOCKBACK
		target.airborne = false
		target:setPose("KNOCKBACK")
		self.sfx:play("blast")
		self.stage:shake(4)
		local newX = math.clamp(x + away * offset.X, self.stage.safe.Min.X + 60, self.stage.safe.Max.X - 60)
		return target:moveTo(Vector2.new(newX, ground), 0.15, "outQuad")
	end
end

-- Who the move itself heals ("HEAL") or gives each status to; not what passives add afterwards.
function Player.affected(self: Player, beat: Beat): { [string]: { Actor.Actor } }
	local out: { [string]: { Actor.Actor } } = {}
	for _, e in beat.after do
		if e.type == "PASSIVE_TRIGGERED" or e.type == "ITEM_TRIGGERED" or e.type == "BOON_TRIGGERED" then
			break
		end
		local key = if e.type == "HEAL_APPLIED"
			then "HEAL"
			elseif e.type == "STATUS_APPLIED" or e.type == "STATUS_REFRESHED" then e.status
			else nil
		if key then
			out[key] = out[key] or {}
			table.insert(out[key], self.actors[e.target])
		end
	end
	return out
end

-- Shows one status of a beat (landed or blocked) ahead of its other results.
function Player.reveal(self: Player, beat: Beat, status: string)
	local rest = {}
	for _, e in beat.after do
		if e.status == status then
			self:handle(e)
		else
			table.insert(rest, e)
		end
	end
	beat.after = rest
end

-- Applies the non-hit results of a beat in log order (states, statuses, heals, deaths).
function Player.finish(self: Player, beat: Beat)
	self:showDodges(beat)
	for _, e in beat.after do
		if e.type == "COMBO_STATE_APPLIED" then
			local anim = self:applyComboState(self.actors[e.target], e.state, self.actors[e.by])
			self.hud:setLaunch(e.state)
			self.clock:await(anim)
		else
			self:handle(e)
		end
	end
	-- A heal between two hits was shown after both.
	for id, hp in beat.hp do
		self.actors[id]:setHp(hp)
	end
end

---------------------------------------------------------------------------
-- Event handling
---------------------------------------------------------------------------

function Player.clearPets(self: Player)
	for _, pet in self.pets do
		pet:destroy()
	end
	table.clear(self.hud.petPlates)
	table.clear(self.pets)
end

-- Takes everything written over the arena away for a moment, for a move that needs the room.
function Player.showWords(self: Player, visible: boolean)
	self.hud.words.Visible = visible
	self.stage.overlays.Visible = visible
	self.fx:numberLayer().Visible = visible
end

-- Frees the effects that were kept for moves, and ends the cutscene, if a battle was left in
-- the middle of one.
function Player.letGo(self: Player)
	if self.unstage then
		self.unstage()
	end
	local during, ahead = self.during, self.ahead
	self.during, self.ahead = nil, nil
	if during then
		during()
	end
	if ahead then
		ahead()
	end
end

function Player.setupUnits(self: Player, units: { Event }, pets: { [string]: Pet.Info })
	self:clearPets()
	self:letGo()
	self.stage:clearWorld()
	self:showWords(true)
	self.shot, self.finalHit, self.hitting = nil, nil, nil
	table.clear(self.team)
	table.clear(self.actors)
	table.clear(self.immuneAt)
	table.clear(self.boonAt)
	table.clear(self.prey)
	table.clear(self.clones)
	self.callouts:clear()
	for _, u in units do
		local info: Actor.Info = {
			id = u.id,
			defId = u.defId,
			side = u.side,
			slot = u.slot,
			name = u.name,
			element = u.element,
			hp = u.hp,
			maxHp = u.maxHp,
			skin = self.skins[u.id],
		}
		local sheet = Sprites.get(u.defId, info.skin)
		local home = self.stage:home(u.side, u.slot, if sheet then sheet.bodyHeight else nil)
		self.actors[u.id] = Actor.new(self.clock, self.stage.world, self.stage.overlays, info, home)
	end
	for side, info in pets do
		local pet = Pet.new(self.clock, self.stage, self.hud.root, side, info)
		self.pets[side] = pet
		self.hud.petPlates[side] = pet.plate
	end
	self.hud:setUnits(units :: any)
end

-- A pet does its thing as the battle starts. `rest` is everything it caused.
function Player.playPet(self: Player, e: Event, rest: { Event })
	local pet = self.pets[e.side]
	pet:hop()
	self.sfx:play("dash")
	-- A pet has a place for words over it, just like a unit.
	self:callout(pet :: any, Theme.shout(e.name), Theme.GOLD)
	self:pause(0.4)
	local struck = false
	for _, result in rest do
		if result.type == "HIT_LANDED" or result.type == "GUARD_REDIRECT" then
			self:applyHit(nil, result)
			struck = true
		elseif result.type == "MOVE_DODGED" then
			self:showDodges({ dodges = { result } } :: any)
		else
			self:handle(result)
		end
	end
	if struck then
		self.sfx:play("hit")
		self:closeTallies()
	end
	self:pause(0.6)
end

-- Safety net: anyone still out of position when a turn ends goes back to
-- neutral (the sim normally clears combo states as soon as the combo ends).
function Player.settle(self: Player)
	for _, actor in self.actors do
		if actor.alive and actor.comboState then
			actor:setComboState(nil)
			actor.airborne = false
			actor:setPose("IDLE")
			actor:moveTo(actor.home, 0.2, "outQuad")
		end
	end
end

-- A unit goes down: a word where it falls, a burst in its colours and a blow. Takes no time.
function Player.knockOut(self: Player, actor: Actor.Actor)
	local enemy = actor.info.side == "B"
	local feet = Vector2.new(actor.pos.X, actor.home.Y)
	local label = Theme.label(self.fx:numberLayer(), {
		Name = "KO",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(120, 34),
		Text = "KO!",
		TextSize = 30,
		TextColor3 = if enemy then Theme.GOLD else Theme.HP_ENEMY,
		ZIndex = 7,
	})
	local scale = Instance.new("UIScale")
	scale.Parent = label
	self.clock:animate(KO_SECONDS, "linear", function(a)
		local t = a * KO_SECONDS
		scale.Scale = 1 + math.max(0, 1 - t / 0.12) -- slams down, stands, rises away
		label.Position = UDim2.fromOffset(feet.X, feet.Y - 28 - 24 * a * a)
		label.TextTransparency = math.max(0, (a - 0.7) / 0.3)
		if a >= 1 then
			label:Destroy()
		end
	end)
	self.fx:ring(feet, actor.style.main, 90, 0.35)
	self.fx:burst(feet - Vector2.new(0, 24), actor.style.burst, {
		count = 16,
		speed = 420,
		life = 0.55,
		size = 10,
		gravity = 900,
		angle = -90,
		spread = 150,
	})
	if self.clock.real >= self.quietUntil then
		self.sfx:play("ko", if enemy then 1.25 else 0.85)
		self.stage:shake(8)
		self.quietUntil = self.clock.real + KO_QUIET
	end
end

local STATUS_ON = { STATUS_APPLIED = true, STATUS_REFRESHED = true }
local STATUS_OFF = { STATUS_EXPIRED = true, STATUS_CLEANSED = true, STATUS_DISPELLED = true, SHIELD_BROKEN = true }
-- How each of these ends when a hit lands.
local STATUS_BROKEN: { [string]: string } = { FREEZE = "SHATTER!", SLEEP = "WOKE UP!", MARK = "MARK HIT!" }
-- Statuses that are heard as they land.
local STATUS_SOUND: { [string]: string } = { FREEZE = "freeze", SLEEP = "sleep", MARK = "mark" }
local STATUS_LOST = { STATUS_CLEANSED = "CLEANSED", STATUS_DISPELLED = "STRIPPED", SHIELD_BROKEN = "SHIELD BROKEN" }

-- The end of a chain: hits and damage where the counter was. Yours lands with a heavy blow, the
-- lower the longer the chain.
function Player.payOff(self: Player, e: Event)
	local enemy = string.sub(e.target, 1, 1) == "A"
	self.hud:endChain(e.comboCount, self.chainDamage, enemy)
	if not enemy then
		self.sfx:play("heavy", math.max(0.7, 1.2 - e.comboCount * 0.025))
	end
end

-- Takes the chip off whoever this unit was after.
function Player.dropPrey(self: Player, hunter: string)
	local target = self.prey[hunter]
	if target then
		target:setStatus("PREY", false)
		self.prey[hunter] = nil
	end
end

-- What stops somebody is heard: a dull knock for a lost turn or move, a clang for what doesn't get
-- through, a crack for a shield. Buffs, BURN and POISON stay silent, or chains get noisy.
local STOPPED: { [string]: boolean } = { STUN = true, SILENCE = true, CHARM = true }
local SKIPPED: { [string]: string } = {
	STUN_SKIPPED_TURN = "mark",
	CHARM_SKIPPED_TURN = "mark",
	FREEZE_SKIPPED_TURN = "freeze",
	SLEEP_SKIPPED_TURN = "sleep",
}
local CLANG: { [string]: boolean } = { STATUS_BLOCKED = true, COMBO_STATE_BLOCKED = true, DAMAGE_BLOCKED = true }
local CLANG_GAP = 0.4 -- one move can be stopped in three ways, on four units

function Player.hearStop(self: Player, e: Event)
	local t = e.type
	if t == "STATUS_APPLIED" and STOPPED[e.status] then
		self.sfx:play("mark", 0.8)
	elseif SKIPPED[t] then
		self.sfx:play(SKIPPED[t], 0.8)
	elseif t == "SHIELD_BROKEN" then
		self.sfx:play("shatter")
	elseif CLANG[t] and self.clock.now - self.clangAt >= CLANG_GAP then
		self.clangAt = self.clock.now
		self.sfx:play("shield", 1.6)
	end
end

function Player.handle(self: Player, e: Event)
	local t = e.type
	self:hearStop(e)
	if t == "BATTLE_START" then
		self:setupUnits(e.units, e.pets or {})
		self.hud:setField(e.field)
	elseif t == "ROUND_START" then
		self.hud:setRound(e.round)
		for _, actor in self.actors do
			actor:countDownRounds()
		end
		self:pause(0.2)
	elseif t == "TURN_START" then
		self.favored = nil
		for id, actor in self.actors do
			actor:setActive(id == e.unit)
			actor:setTurn(e.bars[id] or 0)
		end
		self.hud:setRound(e.round, e.clock - e.round + 1)
		self.hud:startTurn(e.unit, e.bars, e.order)
		self.actors[e.unit]:countDownStatuses()
		self.combo, self.links = 0, 0
		table.clear(self.team)
		self:pause(0.15)
	elseif t == "COMBO_STATE_CLEARED" then
		local actor = self.actors[e.target]
		if not actor.alive then
			return
		end
		self.shot = nil
		self:pause(0.25) -- let the final launch / knockdown read before getting up
		actor:setComboState(nil)
		actor.airborne = false
		actor:setPose("IDLE")
		actor:moveTo(actor.home, 0.2, "outQuad")
		self:pause(0.15)
	elseif t == "STATUS_TICK" then
		local actor = self.actors[e.target]
		actor:setHp(e.hp)
		if (e.shieldAbsorbed or 0) > 0 then
			actor:setShield(math.max(0, actor.shield - e.shieldAbsorbed))
		end
		actor:flash()
		local info = Theme.STATUS[e.status]
		local middle = actor.pos - Vector2.new(0, 50)
		self.fx:burst(middle, { info.color, info.color:Lerp(Color3.new(1, 1, 1), 0.5) }, {
			count = 14,
			speed = 220,
			life = 0.45,
			size = 8,
		})
		self.stage:shake(3)
		self.fx:number(actor.pos - Vector2.new(0, 40), e.damage, if e.status == "BURN" then "burn" else "poison")
		self:callout(actor, string.upper(info.label), info.color)
		self.sfx:play(if e.status == "BURN" then "burn" else "poison")
		if e == self.finalHit then
			self:finalBlow(actor)
		end
		self:pause(0.45)
	elseif t == "HEAL_APPLIED" then
		local actor = self.actors[e.target]
		actor:setHp(e.hp)
		local healer = if self.favored == e.source then self.actors[e.source or ""] else nil
		local warden = if e.mend then self.actors[e.source or ""] else nil
		if warden and warden.sprite and warden.sprite.effects.expiry then
			-- His Shield ended: it sinks away if it lasted its time, and heals either way.
			self.fx:once(warden, if e.mend == "EXPIRED" then "expiry" else "heal", actor.pos - Vector2.new(0, 62))
		elseif healer and healer.sprite and healer.sprite.effects.expiry then
			self.fx:once(healer, "heal", actor.pos - Vector2.new(0, 62))
		elseif healer and healer.sprite and healer.sprite.effects.renew then
			self.fx:once(healer, "renew", actor.pos) -- healing from a passive has no move to show it
		elseif healer and healer.sprite and healer.sprite.effects.stitch then
			self.fx:once(healer, "stitch", actor.pos - Vector2.new(0, 56), 0.46)
		end
		if e.amount > 0 then
			self.fx:number(actor.pos - Vector2.new(0, 90), e.amount, "heal")
			self.sfx:play("heal")
		end
	elseif STATUS_ON[t] then
		local actor = self.actors[e.target]
		local source: any = self.actors[e.source or ""]
		local ally = self.actors[e.ally or ""]
		if e.source == "petA" or e.source == "petB" then
			source = self.pets[string.sub(e.source, -1)]
		end
		actor:setStatus(e.status, true, {
			turns = e.duration,
			stacks = e.stacks,
			value = e.value,
			sourceName = if source then source.info.name else nil,
			allyName = if ally then ally.info.name else nil,
		})
		if e.status == "SHIELD" then
			actor:setShield(e.value)
			self.sfx:play("shield")
		end
		local info = Theme.STATUS[e.status]
		if t == "STATUS_APPLIED" and STATUS_SOUND[e.status] then
			self.sfx:play(STATUS_SOUND[e.status])
		end
		if info and t == "STATUS_APPLIED" then
			self:callout(actor, string.upper(info.label), info.color, e.status)
		end
	elseif STATUS_OFF[t] then
		local actor = self.actors[e.target]
		actor:setStatus(e.status, false)
		if STATUS_LOST[t] then
			self:callout(actor, STATUS_LOST[t], Color3.fromRGB(220, 235, 255), e.status)
		end
	elseif t == "STATUS_SPENT" then
		local actor = self.actors[e.target]
		local status = actor.statuses[e.status]
		if status and e.stacks > 0 then
			status.stacks = e.stacks
			actor:drawStatuses()
		else
			actor:setStatus(e.status, false)
		end
	elseif t == "PREY_MARKED" then
		local hunter, target = self.actors[e.unit], self.actors[e.target]
		self:dropPrey(e.unit)
		self.prey[e.unit] = target
		target:setStatus("PREY", true, {
			turns = 0,
			stacks = e.stacks,
			value = e.bonus,
			sourceName = hunter.info.name,
		})
	elseif t == "BAR_CHANGED" then
		local actor = self.actors[e.target]
		actor:setTurn(e.bar)
		self.hud:moveTurn(e.target, e.bar, e.order)
		local up = e.amount > 0
		self:callout(
			actor,
			`TURN {if up then "+" else "-"}{math.floor(math.abs(e.amount) * 100 + 0.5)}%`,
			Theme.STATUS[if up then "SPEED_UP" else "SPEED_DOWN"].color,
			if up then "SPEED_UP" else "SPEED_DOWN"
		)
	elseif t == "FORM_STARTED" then
		local actor = self.actors[e.unit]
		actor:setForm(e.form)
		self.hud:setForm(e.unit, e.form)
		self:callout(actor, Theme.shout(e.name), actor.style.main)
	elseif t == "FORM_ENDED" then
		self:playRevert(self.actors[e.unit])
	elseif t == "HIT_LANDED" or t == "GUARD_REDIRECT" then
		self:looseHit(e)
	elseif t == "FIELD_TRIGGERED" then
		self.hud:setTitle(Theme.shout(e.name), Theme.MINT)
		self.hud:flashField()
		self.sfx:play("field")
		self.fx:screenFlash(Theme.MINT, 0.2, 0.4)
		for _, id in e.targets do
			local actor = self.actors[id]
			self.fx:ring(actor.pos, Theme.MINT, 44, 0.35)
		end
		self:pause(0.7)
	elseif t == "PHASE_STARTED" then
		local actor = self.actors[e.unit]
		self.shot = { a = actor, b = nil, zoom = 1.2, aside = true }
		self.hud:hideCombo()
		self.hud:setTitle(Theme.shout(e.name), Theme.HP_ENEMY:Lerp(Theme.GOLD, 0.35), ASIDE - 80)
		self.sfx:play("phase")
		self.stage:shake(8)
		self.fx:screenFlash(actor.style.main, 0.3, 0.35)
		self.fx:ring(actor.pos - Vector2.new(0, 50), actor.style.main, 120, 0.5)
		self.fx:burst(actor.pos - Vector2.new(0, 50), actor.style.burst, {
			count = 24,
			speed = 320,
			life = 0.6,
			size = 10,
		})
		self:pause(1)
		self.shot = nil
	elseif t == "UNIT_REVIVED" then
		local actor, by = self.actors[e.unit], self.actors[e.by]
		self.fx:trail(by.pos - Vector2.new(0, 60), actor.pos - Vector2.new(0, 40), Theme.HEAL, 10, 0.4)
		actor:revive(e.hp)
		self.hud:markAlive(e.unit)
		self:callout(actor, "BACK UP!", Theme.HEAL, "REGEN")
		self.sfx:play("revive")
		self.fx:ring(actor.pos, Theme.HEAL, 70, 0.4)
		self:pause(0.5)
	elseif t == "STATUS_BROKEN" then
		local actor, info = self.actors[e.target], Theme.STATUS[e.status]
		actor:setStatus(e.status, false)
		self:callout(actor, STATUS_BROKEN[e.status], info.color, e.status)
		if e.status ~= "SLEEP" then
			self.sfx:play(if e.status == "FREEZE" then "shatter" else "crit")
			self.fx:burst(actor.pos - Vector2.new(0, 50), { info.color, Color3.new(1, 1, 1) }, {
				count = if e.status == "FREEZE" then 26 else 12,
				speed = 340,
				life = 0.5,
				size = 10,
				gravity = 700,
			})
		end
	elseif t == "PASSIVE_TRIGGERED" then
		self.favored = e.unit
		self:callout(self.actors[e.unit], Theme.shout(e.name), Theme.GOLD)
		self:playReaction(self.actors[e.unit])
		if self.onPassive then
			self.onPassive(e.unit)
		end
	elseif t == "ITEM_TRIGGERED" then
		self:callout(self.actors[e.unit], Theme.shout(e.name), Color3.fromRGB(150, 225, 255))
	elseif t == "BOON_TRIGGERED" then
		-- Many boons answer to every chase; their name now and then is enough.
		local said = self.boonAt[e.boon]
		if not said or self.clock.now - said > 2.5 then
			self.boonAt[e.boon] = self.clock.now
			self:callout(self.actors[e.unit], Theme.shout(e.name), Color3.fromRGB(255, 150, 205))
		end
	elseif t == "STATUS_BLOCKED" or t == "COMBO_STATE_BLOCKED" or t == "DAMAGE_BLOCKED" then
		local actor = self.actors[e.target]
		local guard = if t == "DAMAGE_BLOCKED" then self.actors[e.by] else nil
		if guard then
			self.fx:trail(guard.pos - Vector2.new(0, 60), actor.pos - Vector2.new(0, 60), Theme.SHIELD, 8, 0.5)
			self:callout(guard, "PROTECTS!", Theme.SHIELD, "SHIELD")
		end
		-- One move can be stopped in three ways; saying so once is enough.
		local said = self.immuneAt[actor]
		if not said or self.clock.now - said > 0.4 then
			self:callout(actor, "IMMUNE", Color3.fromRGB(180, 220, 255), e.status or e.state or "SHIELD")
		end
		self.immuneAt[actor] = if t == "DAMAGE_BLOCKED" then self.clock.now else said
		local sheet = actor.sprite
		if t == "COMBO_STATE_BLOCKED" and sheet and sheet.effects.ripple then
			self.fx:once(actor, "ripple", actor.pos - Vector2.new(0, 56), 3) -- the barrier shows itself
		end
	elseif t == "STUN_SKIPPED_TURN" then
		local actor = self.actors[e.unit]
		self:callout(actor, "STUNNED", Theme.STATUS.STUN.color, "STUN")
		actor:setStatus("STUN", false)
		self:pause(0.4)
	elseif t == "CHARM_SKIPPED_TURN" then
		local actor = self.actors[e.unit]
		self:callout(actor, "CHARMED", Theme.STATUS.CHARM.color, "CHARM")
		actor:setStatus("CHARM", false)
		self:pause(0.4)
	elseif t == "FREEZE_SKIPPED_TURN" then
		local actor = self.actors[e.unit]
		self:callout(actor, "FROZEN", Theme.STATUS.FREEZE.color, "FREEZE")
		actor:setStatus("FREEZE", false)
		self:pause(0.4)
	elseif t == "SLEEP_SKIPPED_TURN" then
		local actor = self.actors[e.unit]
		self:callout(actor, "ASLEEP", Theme.STATUS.SLEEP.color, "SLEEP")
		local status = actor.statuses.SLEEP
		if e.turns and status then
			status.turns = e.turns
			actor:drawStatuses()
		else
			actor:setStatus("SLEEP", false)
		end
		self:pause(0.4)
	elseif t == "UNIT_DEFEATED" then
		self.actors[e.unit]:kill()
		self:dropPrey(e.unit)
		self.hud:markDead(e.unit)
		self:knockOut(self.actors[e.unit])
		self:pause(0.2)
	elseif t == "CHAIN_END" then
		self:payOff(e)
		self:pause(0.35)
	elseif t == "TURN_END" then
		self.actors[e.unit]:setTurn(e.bar)
		self.hud:endTurn(e.unit, e.bar)
		if self.clock.real >= self.clock.slowUntil then -- the final blow holds its shot
			self.shot = nil
		end
		self:spotlight(nil)
		self:settle()
		local caster = self.lastCaster
		if caster then
			self:returnHome(caster)
		end
		self:pause(0.25)
		self.hud:hideCombo()
	elseif t == "BATTLE_END" then
		self:pause(0.4)
		self.shot = nil
		local won = e.winner == "A"
		if not (self.onEnd and self.onEnd(won)) then
			self.sfx:play(if won then "victory" else "defeat")
		end
		self.hud:showResult(
			if e.winner == "A" then "VICTORY" elseif e.winner == "B" then "DEFEAT" else "DRAW",
			self.stats
		)
	end
end

---------------------------------------------------------------------------
-- Beats
---------------------------------------------------------------------------

local function moveName(moveId: string?): (string, string)
	local move = if moveId then Moves[moveId] else nil
	if move then
		return move.name, move.template or "MELEE_DASH_STRIKE"
	end
	return moveId or "?", "MELEE_DASH_STRIKE"
end

local NO_STAGING: MoveStaging.Staging = {}
-- A move that hits nobody has nowhere to run to.
local STAY: MoveStaging.Staging = { dim = 0.3 }

-- How a move is staged: its own entry, else the one of whoever the art is from. Borrowed
-- sheets know one or two moves, so their attack stands in for the rest.
local function stagingOf(unitId: string, move: any, sheet: Sprites.Sheet?, hits: boolean): MoveStaging.Staging
	local staging = if move then MoveStaging[`{unitId}/{move.id}`] or MoveStaging[move.id] else nil
	if staging or not move or not sheet then
		return staging or NO_STAGING
	end
	local owner = MoveStaging[`{sheet.sheetId}_{string.lower(move.slot)}`]
		or MoveStaging[`{sheet.sheetId}_attack`]
		or NO_STAGING
	return if hits or not (owner.dashIn or owner.travel) then owner else STAY
end

-- The clip for a move, or nil if a template plays it: one asked for by its staging, or
-- the move's own where the borrowed art has nothing drawn for that part of the kit.
local function clipOf(move: any, sheet: Sprites.Sheet?, staging: MoveStaging.Staging): MoveClip.Clip?
	if not move or not sheet or staging.template then
		return nil
	end
	local slot = staging.clip or move.slot
	if move.template and not sheet.drawn[slot] and not MoveStaging[move.id] then
		return nil
	end
	return sheet.moves[slot]
end

-- Some moves show their name on their own artwork.
local function hasTitle(beat: Beat): boolean
	for _, placement in beat.staging.effects or {} do
		if placement.titled then
			return true
		end
	end
	return false
end

-- A bigger fighter reaches farther with the same swing.
local function reach(staging: MoveStaging.Staging, times: number): MoveStaging.Staging
	if times == 1 then
		return staging
	end
	local out: any = table.clone(staging)
	out.distance = (staging.distance or 70) * times
	for _, key in { "glides", "blinks" } do
		local steps = {}
		for i, step in out[key] or {} do
			steps[i] = table.clone(step)
			steps[i].distance = if step.distance then step.distance * times else nil
		end
		out[key] = if out[key] then steps else nil
	end
	return out
end

function Player.buildBeat(self: Player, start: Event, rest: { Event }): Beat
	local casterId = start.caster or start.chaser or start.unit
	local primaryId = start.primary or start.target
	local name, template = moveName(start.moveId)
	local move = if start.moveId then Moves[start.moveId] else nil
	local sheet = self.actors[casterId].sprite
	local hits = false
	for _, e in rest do
		hits = hits or e.type == "HIT_LANDED" or e.type == "MOVE_DODGED"
	end
	local casterDef = self.actors[casterId].info.defId
	local staging = reach(stagingOf(casterDef, move, sheet, hits), Manifests.scaleOf(casterDef))
	local beat: Beat = {
		kind = start.type,
		caster = self.actors[casterId],
		primary = self.actors[primaryId],
		targets = {},
		moveName = name,
		trigger = start.trigger,
		title = if start.type == "ECHO_TRIGGERED" then Theme.shout(start.name) else nil,
		template = staging.template or template,
		moveId = start.moveId,
		clip = clipOf(move, sheet, staging),
		staging = staging,
		hits = {},
		after = {},
		dodges = {},
		broken = {},
		hp = {},
	}
	for _, id in start.targets or { primaryId } do
		table.insert(beat.targets, self.actors[id])
	end
	-- A shield that goes up between two hits (a last stand) shows after both, so it
	-- has to show what the later ones left of it.
	local shields: { [string]: Event } = {}
	for _, e in rest do
		local touched, hp: number? = e.target or e.guardian, e.hp
		if touched and hp then
			beat.hp[touched] = hp
		end
		if (e.type == "HIT_LANDED" or e.type == "GUARD_REDIRECT" or e.type == "ALLY_RESCUED") and not e.loose then
			table.insert(beat.hits, e)
			local shield = shields[e.target or e.guardian]
			if shield then
				shield.value = math.max(0, shield.value - (e.shieldAbsorbed or 0))
			end
		elseif STATUS_ON[e.type] and e.status == "SHIELD" then
			local shield = table.clone(e)
			shields[e.target] = shield
			table.insert(beat.after, shield)
		elseif e.type == "STATUS_BROKEN" and not e.loose then
			table.insert(beat.broken, e)
		elseif e.type == "MOVE_DODGED" then
			table.insert(beat.dodges, e)
		else
			table.insert(beat.after, e)
		end
	end
	return beat
end

function Player.spotlight(self: Player, beat: Beat?)
	for _, actor in self.actors do
		actor:setSpotlit(
			beat == nil or actor == beat.caster or actor == beat.primary or table.find(beat.targets, actor) ~= nil
		)
	end
end

-- Single-target attacks get a close shot that tightens as the chain goes on.
-- Moves that fill the screen need the whole arena.
function Player.frameBeat(self: Player, beat: Beat)
	local fills = #beat.targets > 1 or #beat.hits == 0
	for _, placement in beat.staging.effects or {} do
		fills = fills or placement.at == "SCREEN"
	end
	if fills then
		self.shot = nil
		return
	end
	local zoom = 1.12
	if beat.kind == "CHASE_TRIGGERED" then
		zoom = math.min(math.max(if self.shot then self.shot.zoom else 0, 1.25) + 0.04, 1.6)
	end
	self.shot = { a = beat.primary, b = beat.caster, zoom = zoom }
end

-- The whole team strikes every enemy at once (Battle/AllOut).
function Player.playFinish(self: Player, beat: Beat)
	self.hud:finishChain()
	self.shot = nil
	local heroes = {}
	for actor in self.team do
		if actor.alive then
			table.insert(heroes, actor)
			self.fx:ring(actor.pos, Theme.GOLD, 60, 0.3)
		end
	end
	table.sort(heroes, function(a: Actor.Actor, b: Actor.Actor)
		return a.info.slot < b.info.slot
	end)
	self:pause(0.15)
	if self.cutscenes and not self.stage.calm and #heroes > 0 then
		AllOut.cutscene(self, heroes, beat.targets)
	end
	local total = 0
	for _, e in beat.hits do
		total += e.damage or 0
	end
	AllOut.blast(self, beat.targets, total, function()
		self:playHits(beat, 1, true)
	end)
	self.quietUntil = math.max(self.quietUntil, self.clock.real + KO_QUIET) -- the blast was loud enough
	self:finish(beat)
end

function Player.playBeat(self: Player, beat: Beat)
	-- Support moves light everyone; attacks light only the fighters.
	self:spotlight(if #beat.hits > 0 then beat else nil)
	self.lastCaster = beat.caster
	self.favored = nil
	if beat.kind == "ACTION_CAST" or beat.kind == "CHASE_TRIGGERED" then
		self.team[beat.caster] = true
	end
	if beat.kind == "ACTION_CAST" or beat.kind == "COUNTERATTACK_TRIGGERED" then
		self.starter = beat.caster
		self.hud:clearChain()
	end
	local kind: string = beat.kind
	if kind == "TEAM_FINISH" then
		self:playFinish(beat)
		self:closeTallies()
		return
	end
	local move = if beat.moveId then Moves[beat.moveId] else nil
	if beat.kind == "ACTION_CAST" then
		if move and move.slot == "ULT" then
			self.sfx:play("ult")
			beat.blow = UltSounds.byMove[move.id]
			if #beat.hits == 0 and not beat.clip then
				self:soundBlow(beat, 0) -- a template with nothing to hit
			end
		end
		if not (beat.clip and hasTitle(beat)) then
			self:callout(beat.caster, beat.moveName)
		end
	elseif beat.kind == "CHASE_TRIGGERED" then
		self.links += 1
		self.sfx:play("chase", Sfx.link(self.links))
		self.hud:addLink((self.starter or beat.caster).info.id, beat.caster.info.id, beat.trigger :: string)
		self.hud:setBanner(`{string.upper(beat.caster.info.name)}  >>  {Theme.shout(beat.moveName)}`)
	elseif beat.kind == "ECHO_TRIGGERED" then
		local echoer = beat.caster
		self:callout(echoer, beat.title or beat.moveName, Theme.GOLD)
		if echoer.sprite and echoer.sprite.effects.bell then
			self.fx:once(echoer, "bell", echoer.pos - Vector2.new(0, 56), 2)
		end
		if self.onPassive then
			self.onPassive(echoer.info.id)
		end
		self:pause(0.25)
	elseif beat.kind == "COUNTERATTACK_TRIGGERED" then
		self.sfx:play("chase", 0.8)
		self:callout(beat.caster, "COUNTER!", Theme.STATUS.COUNTERATTACK.color, "COUNTERATTACK")
	end

	self:frameBeat(beat)
	if #beat.hits > 0 then
		self.sfx:play("dash")
	end

	-- Chasing its own launch, it is still on the run home, and arriving would end its new clip.
	local run = beat.caster.motion
	if run and not run.done and not run.cancelled and beat.caster.pose == "DASH" then
		self.clock:await(run)
		self:returnHome(beat.caster) -- there by now: this turns it round
	end

	self.hitting = if #beat.hits > 0 then beat.primary else nil
	Templates.play(self, beat)
	self.hitting = nil
	self:closeTallies()
end

-- The event that decides the battle, if this log ends it by defeat.
local function findFinalHit(events: { Event }): Event?
	local last = events[#events]
	if not last or last.type ~= "BATTLE_END" or last.reason ~= "DEFEAT" then
		return nil
	end
	local loser = nil
	for i = #events, 1, -1 do
		local e = events[i]
		if not loser then
			loser = if e.type == "UNIT_DEFEATED" then e.unit else nil
		elseif e.target == loser and e.hp == 0 then
			return e
		end
	end
	return nil
end

-- The index after the last event that belongs to the beat starting at `i`.
local function beatEnd(events: { Event }, i: number): number
	local j = i + 1
	while j <= #events and not BEAT_START[events[j].type] and not BEAT_END[events[j].type] do
		j += 1
	end
	return j
end

-- The effects that a move shows, the first one first.
local function effectsOf(clip: MoveClip.Clip?, staging: MoveStaging.Staging): { string }
	local events: { MoveClip.EffectEvent } = if clip then table.clone(clip.events) else {}
	table.sort(events, function(a: MoveClip.EffectEvent, b: MoveClip.EffectEvent)
		return a.first < b.first
	end)
	local names = {}
	for _, event in events do
		local placement = (staging.effects or {})[event.effect]
		if not placement or not (placement.hidden or placement.at == "DODGE") then
			table.insert(names, event.effect)
		end
	end
	return names
end

-- Starts painting the effects of the first move from event `i` on, while what comes before it
-- plays. Returns the index of that move. If the log ends with a player about to choose, it
-- is the Attack and Skill of the unit whose turn it is: an Ult has time until its first effect.
function Player.prepare(self: Player, events: { Event }, i: number): number
	local turn: Actor.Actor? = nil
	local releases: { () -> () } = {}
	local function hold(actor: Actor.Actor?, names: { string })
		local sheet = if actor then actor.sprite else nil
		if sheet and #names > 0 then
			table.insert(releases, Sprites.holdEffects(sheet, names))
		end
	end
	while i <= #events and not BEAT_START[events[i].type] do
		if events[i].type == "TURN_START" then
			turn = self.actors[events[i].unit]
		elseif events[i].type == "FORM_ENDED" then
			local actor = self.actors[events[i].unit]
			local sheet = actor.sprite
			local clip: MoveClip.Clip? = if sheet then sheet.moves.REVERT else nil
			if sheet and clip then
				hold(actor, effectsOf(clip, revertStaging(sheet)))
			end
		end
		i += 1
	end
	if i <= #events then
		local beat = self:buildBeat(events[i], table.move(events, i + 1, beatEnd(events, i) - 1, 1, {}))
		hold(beat.caster, effectsOf(beat.clip, beat.staging))
		for _, e in beat.dodges do
			local actor = self.actors[e.target]
			local effect = dodgeEffect(actor)
			hold(actor, if effect then { effect } else {})
		end
	elseif turn and turn.sprite then
		for _, slot in { "ATTACK", "SKILL" } do
			hold(turn, effectsOf(turn.sprite.moves[slot], NO_STAGING))
		end
	end
	local before = self.ahead
	self.ahead = function()
		for _, release in releases do
			release()
		end
	end
	if before then
		before() -- after the new ones are held: they are often the same
	end
	return i
end

-- Plays a whole log. Call from a thread spawned with task.spawn.
function Player.play(self: Player, events: { Event })
	for _, e in events do
		if e.type == "BATTLE_START" then
			self.stats = BattleStats.new()
		end
		self.stats:add(e)
	end
	self.finalHit = findFinalHit(events)
	local i = 1
	local prepared = 0 -- the last move whose effects were asked for
	while i <= #events do
		local e = events[i]
		if i > prepared and e.type ~= "BATTLE_START" then -- before that there are no units
			prepared = self:prepare(events, i)
		end
		if BEAT_START[e.type] then
			local j = beatEnd(events, i)
			self.during, self.ahead = self.ahead, nil
			prepared = self:prepare(events, j)
			self:playBeat(self:buildBeat(e, table.move(events, i + 1, j - 1, 1, {})))
			self:catchUp(e.comboCount)
			if self.during then
				self.during()
				self.during = nil
			end
			i = j
		elseif e.type == "PET_TRIGGERED" then
			local j = i + 1
			while j <= #events and events[j].type ~= "PET_TRIGGERED" and not BEAT_END[events[j].type] do
				j += 1
			end
			self:playPet(e, table.move(events, i + 1, j - 1, 1, {}))
			i = j
		else
			if e.type == "CHAIN_END" then
				self.chainDamage = ChainEnd.damageOf(events, i)
			end
			self:handle(e)
			i += 1
		end
	end
end

return Player
