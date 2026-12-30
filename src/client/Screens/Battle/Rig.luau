--!strict
-- The battle stage and everything that draws on it (Battle/*), made once and
-- lent to the Battle screen. Between battles it waits off screen, so nothing is
-- built or left behind each time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Actor = require("../../Battle/Actor")
local Arenas = require("../../Battle/Arenas")
local Clock = require("../../Battle/Clock")
local Controls = require("../../Battle/Controls")
local CosmeticArt = require("../../UI/CosmeticArt")
local CosmeticFx = require("../../UI/CosmeticFx")
local Fx = require("../../Battle/Fx")
local Hud = require("../../Battle/Hud")
local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local Manifests = require("../../Battle/Manifests")
local Player = require("../../Battle/Player")
local Screen = require("../../App/Screen")
local SoundIds = require("../../Battle/SoundIds")
local Sprites = require("../../Battle/Sprites")
local Stage = require("../../Battle/Stage")
local Store = require("../../App/Store")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local WaveCrews = require(ReplicatedStorage.Shared.Data.WaveCrews)

export type Rig = {
	holder: Frame,
	clock: Clock.Clock,
	stage: Stage.Stage,
	hud: Hud.Hud,
	fx: Fx.Fx,
	player: Player.Player,
	controls: Controls.Controls,
}

local Rig = {}

local FINISHER_HITS = 16
local LOAD_TIME = 0.012 -- seconds of drawing sheets in one frame
-- Sounds the "impact" slider is for.
local IMPACTS = { "hit", "heavy", "crit", "launch", "slam", "blast", "ko", "ult_slash", "ult_blast", "ult_smash" }

-- How fast battles play: what the player chose last. Read from the save when the first
-- battle of a visit starts.
Rig.speed = 1
local speedKnown = false

-- 1x and 2x are free; 3x comes with its pass.
function Rig.topSpeed(): number
	return if Store.session.passes.PASS_SPEED_3X then 3 else 2
end

local made: Rig? = nil

local function build(): Rig
	local holder = Kit.group(nil :: any, { Name = "Arena", Size = UDim2.fromScale(1, 1) })
	local clock = Clock.new()
	local screen = Screen.current :: Screen.Mounted
	local stage = Stage.new(clock, {
		frame = holder,
		canvas = screen.canvas,
		scale = screen.scale,
		full = screen.gui,
		safe = screen.safe,
	})
	local hud = Hud.new(clock, stage)
	-- The stage picker is for the test bench (Battle/Demo).
	for _, button in { hud.backButton, hud.nextButton } do
		button.hit.Visible = false
	end
	hud.stageLabel.Visible = false
	local fx = Fx.new(clock, stage.fx, stage.hud, function()
		return stage.full.Width
	end)
	local sfx = Kit.Sound.sfx()
	local player = Player.new(clock, stage, hud, fx, sfx)
	local controls = Controls.new(clock, stage, sfx)
	hud.onChain = function(shown)
		controls.info.Visible = not shown
	end
	player.onEnd = Kit.Music.sting
	player.onPassive = function(unitId)
		controls:pulsePassive(unitId)
	end
	return {
		holder = holder,
		clock = clock,
		stage = stage,
		hud = hud,
		fx = fx,
		player = player,
		controls = controls,
	}
end

-- Skins (battle unit id -> cosmetic id), their glow and finishing colour, and
-- the finisher sound. Returns what is left to do once the units are there.
function Rig.wear(rig: Rig, skins: { [string]: string }): () -> ()
	local profile = Store.profile
	local worn: { [string]: string } = {}
	table.clear(rig.player.skins)
	for id, cosmeticId in skins do
		local skin = Kit.skin(cosmeticId)
		if skin then
			rig.player.skins[id] = skin
			worn[id] = cosmeticId
		end
	end
	local played = false
	rig.player.onHit = function(by: Actor.Actor, target: Actor.Actor, hit: any, combo: number)
		if combo < FINISHER_HITS then
			played = false
		elseif not played and by.info.side == "A" then
			played = true
			CosmeticFx.finisher(profile.equipped.FINISHER_SOUND)
		end
		local _, finish = CosmeticArt.colors(worn[by.info.id])
		if finish and hit.hp == 0 then
			local at = target.pos - Vector2.new(0, 50)
			rig.fx:burst(at, { finish, finish:Lerp(Color3.new(1, 1, 1), 0.5) }, {
				count = 26,
				speed = 340,
				life = 0.6,
				size = 10,
			})
			rig.fx:ring(at, finish, 110, 0.35)
		end
	end
	return function()
		for id, skin in worn do
			local actor = rig.player.actors[id]
			local inner, outer = CosmeticArt.colors(skin)
			if actor and inner and outer then
				local feet = Kit.group(actor.root, {
					Name = "SkinGlow",
					Position = UDim2.fromScale(0.5, 1),
					Size = UDim2.fromOffset(2, 2),
					ZIndex = 0,
				})
				CosmeticFx.glow(feet, 190, inner, outer)
			end
		end
	end
end

-- The skins of the player's own team.
local function ownSkins(): { [string]: string }
	local out = {}
	local slot = 0
	for _, unitId in Teams.active(Store.profile).slots do
		local unit = Store.profile.roster[unitId]
		if unit then
			slot += 1 -- empty slots close up, as in Snapshot.teamFromProfile
			out["A" .. slot] = unit.skin
		end
	end
	return out
end

-- Puts the stage on screen.
function Rig.mount(parent: Frame): Rig
	local rig = made or build()
	made = rig
	rig.holder.Parent = parent
	rig.stage:fit() -- the screen may have changed since
	return rig
end

-- What the player chose on Settings, also in the middle of a battle.
function Rig.applySettings(rig: Rig)
	local settings = Store.profile.settings
	rig.stage.calm = settings.reducedMotion
	rig.player.cutscenes = settings.teamCutscene
	for _, cue in IMPACTS do
		for _, voice in Kit.Sound.sfx().banks[cue].voices do
			voice.Volume = SoundIds[cue].volume * settings.impact
		end
	end
end

-- Clears the last battle and gets ready for one with the player's own team, or
-- a fixed one. Call the result once the units stand on the stage.
function Rig.reset(rig: Rig, stageId: string?, tint: { number }?, ownTeam: boolean): () -> ()
	rig.clock:reset() -- abandons any battle still playing
	rig.controls:cancel()
	rig.hud:reset()
	rig.player:letGo()
	rig.stage:clearWorld()
	table.clear(rig.player.actors)
	rig.controls:setActors({}) -- or the next reset looks for units that are gone
	rig.player:clearPets()
	if not speedKnown then
		speedKnown = true
		Rig.speed = tonumber(Store.profile.settings.battleSpeed) or 1
	end
	Rig.speed = math.min(Rig.speed, Rig.topSpeed()) -- a trial may have ended
	rig.clock.timeScale = Rig.speed
	Rig.applySettings(rig)
	if stageId then
		local wave = string.match(stageId, "^wave%-(%d+)$")
		rig.stage:setArena(
			Arenas.pick(stageId, if wave then WaveCrews.world(tonumber(wave) :: number) else nil),
			Arenas.color(stageId)
		)
	else
		rig.stage:clearArena()
	end
	-- Half way to white: the tint sets a mood, it doesn't repaint the place.
	rig.stage:setTint(if tint then Kit.Theme.toColor(tint):Lerp(Color3.new(1, 1, 1), 0.25) else Color3.new(1, 1, 1))
	if ownTeam then
		return Rig.wear(rig, ownSkins())
	end
	table.clear(rig.player.skins)
	rig.player.onHit = nil
	return function() end
end

-- Gets the art of a battle ready, and lets go of what the last one had. Yields when it
-- takes longer than a frame should, so the loading text keeps moving. `skins` as in
-- `wear`, if that is still to come.
function Rig.load(rig: Rig, ticket: Protocol.BattleTicket, skins: { [string]: string }?)
	local units: { [string]: string } = {}
	local art: { [string]: boolean } = {}
	for side, team in { A = ticket.teamA, B = ticket.teamB } :: { [string]: { any } } do
		for i, unit in team do
			units[side .. i] = unit.defId
			art[unit.defId] = true
			local form = Manifests.otherForm(unit.defId)
			if form then
				art[form] = true
			end
		end
	end
	Sprites.releaseExtras(art)
	Sprites.sweep((Screen.current :: Screen.Mounted).gui)
	local began = os.clock()
	local function rest()
		if os.clock() - began > LOAD_TIME then
			task.wait()
			began = os.clock()
		end
	end
	for id, defId in units do
		local skin = if skins then Kit.skin(skins[id]) else rig.player.skins[id]
		Actor.load(defId, skin, rest)
		Icons.load(defId)
		rest()
	end
end

-- Takes the stage off screen again.
function Rig.release(rig: Rig)
	Rig.reset(rig, nil, nil, false)
	rig.hud.onResult = nil
	rig.controls.auto = false
	rig.holder.Parent = nil
end

return Rig
