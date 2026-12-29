--!strict
-- The boons of The Margins, and the stains some events leave (bad ones). A boon lasts
-- until the run is over and never leaves it. Each has two levels; `{1}` and `{2}` in a
-- text are the numbers of its level, so texts are always true.
--
-- How to add one: docs/01-gameplay/margins.md. What a rule may say: Types.Boon in
-- BattleSim. After a change: `lune run tools/margin_check boons`.

local Types = require("../../BattleSim/Types")

export type Rarity = "PENCIL" | "INK" | "GOLD"
-- What it is about; boons that share a theme help each other.
export type Theme = "CHAIN" | "LAUNCH" | "MARK" | "MESS" | "HEART" | "ULT" | "TEAM"

-- What it does outside a chain, for Content/MarginFight.
export type Extra = {
	hp: number?, -- shares added to the team's stats
	atk: number?,
	perBoon: number?, -- HP and ATK for every boon of the run
	small: number?, -- HP and ATK of Rares and Epics
	rest: number?, -- share of max HP healed after every fight won
	again: number?, -- once a run: a lost fight can be fought again, with this share of HP
	foeShield: number?, -- enemies start with a Shield of this share of max HP
}
-- What the team (or a boon it has) must bring, or the boon would do nothing.
export type Needs = {
	status: Types.StatusId?, -- somebody gives enemies this
	state: Types.ComboState?, -- somebody launches into this
	stateless: Types.ActionSlot?, -- somebody's Attack or Skill hits an enemy without a launch
	small: boolean?, -- a Rare or Epic
	ults: boolean?, -- somebody has an Ult that hits enemies
	elements: number?, -- this many different elements
}
export type BoonDef = {
	id: string,
	name: string,
	rarity: Rarity,
	theme: Theme,
	texts: { string }, -- by level
	rules: { Types.Boon? }, -- by level, for BattleSim
	extra: { Extra? }, -- by level
	needs: Needs?,
	without: { string }?, -- pointless beside one of these
	bad: boolean?, -- a stain: never offered
}

local LEVELS = 2

local list: { BoonDef } = {}

-- `text` has {1}, {2} for the numbers of `values`: one list for each level. `make` gets
-- those numbers; percentages come as written, so divide them. A word among them ("once")
-- is only for the text.
local function boon(
	id: string,
	name: string,
	rarity: Rarity,
	theme: Theme,
	text: string,
	values: { { any } },
	make: (...any) -> { rule: any?, extra: Extra? },
	more: { needs: Needs?, without: { string }?, bad: boolean? }?
)
	local def: BoonDef = {
		id = id,
		name = name,
		rarity = rarity,
		theme = theme,
		texts = {},
		rules = {},
		extra = {},
		needs = if more then more.needs else nil,
		without = if more then more.without else nil,
		bad = if more then more.bad else nil,
	}
	for level = 1, LEVELS do
		local numbers = values[level] or values[1]
		def.texts[level] = (
			string.gsub(text, "{(%d)}", function(n)
				return tostring(numbers[tonumber(n) :: number])
			end)
		)
		local made = make(table.unpack(numbers))
		local rule = made.rule
		if rule then
			rule.id, rule.name = id, name
		end
		def.rules[level], def.extra[level] = rule, made.extra
	end
	table.insert(list, table.freeze(def) :: any)
end

---------------------------------------------------------------------------
-- Longer chains
---------------------------------------------------------------------------

boon(
	"encore",
	"Encore",
	"INK",
	"CHAIN",
	"The first chase of every chain happens twice. The second time it does {1}% damage.",
	{ { 60 }, { 110 } },
	function(a)
		return { rule = { again = { link = 1, mult = a / 100 } } }
	end
)
boon(
	"third_time",
	"Third Time Lucky",
	"PENCIL",
	"CHAIN",
	"Every 3rd chase of a chain happens twice. The second time it does {1}% damage.",
	{ { 150 }, { 220 } },
	function(a)
		return { rule = { again = { every = 3, mult = a / 100 } } }
	end
)
boon(
	"curtain_call",
	"Curtain Call",
	"PENCIL",
	"CHAIN",
	"The last chase of every chain happens twice. The second time it does {1}% damage.",
	{ { 70 }, { 120 } },
	function(a)
		return { rule = { again = { last = true, mult = a / 100 } } }
	end
)
boon(
	"loose_thread",
	"Loose Thread",
	"GOLD",
	"CHAIN",
	"When nobody can go on with a chain, somebody who hasn't chased does it anyway. {2} a chain.",
	{ { 1, "Once" }, { 2, "Twice" } },
	function(a)
		return { rule = { looseLinks = a } }
	end,
	{ without = { "any_which_way" } }
)
boon(
	"me_first",
	"Me First",
	"INK",
	"CHAIN",
	"The hero in place 1 may chase {3} more in every chain, and all chases hit {2}% harder.",
	{ { 1, 12, "once" }, { 2, 20, "twice" } },
	function(a, b)
		return { rule = { chases = { slot = 1, more = a }, hits = { { slot = "CHASE", bonus = b / 100 } } } }
	end
)
boon(
	"everybody_again",
	"Everybody Again",
	"GOLD",
	"CHAIN",
	"Everyone may chase twice in one chain, and chases hit {1}% harder.",
	{ { 5 }, { 20 } },
	function(a)
		return { rule = { chases = { more = 1 }, hits = { { slot = "CHASE", bonus = a / 100 } } } }
	end
)
boon(
	"skipping_stone",
	"Skipping Stone",
	"INK",
	"CHAIN",
	"If the target falls, the chain hops to the next enemy. After a hop, hits do {1}% more.",
	{ { 40 }, { 80 } },
	function(a)
		return { rule = { leap = true, hits = { { leapt = true, bonus = a / 100 } } } }
	end
)
boon(
	"sleepwalkers",
	"Sleepwalkers",
	"PENCIL",
	"CHAIN",
	"Stunned, frozen and sleeping heroes still chase, {1}% harder. All chases hit {2}% harder.",
	{ { 60, 15 }, { 100, 30 } },
	function(a, b)
		return {
			rule = {
				awake = true,
				hits = { { slot = "CHASE", helpless = true, bonus = a / 100 }, { slot = "CHASE", bonus = b / 100 } },
			},
		}
	end
)
boon(
	"back_to_front",
	"Back to Front",
	"PENCIL",
	"CHAIN",
	"The last in line chases first. Chases from the back row hit {1}% harder.",
	{ { 30 }, { 55 } },
	function(a)
		return { rule = { reverse = true, hits = { { slot = "CHASE", row = "BACK", bonus = a / 100 } } } }
	end
)

---------------------------------------------------------------------------
-- Launches that count as others
---------------------------------------------------------------------------

local WORDS: { [string]: string } =
	{ HIGH_FLOAT = "High Float", LOW_FLOAT = "Low Float", KNOCKDOWN = "Knockdown", KNOCKBACK = "Knockback" }

local function counts(id: string, name: string, from: Types.ComboState, as: Types.ComboState)
	boon(
		id,
		name,
		"PENCIL",
		"LAUNCH",
		`{WORDS[from]} also counts as {WORDS[as]} for chases. They hit \{1}% harder after it.`,
		{ { 20 }, { 38 } },
		function(a)
			return {
				rule = { counts = { [from] = { as } }, hits = { { slot = "CHASE", state = from, bonus = a / 100 } } },
			}
		end,
		{ needs = { state = from }, without = { "any_which_way" } }
	)
end
counts("what_goes_up", "What Goes Up", "HIGH_FLOAT", "LOW_FLOAT")
counts("trip_wire", "Trip Wire", "KNOCKDOWN", "KNOCKBACK")
counts("tailwind", "Tailwind", "KNOCKBACK", "HIGH_FLOAT")
counts("bouncy_floor", "Bouncy Floor", "LOW_FLOAT", "KNOCKDOWN")
boon(
	"any_which_way",
	"Any Which Way",
	"GOLD",
	"LAUNCH",
	"Every launch counts as every other one. Anybody can chase after anything, {1}% harder.",
	{ { 5 }, { 20 } },
	function(a)
		return {
			rule = {
				counts = {
					HIGH_FLOAT = { "LOW_FLOAT", "KNOCKDOWN", "KNOCKBACK" },
					LOW_FLOAT = { "HIGH_FLOAT", "KNOCKDOWN", "KNOCKBACK" },
					KNOCKDOWN = { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKBACK" },
					KNOCKBACK = { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKDOWN" },
				},
				hits = { { slot = "CHASE", bonus = a / 100 } },
			},
		}
	end,
	{ without = { "loose_thread" } }
)
boon(
	"banana_peel",
	"Banana Peel",
	"INK",
	"LAUNCH",
	"Attacks that launch nobody knock the target down. Those chains start {1}% harder.",
	{ { 10 }, { 35 } },
	function(a)
		return {
			rule = {
				launch = { slot = "ATTACK", state = "KNOCKDOWN" },
				hits = { { slot = "ATTACK", bonus = a / 100 } },
			},
		}
	end,
	{ needs = { stateless = "ATTACK" } }
)
boon(
	"loud_entrance",
	"Loud Entrance",
	"PENCIL",
	"LAUNCH",
	"Skills hit {1}% harder, and those that hit but launch nobody knock the target back.",
	{ { 20 }, { 35 } },
	function(a)
		return {
			rule = {
				launch = { slot = "SKILL", state = "KNOCKBACK" },
				hits = { { slot = "SKILL", bonus = a / 100 } },
			},
		}
	end
)
boon(
	"floor_is_drums",
	"Floor Is Drums",
	"PENCIL",
	"LAUNCH",
	"Every chase after a Knockdown shakes the floor: all enemies take {1}% of the hero's ATK.",
	{ { 22 }, { 40 } },
	function(a)
		local quake = { { op = "DAMAGE", mult = a / 100, scope = "ENEMIES" } }
		return { rule = { when = { { on = "LINK", state = "KNOCKDOWN", effects = quake } } } }
	end,
	{ needs = { state = "KNOCKDOWN" } }
)

---------------------------------------------------------------------------
-- Harder chains
---------------------------------------------------------------------------

boon(
	"snowball",
	"Snowball",
	"PENCIL",
	"CHAIN",
	"Every chase hits {1}% harder for each chase before it in the chain.",
	{ { 25 }, { 45 } },
	function(a)
		return { rule = { hits = { { slot = "CHASE", per = "LINK", bonus = a / 100 } } } }
	end
)
boon(
	"grand_finale",
	"Grand Finale",
	"INK",
	"CHAIN",
	"From the 2nd chase of a chain on, chases hit {1}% harder.",
	{ { 35 }, { 60 } },
	function(a)
		return { rule = { hits = { { slot = "CHASE", from = 2, bonus = a / 100 } } } }
	end
)
boon(
	"rainbow",
	"Rainbow",
	"INK",
	"TEAM",
	"Chases hit {1}% harder for every different element that is in the chain already.",
	{ { 20 }, { 32 } },
	function(a)
		return { rule = { hits = { { slot = "CHASE", per = "ELEMENT", bonus = a / 100 } } } }
	end,
	{ needs = { elements = 3 } }
)
boon(
	"pointy_end",
	"Pointy End",
	"PENCIL",
	"CHAIN",
	"Chases have {1}% more crit chance.",
	{ { 40 }, { 70 } },
	function(a)
		return { rule = { hits = { { slot = "CHASE", crit = a / 100 } } } }
	end
)
boon("running_start", "Running Start", "PENCIL", "CHAIN", "Attacks hit {1}% harder.", { { 30 }, { 50 } }, function(a)
	return { rule = { hits = { { slot = "ATTACK", bonus = a / 100 } } } }
end)
boon(
	"fireworks",
	"Fireworks",
	"GOLD",
	"CHAIN",
	"Every 3rd chase of a chain goes off with a bang: all enemies take {1}% of the hero's ATK.",
	{ { 70 }, { 115 } },
	function(a)
		local bang = { { op = "DAMAGE", mult = a / 100, scope = "ENEMIES" } }
		return { rule = { when = { { on = "LINK", every = 3, effects = bang } } } }
	end
)
boon(
	"domino_day",
	"Domino Day",
	"INK",
	"CHAIN",
	"When you beat an enemy, the others wobble: they take {1}% of the hero's ATK.",
	{ { 55 }, { 95 } },
	function(a)
		local topple = { { op = "DAMAGE", mult = a / 100, scope = "ENEMIES" } }
		return { rule = { when = { { on = "KILL", effects = topple } } } }
	end
)

---------------------------------------------------------------------------
-- Marks
---------------------------------------------------------------------------

boon(
	"red_circle",
	"Red Circle",
	"INK",
	"MARK",
	"Starting a chain puts a Mark on the target: the next chase hits it {1}% harder.",
	{ { 45 }, { 75 } },
	function(a)
		local circle = { { op = "STATUS", status = "MARK", amount = a / 100 } }
		return { rule = { when = { { on = "LAUNCH", effects = circle } } } }
	end
)
boon(
	"dot_to_dot",
	"Dot to Dot",
	"PENCIL",
	"MARK",
	"When a chase uses up a Mark, it jumps to {1} other enemies. Marked enemies take {2}% more.",
	{ { 1, 12 }, { 3, 20 } },
	function(a, b)
		return { rule = { spread = { status = "MARK", count = a }, hits = { { vs = "MARK", bonus = b / 100 } } } }
	end,
	{ needs = { status = "MARK" } }
)
boon(
	"spotlight",
	"Spotlight",
	"PENCIL",
	"MARK",
	"Every 2nd round, all enemies get a Mark: the next chase on each hits {1}% harder.",
	{ { 40 }, { 70 } },
	function(a)
		local light = { { op = "STATUS", status = "MARK", amount = a / 100, scope = "ENEMIES" } }
		return { rule = { when = { { on = "ROUND", every = 2, effects = light } } } }
	end
)

---------------------------------------------------------------------------
-- Burn, Poison and other messes
---------------------------------------------------------------------------

boon(
	"hot_potato",
	"Hot Potato",
	"PENCIL",
	"MESS",
	"The 2nd chase of every chain Burns the target. Burning enemies take {1}% more.",
	{ { 10 }, { 25 } },
	function(a)
		local burn = { { op = "STATUS", status = "BURN" } }
		return {
			rule = { when = { { on = "LINK", at = 2, effects = burn } }, hits = { { vs = "BURN", bonus = a / 100 } } },
		}
	end
)
boon(
	"wildfire",
	"Wildfire",
	"PENCIL",
	"MESS",
	"A chase on a Burning enemy sets {1} more on fire. Burning enemies take {2}% more.",
	{ { 1, 15 }, { 3, 25 } },
	function(a, b)
		return { rule = { spread = { status = "BURN", count = a }, hits = { { vs = "BURN", bonus = b / 100 } } } }
	end,
	{ needs = { status = "BURN" } }
)
boon(
	"bad_soup",
	"Bad Soup",
	"INK",
	"MESS",
	"The {2} chase of every chain Poisons all enemies.",
	{ { 3, "3rd" }, { 2, "2nd" } },
	function(a)
		local soup = { { op = "STATUS", status = "POISON", scope = "ENEMIES" } }
		return { rule = { when = { { on = "LINK", at = a, effects = soup } } } }
	end
)
boon(
	"soft_spot",
	"Soft Spot",
	"PENCIL",
	"MESS",
	"The first chase of every chain gives the target Defense Down for {1} turns.",
	{ { 2 }, { 4 } },
	function(a)
		local soft = { { op = "STATUS", status = "DEFENSE_DOWN", duration = a } }
		return { rule = { when = { { on = "LINK", at = 1, effects = soft } } } }
	end
)
boon(
	"brain_freeze",
	"Brain Freeze",
	"INK",
	"MESS",
	"The {2} chase of every chain Freezes the target. Brrr!",
	{ { 3, "3rd" }, { 2, "2nd" } },
	function(a)
		local freeze = { { op = "STATUS", status = "FREEZE" } }
		return { rule = { when = { { on = "LINK", at = a, effects = freeze } } } }
	end
)
boon(
	"pile_on",
	"Pile On",
	"INK",
	"MESS",
	"Every hit does {1}% more for each different debuff on the target.",
	{ { 12 }, { 20 } },
	function(a)
		return { rule = { hits = { { per = "DEBUFF", bonus = a / 100 } } } }
	end
)

---------------------------------------------------------------------------
-- Staying on your feet
---------------------------------------------------------------------------

boon(
	"high_five",
	"High Five",
	"PENCIL",
	"HEART",
	"Every chase heals your weakest hero for {1}% of max HP.",
	{ { 3 }, { 5 } },
	function(a)
		local heal = { { op = "HEAL", scale = "MAX_HP", mult = a / 100, scope = "LOWEST_HP_ALLY" } }
		return { rule = { when = { { on = "LINK", effects = heal } } } }
	end
)
boon(
	"paper_armor",
	"Paper Armor",
	"PENCIL",
	"HEART",
	"Everyone who chases gets a Shield of {1}% of max HP. Shields add up.",
	{ { 5 }, { 8 } },
	function(a)
		local fold = { { op = "SHIELD", scale = "MAX_HP", mult = a / 100, scope = "SELF", adds = true } }
		return { rule = { when = { { on = "LINK", effects = fold } } } }
	end
)
boon(
	"group_hug",
	"Group Hug",
	"INK",
	"HEART",
	"After a chain of 2 chases or more, the whole team heals {1}% of max HP.",
	{ { 5 }, { 8 } },
	function(a)
		local hug = { { op = "HEAL", scale = "MAX_HP", mult = a / 100, scope = "ALLIES" } }
		return { rule = { when = { { on = "CHAIN", from = 2, effects = hug } } } }
	end
)
boon(
	"stick_together",
	"Stick Together",
	"PENCIL",
	"HEART",
	"The team starts with a Shield of {1}%. If a hero falls, the others get one again, and Attack Up.",
	{ { 8 }, { 14 } },
	function(a)
		local shield = { op = "SHIELD", scale = "MAX_HP", mult = a / 100, scope = "ALLIES", adds = true }
		return {
			rule = {
				when = {
					{ on = "START", effects = { shield } },
					{ on = "FALL", effects = { shield, { op = "STATUS", status = "ATTACK_UP", scope = "ALLIES" } } },
				},
			},
		}
	end
)
boon(
	"packed_lunch",
	"Packed Lunch",
	"PENCIL",
	"HEART",
	"The team eats after every fight: {1}% of max HP back.",
	{ { 8 }, { 13 } },
	function(a)
		return { extra = { rest = a / 100 } }
	end
)
boon(
	"spare_page",
	"Spare Page",
	"GOLD",
	"HEART",
	"Once a run, when you lose a fight, tear out the page and try again with {1}% HP.",
	{ { 50 }, { 100 } },
	function(a)
		return { extra = { again = a / 100 } }
	end
)

---------------------------------------------------------------------------
-- Ults
---------------------------------------------------------------------------

boon(
	"drum_roll",
	"Drum Roll",
	"INK",
	"ULT",
	"After a chain of {1} chases or more, everyone's Ult is ready a turn sooner.",
	{ { 3 }, { 2 } },
	function(a)
		local roll = { { op = "ULT_CHARGE", scope = "ALLIES" } }
		return { rule = { when = { { on = "CHAIN", from = a, effects = roll } } } }
	end
)
boon(
	"big_entrance",
	"Big Entrance",
	"INK",
	"ULT",
	"Ults are ready {3} sooner when a fight starts, and hit {2}% harder.",
	{ { 1, 5, "a turn" }, { 2, 20, "2 turns" } },
	function(a, b)
		return { rule = { sooner = { ULT = a }, hits = { { slot = "ULT", bonus = b / 100 } } } }
	end,
	{ needs = { ults = true } }
)
boon(
	"follow_that",
	"Follow That!",
	"PENCIL",
	"ULT",
	"After an Ult, everyone's Skill is ready {3} sooner and the hero gets a Shield of {2}%.",
	{ { 1, 8, "a turn" }, { 2, 14, "2 turns" } },
	function(a, b)
		local effects = {
			{ op = "SKILL_CHARGE", count = a, scope = "ALLIES" },
			{ op = "SHIELD", scale = "MAX_HP", mult = b / 100, scope = "SELF", adds = true },
		}
		return { rule = { when = { { on = "ACTION", slot = "ULT", effects = effects } } } }
	end
)

---------------------------------------------------------------------------
-- The whole team
---------------------------------------------------------------------------

boon("sharp_pencil", "Sharp Pencil", "PENCIL", "TEAM", "The team has {1}% more ATK.", { { 12 }, { 20 } }, function(a)
	return { extra = { atk = a / 100 } }
end)
boon("thick_paper", "Thick Paper", "PENCIL", "TEAM", "The team has {1}% more HP.", { { 18 }, { 30 } }, function(a)
	return { extra = { hp = a / 100 } }
end)
boon(
	"glass_pencil",
	"Glass Pencil",
	"INK",
	"TEAM",
	"{1}% more ATK, but {2}% less HP. Careful, it's glass!",
	{ { 35, 15 }, { 50, 12 } },
	function(a, b)
		return { extra = { atk = a / 100, hp = -b / 100 } }
	end
)
boon(
	"sticker_album",
	"Sticker Album",
	"INK",
	"TEAM",
	"{1}% more HP and ATK for every boon you have, this one too.",
	{ { 2 }, { 3.5 } },
	function(a)
		return { extra = { perBoon = a / 100 } }
	end
)
boon(
	"small_but_loud",
	"Small but Loud",
	"PENCIL",
	"TEAM",
	"Your Rare and Epic heroes have {1}% more HP and ATK.",
	{ { 12 }, { 20 } },
	function(a)
		return { extra = { small = a / 100 } }
	end,
	{ needs = { small = true } }
)

---------------------------------------------------------------------------
-- Stains
---------------------------------------------------------------------------

boon("stain_heavy", "Heavy Ink", "PENCIL", "TEAM", "The team has {1}% less HP.", { { 12 } }, function(a)
	return { extra = { hp = -a / 100 } }
end, { bad = true })
boon("stain_dull", "Dull Tip", "PENCIL", "TEAM", "The team has {1}% less ATK.", { { 10 } }, function(a)
	return { extra = { atk = -a / 100 } }
end, { bad = true })
boon(
	"stain_yawn",
	"Yawns",
	"PENCIL",
	"ULT",
	"Ults are ready {1} turn later when a fight starts.",
	{ { 1 } },
	function(a)
		return { rule = { sooner = { ULT = -a } } }
	end,
	{ bad = true }
)
boon("stain_tangle", "Tangle", "PENCIL", "CHAIN", "Chains stop after {1} chases.", { { 4 } }, function(a)
	return { rule = { chainLimit = a } }
end, { bad = true })
boon(
	"stain_squeaky",
	"Squeaky Shoes",
	"PENCIL",
	"TEAM",
	"Enemies hear you coming and start with a Shield of {1}%.",
	{ { 12 } },
	function(a)
		return { extra = { foeShield = a / 100 } }
	end,
	{ bad = true }
)

---------------------------------------------------------------------------

local byId: { [string]: BoonDef } = {}
local good: { string }, bad: { string } = {}, {}
for _, def in list do
	assert(not byId[def.id], `two boons are called {def.id}`)
	byId[def.id] = def
	table.insert(if def.bad then bad else good, def.id)
end

return table.freeze({
	LEVELS = LEVELS,
	RARITIES = { "PENCIL", "INK", "GOLD" } :: { Rarity },
	byId = table.freeze(byId),
	good = table.freeze(good), -- every boon that can be offered, in order
	bad = table.freeze(bad), -- stains
})
