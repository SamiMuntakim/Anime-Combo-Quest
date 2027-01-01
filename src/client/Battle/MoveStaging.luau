--!strict
-- How each move with its own animation is staged: where the unit travels and
-- what happens around it. Frame timings, contact frames and attached effects
-- come from the unit's sprite data. Safe to tune by hand.

export type EffectPlacement = {
	-- Where it plays, if not on the caster:
	--   TARGETS: on the ground under every target
	--   AFFECTED: on the ground under everyone the move gives `by` to
	--   START: where the caster stood when the move began
	--   SCREEN: at a fixed spot on the canvas (`offset`), behind the fighters and never mirrored
	--   BEAM: stretched from the hand to the farthest target
	--   MEET: a rising track, from the caster to `offset` from the ground under the target
	--   DODGE: not during the move; it plays when the unit dodges something
	at: ("TARGETS" | "AFFECTED" | "START" | "SCREEN" | "BEAM" | "MEET" | "DODGE")?,
	by: string?, -- AFFECTED: a status, or "HEAL"
	offset: Vector2?, -- extra canvas pixels
	scale: number?, -- size multiplier (tracked and staged effects)
	fill: boolean?, -- grow with screens wider than the canvas (a panel as wide as the canvas)
	front: boolean?, -- draw a held effect in front of the body instead of behind it
	behind: boolean?, -- draw it behind the target (TARGETS) or behind the caster
	each: boolean?, -- thrown effects: one after the other to every target, not all to the main one
	air: boolean?, -- TARGETS: at the height of the target, and where it was when the effect began
	spread: { center: Vector2, amount: number }?, -- TARGETS: scatter by where the art puts it, around `center` (in the cell)
	hidden: boolean?, -- leave it out: borrowed art may bring one that says the wrong thing
	titled: boolean?, -- write the move's name on it (SCREEN panels with an empty title strip)
}

-- An instant teleport when a frame begins.
export type Blink = {
	frame: number,
	target: number?, -- which target to appear at (wraps round); the main target if unset
	center: boolean?, -- appear at the middle of all targets instead
	home: boolean?, -- or back at its own place, facing the enemy
	distance: number?, -- gap to the target, in canvas pixels
	behind: boolean?, -- appear on the far side, facing back
	height: number?, -- canvas pixels above the target
}

-- Movement while frames `first` to `last` play, to a point beside the main target, or beside
-- whatever the last blink went to.
export type Glide = {
	first: number,
	last: number,
	distance: number, -- gap to the target, in canvas pixels; negative is beyond it
	height: number, -- canvas pixels above the ground
	easing: ("linear" | "inQuad" | "outQuad")?,
}

export type Staging = {
	-- For art that isn't the unit's own:
	clip: string?, -- play the clip of this kit slot instead of the move's own
	template: string?, -- no clip at all, but one of Battle/Templates
	power: number?, -- size of what the template draws; default 1
	dashIn: boolean?, -- run up in the DASH pose before the clip starts
	travel: { number }?, -- { first, last } clip frames during which the unit closes in
	blinks: { Blink }?,
	glides: { Glide }?,
	drop: number?, -- `travel` ends this many canvas pixels below the target, to strike it from underneath
	land: number?, -- frame during which the unit alone drops to the ground
	dive: number?, -- frame during which the unit drops to the ground, taking an airborne target with it
	sink: { frame: number, height: number }?, -- a target floating higher sinks to this height during the frame
	diveLast: number?, -- the dive goes on until this frame ends, if longer than one frame
	diveDistance: number?, -- the dive closes in to this distance, instead of going straight down
	ghosts: { { number } }?, -- { first, last } frames that leave coloured afterimages
	blinkHome: boolean?, -- teleport home afterwards instead of running
	distance: number?, -- how far from the target it stops, in canvas pixels
	wide: number?, -- the camera shows the whole arena until this frame ends, for moves high above the target
	clear: { number }?, -- { first, last } frames without health bars, numbers, hit counter and banner in the way
	over: boolean?, -- drawn in front of the target even when above it
	dim: number?, -- how dark the arena gets
	reveal: { frame: number, status: string }?, -- this status shows up when `frame` begins, before the rest
	effects: { [string]: EffectPlacement }?,
}

local Look = require("./Worlds/Look")
local Worlds = require("./Worlds")

-- Borrowed art (Battle/Manifests) is staged like its owner's: a move without an entry here
-- takes the one of the owner's move in the same slot (Player.stagingOf). A key "unit/move" is
-- for a unit that has its own animation of a shared move. `distance` is
-- how far the weapon reaches in the contact frame.
local MoveStaging: { [string]: Staging } = {
	lightning_avenger_attack = { dashIn = true, distance = 88 },
	-- Charges at home, sprints on frame 5, palm lands on frame 6.
	lightning_avenger_skill = { travel = { 5, 5 }, distance = 74, dim = 0.45 },
	-- Dives at the downed target, then punch, sweep, knee and flying heel.
	lightning_avenger_chase = { travel = { 1, 1 }, distance = 60 },
	-- Never leaves his spot: the eye fills the arena, then black fire rises under every target.
	lightning_avenger_ult = {
		dim = 0.7,
		effects = {
			iris = { at = "SCREEN", offset = Vector2.new(426, 210), scale = 1.62 },
			pyre = { at = "TARGETS" },
		},
	},

	-- Throws from home; the sparks play where the knives land.
	yellow_flash_attack = {
		effects = { spark = { at = "TARGETS", offset = Vector2.new(0, -52) } },
	},
	yellow_flash_skill = {
		dim = 0.35,
		blinks = {
			{ frame = 3, distance = 78 },
			{ frame = 5, distance = 70, behind = true },
			{ frame = 8, distance = 84 },
		},
		blinkHome = true,
	},
	-- Appears beside the floating target with a kick, flips back off it, then drives it into
	-- the ground with the orb. The target sinks first and he
	-- stays beside it, as the top of the screen is behind the HUD.
	yellow_flash_chase = {
		dim = 0.35,
		blinks = { { frame = 3, distance = 92, height = -32 } },
		glides = {
			{ first = 3, last = 3, distance = 76, height = 38, easing = "outQuad" },
			{ first = 4, last = 7, distance = 132, height = 68, easing = "outQuad" },
			{ first = 8, last = 9, distance = 142, height = 76, easing = "outQuad" },
		},
		sink = { frame = 1, height = 60 },
		dive = 10,
		diveLast = 11,
		diveDistance = 40,
		ghosts = { { 2, 3 }, { 10, 11 } },
		effects = { blink = { at = "START" }, flash = { behind = true } },
		blinkHome = true,
	},
	-- Three passes through the enemy team, then one dive that hits everyone.
	yellow_flash_ult = {
		dim = 0.6,
		blinks = {
			{ frame = 6, target = 1, distance = 56 },
			{ frame = 7, target = 2, distance = 62 },
			{ frame = 9, target = 3, distance = 64 },
			{ frame = 11, center = true, distance = 40, height = 190 },
		},
		dive = 11,
		blinkHome = true,
		effects = { blast = { at = "TARGETS", offset = Vector2.new(0, -56) } },
	},

	-- Throws from home, closes in while drawing the sword, cuts on frame 5.
	crimson_crow_attack = {
		travel = { 4, 4 },
		distance = 84,
		effects = { spark = { at = "TARGETS", offset = Vector2.new(0, -52) } },
	},
	-- Crows swirl around him; they scatter when he dodges.
	crimson_crow_skill = {
		dim = 0.35,
		effects = { flock = { at = "START", front = true }, blackout = { at = "DODGE" } },
	},
	-- Appears above the floating target and kicks it into the ground.
	crimson_crow_chase = {
		dim = 0.35,
		blinks = { { frame = 2, distance = 36, height = 50 } },
		dive = 5,
		blinkHome = true,
		effects = { wingstep = { front = true } },
	},
	-- Never leaves his spot: the eye fills the sky, then shadows coil around the target.
	-- Drawn by tools/sprites/draw_nightmare.py.
	crimson_crow_ult = {
		dim = 0.75,
		effects = {
			iris = { at = "SCREEN", offset = Vector2.new(426, 134), titled = true },
			grasp_back = { at = "TARGETS", offset = Vector2.new(0, -52), behind = true },
			grasp_front = { at = "TARGETS", offset = Vector2.new(0, -52) },
		},
	},

	limitless_frost_attack = { dashIn = true, distance = 58 },
	-- Never moves: the gravity well opens behind the target, then erupts under it.
	limitless_frost_skill = {
		dim = 0.4,
		effects = {
			well = { at = "TARGETS", offset = Vector2.new(0, -52), behind = true, scale = 1.3 },
			collapse = { at = "TARGETS", scale = 1.2 },
		},
	},
	-- Floats up beside the launched target, blasts it away, then drops.
	limitless_frost_chase = {
		dim = 0.35,
		blinks = { { frame = 2, distance = 84 } },
		dive = 7,
		blinkHome = true,
	},
	-- The eye opens onto the void, red and blue merge at his hands, and the
	-- beam goes through the whole enemy team.
	limitless_frost_ult = {
		dim = 0.8,
		effects = {
			infinity = { at = "SCREEN", offset = Vector2.new(426, 142) },
			void = { at = "SCREEN", offset = Vector2.new(426, 204) },
			beam = { at = "BEAM" },
			nova = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 0.75 },
		},
	},

	-- Never moves: two flicks of the finger, and the cuts open on the target.
	shrine_tyrant_attack = {
		effects = {
			rend = {
				at = "TARGETS",
				offset = Vector2.new(0, -62),
				spread = { center = Vector2.new(144, 80), amount = 1 },
				scale = 2.2,
			},
			nick = {
				at = "TARGETS",
				offset = Vector2.new(0, -62),
				spread = { center = Vector2.new(144, 80), amount = 1 },
				scale = 1.6,
			},
		},
	},
	-- Draws an arrow of fire at home; it bursts three times where it lands.
	shrine_tyrant_skill = {
		dim = 0.45,
		effects = {
			arrow = { front = true },
			inferno = { at = "TARGETS", offset = Vector2.new(0, -66), scale = 1.25 },
		},
	},
	-- Appears beside the target at its height, shreds it, kicks it away, then drops.
	shrine_tyrant_chase = {
		dim = 0.35,
		blinks = { { frame = 1, distance = 82 } },
		land = 7,
		blinkHome = true,
	},
	-- The shrine rises behind him, and everyone in front of it is cut to pieces.
	shrine_tyrant_ult = {
		dim = 0.75,
		effects = {
			altar = { behind = true },
			cleave = {
				at = "TARGETS",
				offset = Vector2.new(0, -56),
				spread = { center = Vector2.new(136, 70), amount = 0.45 },
				scale = 1.3,
			},
		},
	},

	-- Stops well short: the arm does the rest.
	tidebreaker_attack = { dashIn = true, distance = 112 },
	tidebreaker_skill = { dashIn = true, distance = 62, dim = 0.3 },
	-- Springs up under the floating target: knee, then an uppercut that sends it higher.
	tidebreaker_chase = { travel = { 1, 2 }, distance = 34, drop = 70, land = 7 },
	-- Winds up at home, steps in, and the giant fist covers the last stretch.
	tidebreaker_ult = {
		travel = { 8, 10 },
		distance = 180,
		dim = 0.6,
		effects = { fist = { front = true }, blast = { scale = 1.4 } },
	},

	-- Blows a kiss from home; the crowned heart only appears if it charms.
	jade_empress_attack = {
		effects = { charm = { at = "AFFECTED", by = "CHARM", offset = Vector2.new(0, -94) } },
	},
	jade_empress_skill = {
		dim = 0.35,
		effects = { renew = { at = "AFFECTED", by = "HEAL" } },
	},
	-- Runs up to the blasted-away target and lifts it with her heel.
	jade_empress_chase = {
		travel = { 1, 3 },
		distance = 80,
		effects = { renew = { at = "AFFECTED", by = "HEAL" } },
	},
	-- Her gaze fills the arena, hearts bloom over whoever falls for it, then the vow shields the team.
	jade_empress_ult = {
		dim = 0.7,
		reveal = { frame = 8, status = "CHARM" },
		effects = {
			gaze = { at = "SCREEN", offset = Vector2.new(426, 204), scale = 1.45, fill = true },
			charm = { at = "AFFECTED", by = "CHARM", offset = Vector2.new(0, -94) },
			aegis = { at = "AFFECTED", by = "SHIELD", offset = Vector2.new(0, -62) },
		},
	},

	-- The blade reaches far: he stops well short of the target.
	black_wolf_attack = {
		dashIn = true,
		distance = 130,
		effects = { fracture = { at = "TARGETS", offset = Vector2.new(0, -52) } },
	},
	-- The same swing, with a burst on everyone it goes through.
	awakened_wolf_attack = {
		dashIn = true,
		distance = 130,
		effects = { fracture = { at = "TARGETS", offset = Vector2.new(0, -52) } },
	},
	-- Takes the pressure on the flat of the blade, drags it in, and levers the target into the air.
	black_wolf_skill = {
		travel = { 6, 7 },
		distance = 78,
		dim = 0.3,
		reveal = { frame = 4, status = "BRACE" },
		effects = { fracture = { at = "TARGETS", offset = Vector2.new(0, -52) } },
	},
	-- Kneels at home and fires the cannon in his arm.
	black_wolf_chase = {
		dim = 0.35,
		effects = { impact = { at = "TARGETS", offset = Vector2.new(0, -52), air = true } },
	},
	-- Becomes the wolf under the black sun, leaps in, and splits the ground under everyone.
	black_wolf_ult = {
		travel = { 10, 11 },
		distance = 130,
		dim = 0.7,
		effects = {
			eclipse = { behind = true },
			aura = { behind = true },
			cutin = { at = "SCREEN", offset = Vector2.new(426, 204), scale = 1.8 },
			smoke = { behind = true },
			rupture = { at = "TARGETS", offset = Vector2.new(0, -10) },
		},
	},
	-- The flames go out and the smoke takes the armor with it.
	awakened_wolf_revert = {
		effects = { douse = { behind = true }, smoke = { behind = true } },
	},

	-- Two thrusts, a needle of light at the point of each.
	light_hawk_attack = { dashIn = true, distance = 100 },
	awakened_hawk_attack = { dashIn = true, distance = 100 },
	-- Salutes at home. The feathers burst when he really slips a blow.
	light_hawk_skill = { dim = 0.35, effects = { burst = { at = "DODGE" } } },
	-- One gliding step in, runs the target through and rips the blade back out.
	light_hawk_chase = {
		travel = { 1, 2 },
		distance = 84,
		dim = 0.35,
		effects = {
			wing = { behind = true },
			pillar = { at = "TARGETS", offset = Vector2.new(0, -62) },
		},
	},
	-- Rises in a storm of feathers, comes down under the helm, thrusts three times up close, then
	-- steps back for the length of the lance.
	light_hawk_ult = {
		dim = 0.7,
		glides = {
			{ first = 15, last = 17, distance = 96, height = 0, easing = "inQuad" },
			{ first = 23, last = 24, distance = 168, height = 0, easing = "outQuad" },
		},
		effects = {
			aura = { behind = true },
			hawk = { behind = true },
			face = { at = "SCREEN", offset = Vector2.new(426, 204), scale = 1.6 },
			nova = { at = "TARGETS", offset = Vector2.new(0, -66) },
		},
	},
	-- The wings rise off him and break up.
	awakened_hawk_revert = {
		effects = {
			aura = { behind = true },
			hawk = { behind = true },
			burst_left = { behind = true },
			burst_right = { behind = true },
		},
	},

	oath_keeper_attack = { dashIn = true, distance = 84 },
	-- The Bride slams the ground under the enemy as his second cut lands.
	oathbound_keeper_attack = { dashIn = true, distance = 84, effects = { bride_slam = { behind = true } } },
	-- Walks up while he raises the horn; the last call lifts everyone it reaches.
	oath_keeper_skill = {
		travel = { 3, 4 },
		distance = 118,
		dim = 0.35,
		effects = { lift = { at = "TARGETS", offset = Vector2.new(0, -62) } },
	},
	oathbound_keeper_skill = {
		travel = { 3, 4 },
		distance = 96,
		dim = 0.35,
		effects = {
			lift = { at = "TARGETS", offset = Vector2.new(0, -62) },
			bride = { behind = true },
			bride_uppercut = { behind = true },
		},
	},
	-- Cuts his way through the floating target and only then clicks the sword shut: the marks burst.
	oath_keeper_chase = {
		dim = 0.35,
		sink = { frame = 1, height = 60 },
		glides = {
			{ first = 1, last = 2, distance = 84, height = 40, easing = "outQuad" },
			{ first = 3, last = 4, distance = 46, height = 56 },
			{ first = 5, last = 5, distance = -92, height = 24 },
			{ first = 6, last = 6, distance = -100, height = 0, easing = "outQuad" },
		},
		effects = {
			lines = { at = "TARGETS", offset = Vector2.new(0, -50), air = true, scale = 1.3 },
			burst = { at = "TARGETS", offset = Vector2.new(0, -50), air = true, scale = 1.5 },
		},
	},
	-- Kisses the ring, the Bride tears her way in behind him, and both cut through the whole team.
	oath_keeper_ult = {
		dim = 0.7,
		glides = { { first = 16, last = 18, distance = 100, height = 0, easing = "inQuad" } },
		effects = {
			aura = { behind = true },
			tear = { behind = true },
			bride_emerge = { behind = true },
			bride_ult = { behind = true },
			closeup = { at = "SCREEN", offset = Vector2.new(426, 204), scale = 1.6 },
			mark = { at = "TARGETS", offset = Vector2.new(0, -56) },
			shatter = { at = "TARGETS", offset = Vector2.new(0, -56), scale = 1.4 },
		},
	},
	-- Farewell: she folds up and drifts off, and the sword clicks shut.
	oathbound_keeper_revert = {
		effects = { bride_exit = { behind = true }, wisps = { behind = true } },
	},

	-- Flicks a pawn from home; it breaks on whoever it hits.
	midnight_regent_attack = {
		effects = { breakpiece = { at = "TARGETS", offset = Vector2.new(0, -52), air = true } },
	},
	-- The fork opens under the one he Charms, and a lock closes on each neighbor he Silences.
	midnight_regent_skill = {
		dim = 0.35,
		reveal = { frame = 9, status = "CHARM" },
		effects = {
			fork = { at = "AFFECTED", by = "CHARM", offset = Vector2.new(0, -60) },
			charm = { at = "AFFECTED", by = "CHARM", offset = Vector2.new(0, -94) },
			lock = { at = "AFFECTED", by = "SILENCE", offset = Vector2.new(0, -62) },
		},
	},
	-- Walks up and brings a knight down on the square the target floats over. He stays on the
	-- ground whatever its height: the knight lands level with his feet.
	midnight_regent_chase = {
		glides = { { first = 1, last = 3, distance = 100, height = 0, easing = "inQuad" } },
		dim = 0.3,
		sink = { frame = 4, height = 24 },
		clear = { 4, 7 },
		effects = { tile = { at = "TARGETS", offset = Vector2.new(0, -4), behind = true } },
	},
	-- The eye fills the arena, a board spreads under the target, and its king falls.
	midnight_regent_ult = {
		dim = 0.7,
		effects = {
			gaze = { at = "SCREEN", offset = Vector2.new(426, 204), scale = 1.9 },
			board = { at = "TARGETS", offset = Vector2.new(0, -12), behind = true },
			king = { at = "TARGETS", offset = Vector2.new(0, -49) },
			charm = { hidden = true }, -- drawn for the Charm this move once gave
		},
	},

	-- Three rounds from the fingertips, from home.
	blazing_fist_attack = {
		effects = { glint = { at = "TARGETS", offset = Vector2.new(0, -52), air = true } },
	},
	-- Motes drift from his palm and circle every enemy; he hides under his hat and snaps his fingers.
	-- When a hit passes through his body of fire, the flames whirl and he takes shape again.
	blazing_fist_skill = {
		dim = 0.4,
		effects = {
			firefly = {
				at = "TARGETS",
				offset = Vector2.new(0, -52),
				spread = { center = Vector2.new(100, 80), amount = 1 },
			},
			ignition = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.4 },
			reform = { at = "DODGE" },
		},
	},
	-- Springs up beside the downed target and fires down at it with both hands.
	blazing_fist_chase = {
		dim = 0.3,
		glides = {
			{ first = 1, last = 3, distance = 112, height = 36, easing = "outQuad" },
			{ first = 4, last = 6, distance = 120, height = 42 },
			{ first = 7, last = 7, distance = 126, height = 0, easing = "inQuad" },
		},
		clear = { 2, 7 },
		effects = { upburst = { at = "TARGETS", offset = Vector2.new(0, -20) } },
	},
	-- Turns to flame, rushes through the whole team, takes shape behind it and empties both hands
	-- into their backs.
	blazing_fist_ult = {
		dim = 0.65,
		glides = {
			{ first = 5, last = 6, distance = 170, height = 28, easing = "inQuad" },
			{ first = 7, last = 8, distance = -190, height = 36 },
		},
		blinks = { { frame = 9, center = true, behind = true, distance = 140 }, { frame = 14, home = true } },
		ghosts = { { 5, 8 } },
		effects = {
			closeup = { at = "SCREEN", offset = Vector2.new(426, 190), scale = 1.6 },
			flare = { each = true },
			ignition = { at = "TARGETS", offset = Vector2.new(0, -52) },
			supernova = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.5 },
		},
	},

	-- Steps in and lets three snakes out of his sleeve; the middle one bites first.
	venom_sage_attack = {
		travel = { 1, 2 },
		distance = 188,
		effects = { weaken = { at = "AFFECTED", by = "ATTACK_DOWN", offset = Vector2.new(0, -135) } },
	},
	-- A snake slips out of his cuff and coils round the ally.
	venom_sage_skill = {
		dim = 0.35,
		effects = { ward = { at = "AFFECTED", by = "SHIELD", offset = Vector2.new(0, -64) } },
	},
	-- Leaps up beside the floating target, binds it and slams it down with him.
	venom_sage_chase = {
		dim = 0.3,
		sink = { frame = 1, height = 48 },
		glides = {
			{ first = 1, last = 3, distance = 96, height = 48, easing = "outQuad" },
			{ first = 4, last = 5, distance = 78, height = 58 },
		},
		dive = 6,
		clear = { 2, 6 },
		effects = {
			crush = { at = "TARGETS", offset = Vector2.new(0, -20) },
			weaken = { at = "AFFECTED", by = "ATTACK_DOWN", offset = Vector2.new(0, -90) },
		},
	},
	-- Hides his face, then a flood of snakes pours over the whole team and carries what it drank home.
	venom_sage_ult = {
		dim = 0.65,
		glides = { { first = 5, last = 7, distance = 245, height = 0, easing = "inQuad" } },
		effects = {
			closeup = { at = "SCREEN", offset = Vector2.new(426, 190), scale = 1.6 },
			flood = { scale = 1.3 },
			drain = { at = "TARGETS", offset = Vector2.new(0, -62) },
			weaken = { at = "AFFECTED", by = "ATTACK_DOWN", offset = Vector2.new(0, -135) },
			recall = { behind = true },
			heal = { at = "AFFECTED", by = "HEAL", offset = Vector2.new(0, -62) },
		},
	},

	-- One long thrust. The shell only appears if the cut strips a buff during his Tide.
	tide_surgeon_attack = {
		dashIn = true,
		distance = 92,
		effects = { shell = { at = "AFFECTED", by = "SHIELD", offset = Vector2.new(0, -56) } },
	},
	-- Opens the dome round himself and closes the stitch over the patient.
	tide_surgeon_skill = {
		dim = 0.35,
		effects = {
			tide = { behind = true },
			stitch = { at = "AFFECTED", by = "HEAL", offset = Vector2.new(0, -56) },
		},
	},
	-- Never travels far: swaps a stone in under the target, which pops it up.
	tide_surgeon_chase = {
		travel = { 1, 2 },
		distance = 92,
		dim = 0.35,
		effects = {
			exchange = { at = "TARGETS", offset = Vector2.new(0, -46) },
			rock = { at = "TARGETS", offset = Vector2.new(0, -22) },
		},
	},
	-- A wave breaks over every ally, and the heart is tied to the weakest one.
	tide_surgeon_ult = {
		dim = 0.6,
		effects = {
			surge = { at = "AFFECTED", by = "HEAL", offset = Vector2.new(0, -62), scale = 0.75 },
			lifeline = { at = "AFFECTED", by = "LIFELINE", offset = Vector2.new(0, -62) },
		},
	},
	-- Not a move: his answer when a Lifeline saves somebody (Player.playRescue).
	tide_surgeon_rescue = {
		effects = {
			tide = { at = "TARGETS", offset = Vector2.new(0, -74), behind = true },
			exchange = { at = "TARGETS", offset = Vector2.new(0, -62) },
			rock = { at = "TARGETS", offset = Vector2.new(0, -36) },
		},
	},

	-- Upcoming units, staged for their borrowed art (Battle/Manifests): one short clip
	-- stands in for all four moves. Restage a unit when its own clips are in.
	-- Runs in for everything: his borrowed art has no beam yet.
	spiky_gold_warrior_attack = { dashIn = true, distance = 76 },
	spiky_gold_warrior_skill = { dashIn = true, distance = 76, dim = 0.3 },
	spiky_gold_warrior_ult = { dashIn = true, distance = 90, dim = 0.6 },
	spiky_gold_warrior_chase = { dashIn = true, distance = 66 },
	-- Reaches with the sword arm; the bite covers the whole enemy team from the middle.
	azure_slime_king_attack = { dashIn = true, distance = 78 },
	azure_slime_king_skill = { dim = 0.35 },
	azure_slime_king_ult = {
		dim = 0.6,
		effects = { arc = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.4 } },
	},
	azure_slime_king_chase = { dashIn = true, distance = 78 },
	-- The sand would do the walking, so he throws from home. Only the grip goes in.
	sand_gourd_guardian_attack = { effects = { arc = { at = "TARGETS", offset = Vector2.new(0, -52) } } },
	sand_gourd_guardian_skill = { dim = 0.35 },
	sand_gourd_guardian_ult = {
		dim = 0.6,
		effects = { arc = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.3 } },
	},
	sand_gourd_guardian_chase = { dashIn = true, distance = 92, dim = 0.3 },
	-- Shield first. The toss is thrown from home.
	shield_only_hero_attack = { dashIn = true, distance = 66 },
	shield_only_hero_skill = { dim = 0.35 },
	shield_only_hero_ult = { dashIn = true, distance = 80, dim = 0.6 },
	shield_only_hero_chase = { effects = { spark = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.4 } } },
	-- Never leaves her spot.
	drowsy_elf_mage_attack = { effects = { pierce = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.75 } } },
	drowsy_elf_mage_skill = {
		dim = 0.35,
		effects = { pierce = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 2 } },
	},
	drowsy_elf_mage_ult = {
		dim = 0.6,
		effects = { pierce = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 2.2 } },
	},
	drowsy_elf_mage_chase = { effects = { pierce = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.75 } } },
	-- Strolls up and taps.
	bargain_day_hero_attack = { dashIn = true, distance = 82 },
	bargain_day_hero_skill = { dashIn = true, distance = 70, dim = 0.3 },
	bargain_day_hero_ult = { dashIn = true, distance = 74, dim = 0.65 },
	bargain_day_hero_chase = { dashIn = true, distance = 82 },
	-- Darts in close.
	butterfly_physician_attack = { dashIn = true, distance = 72 },
	butterfly_physician_skill = { dashIn = true, distance = 64, dim = 0.35 },
	butterfly_physician_ult = { dashIn = true, distance = 72, dim = 0.55 },
	butterfly_physician_chase = { dashIn = true, distance = 64 },
	-- Reads until he is next to you.
	copy_eye_sensei_attack = { dashIn = true, distance = 76 },
	copy_eye_sensei_skill = { dashIn = true, distance = 76, dim = 0.3 },
	copy_eye_sensei_ult = { dashIn = true, distance = 66, dim = 0.6 },
	copy_eye_sensei_chase = { dashIn = true, distance = 76 },
	-- Bonks up close, explodes from afar.
	one_boom_wizard_attack = { dashIn = true, distance = 72 },
	one_boom_wizard_skill = { dim = 0.35 },
	one_boom_wizard_ult = {
		dim = 0.75,
		effects = { pierce = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 2.6 } },
	},
	one_boom_wizard_chase = { effects = { pierce = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.5 } } },
	-- Big steps, soft hands.
	gentle_tin_giant_attack = { dashIn = true, distance = 82 },
	gentle_tin_giant_skill = { dim = 0.35 },
	gentle_tin_giant_ult = { dim = 0.35 },
	gentle_tin_giant_chase = { dashIn = true, distance = 82 },
	-- Kicks up close, breathes fire from home.
	bamboo_muzzle_demon_attack = { dashIn = true, distance = 80 },
	bamboo_muzzle_demon_skill = {
		dim = 0.35,
		effects = { arc = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.2 } },
	},
	bamboo_muzzle_demon_ult = {
		dim = 0.6,
		effects = { arc = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.5 } },
	},
	bamboo_muzzle_demon_chase = { dashIn = true, distance = 80 },
	-- Her hairpins fly for her.
	hairpin_healer_attack = { effects = { spark = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.5 } } },
	hairpin_healer_skill = { dim = 0.35 },
	hairpin_healer_ult = { dim = 0.35 },
	hairpin_healer_chase = { effects = { spark = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.5 } } },

	-- Redwake Pirates. Most run up and strike with the weapon's reach as the distance.
	redwake_deckhand_attack = { dashIn = true, distance = 76 },
	redwake_corsair_attack = { dashIn = true, distance = 92 },
	redwake_viper_attack = { dashIn = true, distance = 72 },
	redwake_brute_attack = { dashIn = true, distance = 82 },
	redwake_guard_attack = { dashIn = true, distance = 66 },
	redwake_headsman_attack = { dashIn = true, distance = 64 },
	redwake_captain_attack = { dashIn = true, distance = 78 },
	redwake_marksman_attack = {
		effects = { spark = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.5 } },
	},
	redwake_tempest_attack = {
		effects = { pierce = { at = "TARGETS", offset = Vector2.new(0, -52), scale = 1.75 } },
	},
	redwake_surgeon_attack = {
		effects = { renew = { at = "AFFECTED", by = "HEAL" } },
	},
	-- Rushes in with the axe raised; the ground breaks under everyone it hits.
	redwake_headsman_skill = {
		travel = { 3, 5 },
		distance = 60,
		dim = 0.4,
		effects = { fault = { at = "TARGETS" } },
	},
	redwake_captain_skill = {
		dim = 0.35,
		effects = { aegis = { at = "AFFECTED", by = "ATTACK_UP", offset = Vector2.new(0, -66) } },
	},

	-- Duskveil Village.
	duskveil_trainee_attack = { dashIn = true, distance = 76 },
	duskveil_smoke_attack = { dashIn = true, distance = 72 },
	duskveil_thorn_attack = { dashIn = true, distance = 90 },
	duskveil_twin_attack = { dashIn = true, distance = 76 },
	duskveil_boulder_attack = { dashIn = true, distance = 82 },
	duskveil_sealer_attack = {
		effects = { pierce = { at = "TARGETS", offset = Look.CHEST, scale = 1.75 } },
	},
	duskveil_medic_attack = {
		effects = { renew = { at = "AFFECTED", by = "HEAL" } },
	},
	duskveil_cleaver_attack = { dashIn = true, distance = 64 },
	-- Runs with the axe up; it comes down on frame 6.
	duskveil_cleaver_skill = {
		travel = { 3, 5 },
		distance = 60,
		dim = 0.4,
		effects = { fault = { at = "TARGETS" } },
	},
	duskveil_cleaver_chase = { dashIn = true, distance = 64 },
	duskveil_umbra_attack = { dashIn = true, distance = 86 },
	-- Shadow gathers in one hand and bursts on everyone.
	duskveil_umbra_skill = {
		dim = 0.45,
		effects = { discharge = { at = "TARGETS", offset = Look.CHEST, scale = 1.4 } },
	},
	duskveil_umbra_chase = { travel = { 1, 3 }, distance = 80 },

	orange_fox_ninja_attack = { dashIn = true, distance = 76 },
	-- Clones appear on frame 3 and rush in with him; the slam erupts under the target.
	orange_fox_ninja_skill = {
		travel = { 3, 4 },
		distance = 58,
		dim = 0.35,
		effects = { crash = { at = "TARGETS", offset = Vector2.new(0, -50) } },
	},
	orange_fox_ninja_chase = { travel = { 1, 2 }, distance = 62 },
	-- Charges at home for seven frames, then the orb itself (90 px ahead) hits on frame 11.
	orange_fox_ninja_ult = { travel = { 9, 10 }, distance = 104, dim = 0.6 },
}

for _, world in Worlds do
	for moveId, staging in world.staging do
		MoveStaging[moveId] = staging
	end
end

return MoveStaging
