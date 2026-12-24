--!strict
-- Which audio each sound plays, in battles and menus. `id` is the uploaded asset id of the file
-- with the same name in assets/sounds (made by make_sounds.py and make_story_sounds.py in tools/sound).
-- While it is 0, a sound that ships with Roblox stands in, at `standInSpeed`.

export type Entry = {
	id: number,
	volume: number,
	standIn: string,
	standInSpeed: number,
	lead: number?, -- seconds into the file before the blow lands (`go` in make_sounds.py)
}

local THUD = "rbxasset://sounds/action_jump_land.mp3"
local BOOM = "rbxasset://sounds/impact_explosion_03.mp3"
local JUMP = "rbxasset://sounds/action_jump.mp3"
local SPLASH = "rbxasset://sounds/impact_water.mp3"
local RISE = "rbxasset://sounds/action_get_up.mp3"
local FALL = "rbxasset://sounds/action_falling.ogg"
local TICK = "rbxasset://sounds/volume_slider.ogg"

local SoundIds: { [string]: Entry } = {
	hit = { id = 0, volume = 0.5, standIn = THUD, standInSpeed = 1.4 },
	heavy = { id = 0, volume = 0.55, standIn = BOOM, standInSpeed = 1.5 },
	crit = { id = 0, volume = 0.6, standIn = BOOM, standInSpeed = 2.4 },
	launch = { id = 0, volume = 0.4, standIn = JUMP, standInSpeed = 0.9 },
	slam = { id = 0, volume = 0.6, standIn = BOOM, standInSpeed = 1.1 },
	blast = { id = 0, volume = 0.35, standIn = BOOM, standInSpeed = 1.8 },
	dash = { id = 0, volume = 0.3, standIn = JUMP, standInSpeed = 1.6 },
	ult = { id = 0, volume = 0.65, standIn = RISE, standInSpeed = 0.6 },
	-- How an Ult lands; UltSounds says whose is which.
	ult_slash = { id = 0, volume = 0.7, standIn = BOOM, standInSpeed = 1.2, lead = 0.36 },
	ult_blast = { id = 0, volume = 0.7, standIn = BOOM, standInSpeed = 0.8, lead = 0.3 },
	ult_smash = { id = 0, volume = 0.75, standIn = BOOM, standInSpeed = 1, lead = 0.4 },
	ult_aura = { id = 0, volume = 0.55, standIn = RISE, standInSpeed = 0.8, lead = 0.55 },
	burn = { id = 0, volume = 0.35, standIn = SPLASH, standInSpeed = 2.2 },
	poison = { id = 0, volume = 0.3, standIn = SPLASH, standInSpeed = 1.5 },
	heal = { id = 0, volume = 0.4, standIn = RISE, standInSpeed = 1.6 },
	dodge = { id = 0, volume = 0.35, standIn = JUMP, standInSpeed = 2 },
	ko = { id = 0, volume = 0.75, standIn = BOOM, standInSpeed = 0.7 },
	tap = { id = 0, volume = 0.4, standIn = TICK, standInSpeed = 1 },
	confirm = { id = 0, volume = 0.35, standIn = TICK, standInSpeed = 1.5 },
	victory = { id = 0, volume = 0.5, standIn = RISE, standInSpeed = 1.2 },
	defeat = { id = 0, volume = 0.45, standIn = RISE, standInSpeed = 0.5 },
	chase = { id = 0, volume = 0.5, standIn = JUMP, standInSpeed = 1.3 },
	shield = { id = 0, volume = 0.5, standIn = RISE, standInSpeed = 1.9 },
	-- Battle: bosses with phases, the statuses of later chapters, a place's own rule
	phase = { id = 0, volume = 0.65, standIn = RISE, standInSpeed = 0.45 },
	freeze = { id = 0, volume = 0.45, standIn = SPLASH, standInSpeed = 2.7 },
	shatter = { id = 0, volume = 0.5, standIn = BOOM, standInSpeed = 2.8 },
	mark = { id = 0, volume = 0.4, standIn = THUD, standInSpeed = 1.9 },
	sleep = { id = 0, volume = 0.45, standIn = FALL, standInSpeed = 1.3 },
	field = { id = 0, volume = 0.5, standIn = RISE, standInSpeed = 0.8 },
	revive = { id = 0, volume = 0.5, standIn = RISE, standInSpeed = 1.4 },
	-- Menus
	back = { id = 0, volume = 0.35, standIn = TICK, standInSpeed = 0.75 },
	tab = { id = 0, volume = 0.35, standIn = TICK, standInSpeed = 1.2 },
	error = { id = 0, volume = 0.35, standIn = JUMP, standInSpeed = 0.6 },
	claim = { id = 0, volume = 0.4, standIn = RISE, standInSpeed = 1.3 },
	coins = { id = 0, volume = 0.35, standIn = TICK, standInSpeed = 2 },
	purchase = { id = 0, volume = 0.45, standIn = RISE, standInSpeed = 1.1 },
	levelup = { id = 0, volume = 0.45, standIn = RISE, standInSpeed = 1.5 },
	upgrade = { id = 0, volume = 0.5, standIn = BOOM, standInSpeed = 2 },
	levelcap = { id = 0, volume = 0.5, standIn = RISE, standInSpeed = 1.35 },
	breakthrough = { id = 0, volume = 0.55, standIn = BOOM, standInSpeed = 1.65 },
	awaken = { id = 0, volume = 0.6, standIn = RISE, standInSpeed = 0.75 },
	chapter = { id = 0, volume = 0.6, standIn = RISE, standInSpeed = 1.05 },
	-- Story scenes
	scene = { id = 0, volume = 0.4, standIn = RISE, standInSpeed = 1.8 },
	page = { id = 0, volume = 0.3, standIn = TICK, standInSpeed = 0.9 },
	talk = { id = 0, volume = 0.14, standIn = TICK, standInSpeed = 1.7 }, -- a few letters of a story scene
	-- Summoning
	charge = { id = 0, volume = 0.6, standIn = RISE, standInSpeed = 0.7 },
	reveal_rare = { id = 0, volume = 0.5, standIn = TICK, standInSpeed = 1.4 },
	reveal_epic = { id = 0, volume = 0.6, standIn = RISE, standInSpeed = 1.7 },
	reveal_legendary = { id = 0, volume = 0.8, standIn = RISE, standInSpeed = 1.2 },
	reveal_mythic = { id = 0, volume = 0.95, standIn = RISE, standInSpeed = 0.9 },
	-- Cosmetics for the 16-hit combo. The stand-ins only need to be told apart;
	-- upload the real ones before their products get Roblox ids.
	finisher_fanfare = { id = 0, volume = 0.5, standIn = RISE, standInSpeed = 2.4 },
	finisher_boom = { id = 0, volume = 0.6, standIn = BOOM, standInSpeed = 0.42 },
	finisher_power = { id = 0, volume = 0.55, standIn = FALL, standInSpeed = 2 },
	finisher_chimes = { id = 0, volume = 0.4, standIn = SPLASH, standInSpeed = 3.2 },
}

return SoundIds
