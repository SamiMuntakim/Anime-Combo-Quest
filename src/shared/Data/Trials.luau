--!strict
-- Combo Trials: small puzzle fights with borrowed units, five sets of eight.
-- Content/TrialFight turns one into a battle without luck and judges it,
-- Meta/Domains/Trials pays for it.
--
-- Every trial must be solvable, and from set 2 on not by plain Auto in the order
-- it starts with. After changing a trial, or a unit in one:
--
--   lune run tools/trial_check          what every trial is like, and which broke
--   lune run tools/trial_check solve    looks for solutions again and saves them
--
-- Trial ids ("t2-05") are saved in profiles: never reuse or reorder them.

local Types = require("../Meta/Types")

type Reward = Types.Reward

-- All that is asked for must be true. The wishes about a chain (`combo` to
-- `shatter`, one a trial) are for one single chain, and the trial is solved the
-- moment it lands, unless `win` is there too.
export type Goal = {
	text: string, -- what the player reads
	win: boolean?, -- beat them all
	hold: boolean?, -- everyone is still standing when the rounds are over, or you won
	combo: number?, -- hits
	links: number?, -- chases
	members: number?, -- different units taking part
	states: number?, -- different combo states
	defeats: number?, -- enemies
	shatter: boolean?, -- break a Shield and defeat the enemy behind it
	mark: { status: string, enemies: number, stacks: number? }?, -- that many have it at the same time
	first: number?, -- the enemy in this place falls before the others
	finisher: string?, -- unit that lands the last hit
	without: string?, -- "SKILL", "ULT" or "CHASE": never used
	safe: boolean?, -- nobody of the team falls
}

export type Enemy = { id: string, hp: number?, atk: number? } -- multipliers

export type Trial = {
	id: string, -- "t2-05"
	set: number,
	index: number,
	name: string,
	-- What the player chooses: the order (then the team fights by itself), the
	-- moves (the order is fixed), or both.
	pick: "ORDER" | "MOVES" | "BOTH",
	team: { string }, -- as it stands at the start
	enemies: { Enemy },
	rounds: number, -- the battle ends after these
	goal: Goal,
	hints: { string }, -- a nudge, then nearly the answer
	ults: boolean?, -- Ults are ready from the start
	shield: number?, -- enemies start with a Shield of this share of max HP
	hurt: { [string]: number }?, -- share of max HP a unit starts with
}

export type Set = {
	id: number,
	name: string,
	text: string,
	after: string, -- story stage that opens it
	each: Reward, -- for every trial solved, once
	all: Reward, -- for the whole set, on top
	trials: { string },
}

type Draft = {
	name: string,
	pick: "ORDER" | "MOVES" | "BOTH",
	team: { string },
	enemies: { Enemy },
	rounds: number,
	goal: Goal,
	hints: { string },
	ults: boolean?,
	shield: number?,
	hurt: { [string]: number }?,
}

-- Someone to hit who stays up and hardly hits back.
local function dummy(id: string): Enemy
	return { id = id, hp = 40, atk = 0.1 }
end

---------------------------------------------------------------------------
-- Set 1: small teams, one idea each
---------------------------------------------------------------------------

local FIRST_LINKS: { Draft } = {
	{
		name = "Two in Line",
		pick = "ORDER",
		team = { "tidebreaker", "gale_ronin" },
		enemies = { dummy("redwake_deckhand") },
		rounds = 1,
		goal = { text = "Land a 9-hit chain", combo = 9 },
		hints = {
			"Both of them jump in at a Low Float. Whoever stands first gets it.",
			"Gale Ronin goes first. He takes Tidebreaker's Low Float, and Tidebreaker jumps in after him.",
		},
	},
	{
		name = "The Right Button",
		pick = "MOVES",
		team = { "gale_ronin", "venom_shade" },
		enemies = { dummy("redwake_brute") },
		rounds = 1,
		goal = { text = "Land a 9-hit chain", combo = 9 },
		hints = {
			"Venom Shade only chases Knockback. Which move knocks back?",
			"Open with Gale Ronin's Skill, Crosswind. The rest happens by itself.",
		},
	},
	{
		name = "Mark, Then Strike",
		pick = "MOVES",
		team = { "yellow_flash" },
		enemies = { { id = "redwake_corsair", hp = 0.7, atk = 0.5 } },
		rounds = 2,
		goal = { text = "Win in 2 rounds", win = true },
		hints = {
			"His Skill always crits on a target with Defense Down.",
			"Attack first to mark them. Then use the Skill.",
		},
	},
	{
		name = "Three's Company",
		pick = "ORDER",
		team = { "yellow_flash", "cherry_blossom_medic", "lightning_avenger" },
		enemies = { dummy("duskveil_trainee") },
		rounds = 1,
		goal = { text = "Get all 3 units into one chain", members = 3 },
		hints = {
			"Somebody has to start the chain, and it works best when that one goes first.",
			"Cherry Blossom Medic opens. Yellow Flash and Lightning Avenger do the rest.",
		},
	},
	{
		name = "Healer First",
		pick = "MOVES",
		team = { "iron_monk", "lightning_avenger", "crimson_crow" },
		enemies = {
			{ id = "redwake_deckhand", hp = 0.9, atk = 0.5 },
			{ id = "redwake_surgeon", hp = 0.75 },
			{ id = "redwake_deckhand", hp = 0.9, atk = 0.5 },
		},
		rounds = 2,
		goal = { text = "Beat Doc Brine before the others", first = 2 },
		hints = {
			"Doc Brine heals whoever is hurt the most. Don't share your hits out.",
			"Everyone on Doc Brine, from the first move.",
		},
	},
	{
		name = "Rock in Front",
		pick = "ORDER",
		team = { "lotus_sage", "gale_ronin", "venom_shade", "iron_monk" },
		enemies = {
			{ id = "redwake_deckhand", hp = 2, atk = 1.85 },
			{ id = "redwake_deckhand", hp = 2, atk = 1.85 },
			{ id = "redwake_deckhand", hp = 2, atk = 1.85 },
		},
		rounds = 3,
		goal = { text = "Nobody falls for 3 rounds", hold = true, safe = true },
		hints = {
			"Kip and friends always go for the front row: places 1 and 3.",
			"Iron Monk belongs in place 1. He keeps everyone busy.",
		},
	},
	{
		name = "Fiery Follow-Up",
		pick = "ORDER",
		team = { "lightning_avenger", "iron_monk", "shrine_tyrant" },
		enemies = { dummy("redwake_guard") },
		rounds = 1,
		goal = { text = "Land a 15-hit chain", combo = 15 },
		hints = {
			"Shrine Tyrant can chase after his own Skill, and nobody has more hits.",
			"Put Shrine Tyrant left of the other two, so nobody takes his link.",
		},
	},
	{
		name = "One Swing, Three Down",
		pick = "MOVES",
		team = { "venom_shade", "gale_ronin" },
		enemies = {
			{ id = "duskveil_trainee", hp = 0.42, atk = 0.5 },
			{ id = "duskveil_trainee", hp = 0.42, atk = 0.5 },
			{ id = "duskveil_trainee", hp = 0.42, atk = 0.5 },
		},
		rounds = 1,
		ults = true,
		goal = { text = "Beat 3 enemies with one move", defeats = 3 },
		hints = {
			"Ults are ready, and both of them hit everyone.",
			"Soften all three with Nightfall, then finish with Tempest Draw.",
		},
	},
}

---------------------------------------------------------------------------
-- Set 2: full teams, and who stands where
---------------------------------------------------------------------------

local MIND_THE_ORDER: { Draft } = {
	{
		name = "Sweet Sixteen",
		pick = "ORDER",
		team = { "yellow_flash", "tidebreaker", "gale_ronin", "orange_fox_ninja" },
		enemies = { dummy("redwake_brute") },
		rounds = 1,
		goal = { text = "Land a 16-hit chain", combo = 16 },
		hints = {
			"Yellow Flash jumps in at almost anything, and that can end the chain early.",
			"Put Gale Ronin left of Yellow Flash. The other two can stand anywhere.",
		},
	},
	{
		name = "Everybody Jumps",
		pick = "ORDER",
		team = { "crimson_crow", "gale_ronin", "tidebreaker", "orange_fox_ninja" },
		enemies = { dummy("duskveil_boulder") },
		rounds = 1,
		goal = { text = "Get all 4 units into one chain", members = 4 },
		hints = {
			"Crimson Crow's chase knocks the enemy down, and nobody here can go on from there.",
			"The Fox first, the Crow last.",
		},
	},
	{
		name = "Full Circle",
		pick = "ORDER",
		team = { "crimson_crow", "tidebreaker", "orange_fox_ninja", "cherry_blossom_medic" },
		enemies = { dummy("duskveil_twin") },
		rounds = 1,
		goal = { text = "Show all 4 combo states in one chain", states = 4 },
		hints = {
			"The Crow jumps at both kinds of Float. Whoever stands left of it gets them first.",
			"The Fox first, then the Medic, Tidebreaker and the Crow.",
		},
	},
	{
		name = "Handle With Care",
		pick = "ORDER",
		team = { "gale_ronin", "iron_monk", "cherry_blossom_medic", "orange_fox_ninja" },
		enemies = {
			{ id = "duskveil_trainee", hp = 1.6, atk = 1.1 },
			{ id = "duskveil_trainee", hp = 1.6, atk = 1.1 },
			{ id = "duskveil_boulder", hp = 1, atk = 1.1 },
		},
		rounds = 3,
		hurt = { gale_ronin = 0.3, cherry_blossom_medic = 0.5 },
		goal = { text = "Nobody falls for 3 rounds", hold = true, safe = true },
		hints = {
			"Pip and the others only hit the front row: places 1 and 3. Gale Ronin is badly hurt.",
			"The Fox in place 1, the Medic in place 3, the other two behind them.",
		},
	},
	{
		name = "Crack and Finish",
		pick = "ORDER",
		team = { "lotus_sage", "gale_ronin", "shrine_tyrant", "venom_shade" },
		enemies = {
			{ id = "redwake_corsair", hp = 0.75, atk = 0.5 },
			{ id = "redwake_marksman", hp = 0.75, atk = 0.5 },
		},
		shield = 0.2,
		rounds = 1,
		goal = { text = "Break a Shield and beat that enemy in the same chain", shatter = true },
		hints = {
			"One tiny hit won't do it. The Shield has to break early in a long chain.",
			"Shrine Tyrant goes first and even chases his own Skill.",
		},
	},
	{
		name = "No Overtime",
		pick = "ORDER",
		team = { "shrine_tyrant", "gale_ronin", "yellow_flash", "tidebreaker" },
		enemies = { { id = "redwake_headsman", hp = 1.1 } },
		rounds = 1,
		goal = { text = "Beat Cinder in one round", win = true },
		hints = {
			"Cinder falls only if the longest chain lands. Whose Skill gets everyone moving?",
			"Tidebreaker first, Shrine Tyrant last.",
		},
	},
	{
		name = "Count to Twenty-Four",
		pick = "ORDER",
		team = { "orange_fox_ninja", "crimson_crow", "lightning_avenger", "shrine_tyrant" },
		enemies = { dummy("redwake_guard") },
		rounds = 1,
		goal = { text = "Land a 24-hit chain", combo = 24 },
		hints = {
			"Shrine Tyrant's chase brings the most hits, and nobody should take it from him.",
			"Shrine Tyrant, then Lightning Avenger, then the Fox. The Crow fits anywhere.",
		},
	},
	{
		name = "Five in a Row",
		pick = "ORDER",
		team = { "shrine_tyrant", "yellow_flash", "gale_ronin", "jade_empress" },
		enemies = { dummy("duskveil_cleaver") },
		rounds = 1,
		goal = { text = "Chase 5 times in one chain", links = 5 },
		hints = {
			"Shrine Tyrant's chase can end the fun or bring Yellow Flash back for seconds.",
			"From left to right: Gale Ronin, Yellow Flash, Shrine Tyrant. The Empress fits anywhere.",
		},
	},
}

---------------------------------------------------------------------------
-- Set 3: Auto uses the big move at once. You don't have to
---------------------------------------------------------------------------

local PICK_YOUR_MOMENT: { Draft } = {
	{
		name = "Not Yet!",
		pick = "MOVES",
		team = { "yellow_flash", "gale_ronin", "cherry_blossom_medic" },
		enemies = { dummy("redwake_brute") },
		rounds = 1,
		goal = { text = "Land an 8-hit chain", combo = 8 },
		hints = {
			"Yellow Flash can chase a target he has marked, off almost any launch.",
			"Yellow Flash: Attack, not Skill. Then Gale Ronin uses his Skill.",
		},
	},
	{
		name = "Marked Man",
		pick = "MOVES",
		team = { "yellow_flash", "lightning_avenger", "crimson_crow" },
		enemies = { dummy("redwake_guard") },
		rounds = 1,
		goal = { text = "Land a 12-hit chain", combo = 12 },
		hints = {
			"A marked target gets chased by Yellow Flash again and again.",
			"Mark with Yellow Flash's Attack, then Lightning Avenger's Skill.",
		},
	},
	{
		name = "Hands to Yourself",
		pick = "MOVES",
		team = { "gale_ronin", "crimson_crow", "yellow_flash" },
		enemies = { { id = "redwake_corsair", hp = 0.75, atk = 0.6 }, { id = "redwake_marksman", hp = 0.6, atk = 0.6 } },
		rounds = 3,
		goal = { text = "Win without a single chase", win = true, without = "CHASE" },
		hints = {
			"The Crow and Yellow Flash both jump at anything in High Float. Don't launch anyone high.",
			"Start with Crosswind and don't let Yellow Flash mark that one. Finish with Tempest Draw.",
		},
	},
	{
		name = "Light the Fuse",
		pick = "MOVES",
		team = { "lightning_avenger", "shrine_tyrant" },
		enemies = { { id = "redwake_guard", hp = 2, atk = 0.5 } },
		rounds = 2,
		goal = { text = "Stun Dredge", mark = { status = "STUN", enemies = 1 } },
		hints = {
			"Storm Lance always Stuns someone who is Burning. So who brings the fire?",
			"Attack first and save Storm Lance. Shrine Tyrant burns Dredge, and Storm Lance comes in round 2.",
		},
	},
	{
		name = "Kind Words Last",
		pick = "MOVES",
		team = { "lotus_sage", "yellow_flash", "iron_monk" },
		enemies = { { id = "redwake_viper", hp = 0.66, atk = 0.5 } },
		rounds = 2,
		goal = { text = "Win, with Lotus Sage landing the last hit", win = true, finisher = "lotus_sage" },
		hints = {
			"Lotus Sage doesn't need her turn to land the last hit. She can chase, too.",
			"Use Bloom, so Nettle keeps a little more HP. Yellow Flash's Skill sets up her chase.",
		},
	},
	{
		name = "Who Needs Ults?",
		pick = "MOVES",
		team = { "limitless_frost", "orange_fox_ninja", "gale_ronin" },
		enemies = { { id = "duskveil_thorn", hp = 0.7 }, { id = "duskveil_medic", hp = 0.6 } },
		rounds = 2,
		ults = true,
		goal = { text = "Win in 2 rounds without an Ult", win = true, without = "ULT" },
		hints = {
			"One big hit is nice. A launch that brings two friends along is nicer.",
			"Infinity Barrage and the Fox's Skill on Bramble. After that, everyone Attacks Salve.",
		},
	},
	{
		name = "Campfire",
		pick = "MOVES",
		team = { "shrine_tyrant", "yellow_flash", "lightning_avenger" },
		enemies = { dummy("duskveil_trainee"), dummy("duskveil_trainee"), dummy("duskveil_twin") },
		rounds = 1,
		goal = { text = "Have 2 enemies Burning at once", mark = { status = "BURN", enemies = 2 } },
		hints = {
			"Shrine Tyrant isn't the only one with matches. What does Lightning Avenger's chase do?",
			"Shrine Tyrant's Skill on one enemy, Yellow Flash's Skill on another.",
		},
	},
	{
		name = "Pinball",
		pick = "MOVES",
		team = { "yellow_flash", "lightning_avenger", "iron_monk" },
		enemies = { dummy("redwake_captain") },
		rounds = 1,
		goal = { text = "Chase 4 times in one chain", links = 4 },
		hints = {
			"Three heroes, four chases: one of them has to come back.",
			"Mark with Yellow Flash's Attack, then let Lightning Avenger's Skill start it.",
		},
	},
}

---------------------------------------------------------------------------
-- Set 4: enemies with a trick
---------------------------------------------------------------------------

local TRICKY_COMPANY: { Draft } = {
	{
		name = "Only Crows",
		pick = "BOTH",
		team = { "yellow_flash", "gale_ronin", "orange_fox_ninja" },
		enemies = { { id = "crimson_crow", hp = 6, atk = 0.2 } },
		rounds = 1,
		goal = { text = "Land a 15-hit chain on Crimson Crow", combo = 15 },
		hints = {
			"The first hit only finds feathers. Don't waste your best move on it.",
			"Gale Ronin first, then Yellow Flash, and both Attack. The Fox starts the chain with his Skill.",
		},
	},
	{
		name = "Prickly",
		pick = "MOVES",
		team = { "venom_shade", "gale_ronin", "shrine_tyrant" },
		enemies = { { id = "duskveil_thorn", hp = 0.65, atk = 0.8 }, { id = "duskveil_thorn", hp = 0.65, atk = 0.8 } },
		rounds = 3,
		hurt = { gale_ronin = 0.4 },
		goal = { text = "Win and lose nobody", win = true, safe = true },
		hints = {
			"A Bramble that has just attacked hits back at whoever strikes. Gale Ronin can't take much.",
			"All on one Bramble first, then Infernal Arrow on the other. Nightfall finishes it.",
		},
	},
	{
		name = "The One Who Won't Fly",
		pick = "BOTH",
		team = { "tidebreaker", "lightning_avenger", "light_hawk" },
		enemies = { { id = "limitless_frost", hp = 5, atk = 0.3 }, { id = "redwake_guard", hp = 5, atk = 0.3 } },
		rounds = 1,
		goal = { text = "Get all 3 units into one chain", members = 3 },
		hints = {
			"Limitless Frost can't be launched. The one next to him can.",
			"Tidebreaker Attacks Dredge instead of using his Skill. That launch suits the other two.",
		},
	},
	{
		name = "Shell Game",
		pick = "MOVES",
		team = { "gale_ronin", "tidebreaker", "shrine_tyrant" },
		enemies = { { id = "iron_monk", hp = 0.55, atk = 0.5 }, { id = "duskveil_medic", hp = 0.55 } },
		shield = 0.3,
		rounds = 2,
		goal = { text = "Break a Shield and beat that enemy in the same chain", shatter = true },
		hints = {
			"Iron Monk will put up a new Shield. Get the HP down before you crack that one.",
			"Round 1: Breaker Cannon and Shrine Tyrant on the Monk. Gale Ronin hits Salve in both rounds. Then Riptide Barrage.",
		},
	},
	{
		name = "Bandage Trouble",
		pick = "MOVES",
		team = { "lightning_avenger", "venom_shade", "gale_ronin" },
		enemies = { { id = "duskveil_boulder", hp = 0.82 }, { id = "duskveil_medic", hp = 1.37 } },
		rounds = 2,
		goal = { text = "Win in 2 rounds", win = true },
		hints = {
			"Salve heals the one who is hurt the most. Hurt both, then finish both at once.",
			"Round 1: Skills on Boulder, Needle on Salve. Round 2: Ults.",
		},
	},
	{
		name = "Bad Medicine",
		pick = "MOVES",
		team = { "venom_shade", "gale_ronin", "orange_fox_ninja" },
		enemies = { { id = "redwake_guard", hp = 8, atk = 0.4 } },
		rounds = 2,
		goal = { text = "Stack Poison 4 times on Dredge", mark = { status = "POISON", enemies = 1, stacks = 4 } },
		hints = {
			"Venom Shade Poisons with every Attack and with every chase. That makes two a round.",
			"Needle every round. Gale Ronin's Skill in round 1 and the Fox's Ult in round 2 set up the chases.",
		},
	},
	{
		name = "Two Flashes",
		pick = "MOVES",
		team = { "crimson_crow", "yellow_flash", "cherry_blossom_medic" },
		enemies = { { id = "yellow_flash", hp = 1.0, atk = 1.2 }, { id = "duskveil_smoke", hp = 0.8 } },
		rounds = 2,
		goal = { text = "Win in 2 rounds and lose nobody", win = true, safe = true },
		hints = {
			"Nightmare is worth waiting for: it ignores Defense and hits one enemy very hard.",
			"Round 1: everyone Attacks Haze. Round 2: Nightmare on Yellow Flash, then Golden Afterglow.",
		},
	},
	{
		name = "Lights On",
		pick = "BOTH",
		team = { "yellow_flash", "jade_empress", "lightning_avenger", "iron_monk" },
		enemies = { { id = "duskveil_twin" }, { id = "duskveil_umbra", hp = 0.9 } },
		rounds = 2,
		goal = { text = "Beat Lord Umbra before Echo", first = 2 },
		hints = {
			"Ults hit everyone, and Echo is fragile. Leave them alone this time.",
			"Everyone on Lord Umbra. Mark him first, and let Iron Monk stand left of Lightning Avenger.",
		},
	},
}

---------------------------------------------------------------------------
-- Set 5: brain-teasers
---------------------------------------------------------------------------

local MASTER_LINKS: { Draft } = {
	{
		name = "One in Twenty-Four",
		pick = "ORDER",
		team = { "lightning_avenger", "orange_fox_ninja", "shrine_tyrant", "tide_surgeon" },
		enemies = { dummy("redwake_brute") },
		rounds = 1,
		goal = { text = "Land a 20-hit chain", combo = 20 },
		hints = {
			"Everyone wants a turn, and only one line-up gives it to them. The biggest chase needs room to land.",
			"From left to right: Shrine Tyrant, Lightning Avenger, the Fox, Tide Surgeon.",
		},
	},
	{
		name = "Patience",
		pick = "BOTH",
		team = { "lightning_avenger", "yellow_flash", "shrine_tyrant" },
		enemies = { dummy("redwake_captain") },
		rounds = 1,
		goal = { text = "Land a 24-hit chain", combo = 24 },
		hints = {
			"The first one marks. The second one starts. The third one waits, even if it hurts.",
			"Yellow Flash first with his Attack. Then Lightning Avenger's Skill.",
		},
	},
	{
		name = "The Whole Orchestra",
		pick = "BOTH",
		team = { "lightning_avenger", "shrine_tyrant", "iron_monk", "yellow_flash" },
		enemies = { dummy("duskveil_umbra") },
		rounds = 1,
		goal = { text = "Land a 32-hit chain", combo = 32 },
		hints = {
			"The Skill that starts it all comes last. Everyone else keeps quiet until then.",
			"Shrine Tyrant, Iron Monk, Yellow Flash, Lightning Avenger. Three Attacks, then the Skill.",
		},
	},
	{
		name = "Captain First",
		pick = "MOVES",
		team = { "black_wolf", "orange_fox_ninja" },
		enemies = {
			{ id = "redwake_deckhand", hp = 0.3, atk = 0.8 },
			{ id = "redwake_captain", hp = 0.36, atk = 0.8 },
			{ id = "redwake_deckhand", hp = 0.3, atk = 0.8 },
		},
		rounds = 3,
		hurt = { black_wolf = 0.5, orange_fox_ninja = 0.5 },
		goal = { text = "Beat Captain Rosa first, then the rest", win = true, first = 2 },
		hints = {
			"Sun Eater hits everyone, and the deckhands fall over quickly. Maybe not today.",
			"The Fox: Skill, then Ult, both on Captain Rosa. Black Wolf only Attacks the deckhands.",
		},
	},
	{
		name = "Domino Day",
		pick = "BOTH",
		team = { "lightning_avenger", "shrine_tyrant", "gale_ronin" },
		enemies = { { id = "redwake_corsair" }, { id = "redwake_marksman" }, { id = "redwake_viper" } },
		rounds = 2,
		goal = { text = "Beat 3 enemies with one move", defeats = 3 },
		hints = {
			"Dominoes only fall together if they all stand equally shaky.",
			"Round 1: one Attack on each enemy. Round 2: Midnight Pyre, then Throne of Carnage.",
		},
	},
	{
		name = "Glass House",
		pick = "BOTH",
		team = { "tidebreaker", "venom_shade", "shrine_tyrant" },
		enemies = { { id = "duskveil_boulder", hp = 0.6 }, { id = "duskveil_smoke", hp = 0.6 } },
		shield = 0.45,
		rounds = 1,
		goal = { text = "Break a Shield and beat that enemy in the same chain", shatter = true },
		hints = {
			"Haze is the softer one. Break and finish it in one go, starting with a Skill.",
			"Venom Shade first, Shrine Tyrant second. Needle on Haze, then Infernal Arrow on Haze.",
		},
	},
	{
		name = "Two Captains",
		pick = "BOTH",
		team = { "black_wolf", "lotus_sage", "yellow_flash" },
		enemies = { { id = "redwake_headsman", hp = 0.72 }, { id = "redwake_captain", hp = 0.72 } },
		rounds = 3,
		goal = { text = "Win and lose nobody", win = true, safe = true },
		hints = {
			"You'll need every Ult, and one round of healing in between.",
			"Round 1: Blink Waltz on Rosa, the rest on Cinder. Round 2: Sun Eater, Bloom, Golden Afterglow, all on Rosa.",
		},
	},
	{
		name = "The Last Trial",
		pick = "BOTH",
		team = { "lightning_avenger", "orange_fox_ninja", "shrine_tyrant", "yellow_flash" },
		enemies = { { id = "duskveil_umbra", hp = 0.75, atk = 0.6 } },
		rounds = 1,
		goal = { text = "Win in one round with a 34-hit chain", win = true, combo = 34 },
		hints = {
			"You know all of this already: mark, wait, and let the best starter start.",
			"Yellow Flash, Lightning Avenger, the Fox, Shrine Tyrant. Attack, Attack, then two Skills.",
		},
	},
}

---------------------------------------------------------------------------

local SETS: { any } = {
	{
		name = "First Links",
		text = "Small teams, one idea at a time.",
		after = "s2-02",
		each = { resources = { GOLD = 200, UNIT_XP = 100 } },
		all = { resources = { FREE_GEMS = 30 } },
		trials = FIRST_LINKS,
	},
	{
		name = "Mind the Order",
		text = "Same heroes, new line-up, longer chain.",
		after = "s3-06",
		each = { resources = { GOLD = 300, UNIT_XP = 150 } },
		all = { resources = { FREE_GEMS = 45 }, cosmetics = { "title_line_leader" } },
		trials = MIND_THE_ORDER,
	},
	{
		name = "Pick Your Moment",
		text = "The big move can wait. Can you?",
		after = "s4-07",
		each = { resources = { GOLD = 400, GEAR_ORE = 15 } },
		all = { resources = { FREE_GEMS = 60 }, cosmetics = { "trail_chalk_dust" } },
		trials = PICK_YOUR_MOMENT,
	},
	{
		name = "Tricky Company",
		text = "They dodge, they heal, they hit back.",
		after = "s5-07",
		each = { resources = { GOLD = 500, AWAKEN_MAT = 5 } },
		all = { resources = { FREE_GEMS = 75 }, cosmetics = { "frame_blackboard" } },
		trials = TRICKY_COMPANY,
	},
	{
		name = "Master Links",
		text = "For people who count hits in their sleep.",
		after = "s6-06",
		each = { resources = { GOLD = 600, AWAKEN_MAT = 8, GEAR_ORE = 20 } },
		all = { resources = { FREE_GEMS = 90 }, cosmetics = { "title_puzzle_master" } },
		trials = MASTER_LINKS,
	},
}

local sets: { Set } = {}
local byId: { [string]: Trial } = {}
local order: { string } = {}
for id, draft in SETS do
	local ids = {}
	for index, entry in draft.trials :: { Draft } do
		local trial: any = table.clone(entry)
		trial.id, trial.set, trial.index = string.format("t%d-%02d", id, index), id, index
		byId[trial.id] = table.freeze(trial)
		table.insert(order, trial.id)
		table.insert(ids, trial.id)
	end
	local set: any = table.clone(draft)
	set.id, set.trials = id, ids
	sets[id] = set
end

return table.freeze({
	sets = table.freeze(sets) :: { Set },
	order = table.freeze(order) :: { string },
	byId = table.freeze(byId) :: { [string]: Trial },
})
