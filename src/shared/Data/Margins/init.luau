--!strict
-- The Margins, the messy edges of every page: a run of fights, odd events and rests
-- with a boss at the end, different every time. HP carries over, and boons change how
-- chains work until the run is over. All numbers are here; boons, events and bosses
-- have files of their own next to this one. Rules: Meta/Domains/Margins, battles:
-- Content/MarginFight, how to change things: docs/01-gameplay/margins.md.

local BattleTypes = require("../BattleSim/Types")
local Boons = require("@self/Boons")
local Bosses = require("@self/Bosses")
local Events = require("@self/Events")
local MetaTypes = require("../Meta/Types")
local Trim = require("@self/Trim")

export type Kind = "FIGHT" | "ELITE" | "EVENT" | "REST" | "BOSS"
export type Do = Events.Do
export type Option = Events.Option
export type Heat = { name: string, text: string }
export type Milestone = {
	id: string,
	text: string,
	reward: MetaTypes.Reward,
	-- What it takes; one of these.
	wins: number?,
	bosses: number?, -- different ones
	heat: number?, -- won at this one or higher
}

local Margins = {
	-- The map. Each row's three places are shuffled. The first row is always fights, the
	-- last rest is always right before the boss.
	LANES = 3,
	ROWS = {
		{ "FIGHT", "FIGHT", "FIGHT" },
		{ "FIGHT", "FIGHT", "EVENT" },
		{ "FIGHT", "EVENT", "FIGHT" },
		{ "ELITE", "FIGHT", "EVENT" },
		{ "REST", "EVENT", "FIGHT" },
		{ "FIGHT", "FIGHT", "EVENT" },
		{ "ELITE", "FIGHT", "EVENT" },
		{ "FIGHT", "EVENT", "FIGHT" },
		{ "REST", "REST", "REST" },
		{ "BOSS" },
	} :: { { Kind } },

	CROSSINGS = 0.75, -- how often two neighbors are joined

	-- Boons
	CHOICES = 3,
	WEIGHTS = { PENCIL = 62, INK = 30, GOLD = 8 } :: { [string]: number },
	SAME_THEME = 1.6, -- a boon that goes with one the run has comes this much more often
	SKIP_HEAL = 0.1, -- for taking none of them

	-- HP, as shares of max
	GET_UP = 0.35, -- a hero who fell in a fight that was won
	AFTER_FIGHT = 0.5, -- of what is missing, for everyone after a fight that was won
	REST_HEAL = 0.4,
	LEAST = 0.05, -- events never leave anyone with less

	-- A fight cut off by a crash or a lost connection starts again, the same as before.
	-- This often in one run; after that it counts as lost.
	BREAKS = 3,

	-- How strong the enemies are. They grow with the team that began the run, but
	-- slower, so a stronger team always has it easier.
	POWER = { from = 2000, least = 1700, grows = 0.92 },
	-- By row, on top of that.
	ROW_HP = { 0.72, 0.8, 0.88, 0.96, 1.04, 1.12, 1.2, 1.28, 1.36, 1.5 },
	ROW_ATK = { 0.72, 0.76, 0.8, 0.84, 0.88, 0.92, 0.96, 1, 1, 1 },
	FOE = { hp = 0.62, atk = 1.36 },
	ELITE = { hp = 1.1, atk = 1, boss = 1.4 }, -- `boss`: HP of its leader
	BOSS = { hp = 0.92, atk = 1 },

	-- What it pays. A page is a fixed bit of everything; a week pays so many.
	PAGE = { GOLD = 250, UNIT_XP = 60, GEAR_ORE = 4, AWAKEN_MAT = 1 },
	PAGES_A_WEEK = 30,
	PAGES = { FIGHT = 1, ELITE = 2, BOSS = 4 } :: { [string]: number },
}

---------------------------------------------------------------------------
-- Smudges: how hard a run is. Each has the rules of all before it, and opens when a
-- run at the one before was won.
---------------------------------------------------------------------------

Margins.HEATS = {
	{ name = "Thicker Ink", text = "Enemies have 6% more HP and ATK." },
	{ name = "Hard Benches", text = "Rests heal a quarter instead of 40%." },
	{ name = "Wrapped Up", text = "Elites and bosses start with a Shield of 12%." },
	{ name = "Muddy Shoes", text = "You start with a stain." },
	{ name = "Even Thicker Ink", text = "Enemies have 6% more HP and ATK, again." },
	{ name = "Short Menu", text = "Only 2 boons to pick from, not 3." },
	{ name = "Wobbly Knees", text = "Heroes who fell get up with 15% HP, not 35%." },
	{ name = "Bigger Paper", text = "Bosses have 20% more HP." },
	{ name = "Fewer Snacks", text = "After a fight you get back a quarter of the missing HP, not half." },
	{ name = "Ink All the Way Down", text = "Enemies have 5% more HP and ATK, and you start with one more stain." },
} :: { Heat }

-- A harder run ends with more pages.
function Margins.bossPages(heat: number): number
	return Margins.PAGES.BOSS + heat // 2
end

export type Rules = {
	foes: number, -- HP and ATK
	rest: number,
	shield: number, -- of elites and bosses
	stains: number,
	choices: number,
	getUp: number,
	bossHp: number,
	afterFight: number, -- of what is missing
}

function Margins.rules(heat: number): Rules
	return {
		foes = 1 + (if heat >= 1 then 0.06 else 0) + (if heat >= 5 then 0.06 else 0) + (if heat >= 10 then 0.05 else 0),
		rest = if heat >= 2 then 0.25 else Margins.REST_HEAL,
		shield = if heat >= 3 then 0.12 else 0,
		stains = (if heat >= 4 then 1 else 0) + (if heat >= 10 then 1 else 0),
		choices = if heat >= 6 then Margins.CHOICES - 1 else Margins.CHOICES,
		getUp = if heat >= 7 then 0.15 else Margins.GET_UP,
		bossHp = if heat >= 8 then 1.2 else 1,
		afterFight = if heat >= 9 then 0.25 else Margins.AFTER_FIGHT,
	}
end

---------------------------------------------------------------------------
-- The battlefield of elite fights: a rule both sides play by.
---------------------------------------------------------------------------

local fields: { BattleTypes.FieldDef } = {
	{
		id = "margin_paint",
		name = "Fresh Paint",
		text = "Every 2nd round, one fighter on each side gets a Mark: the next chase hurts more.",
		pulses = {
			{ every = 2, on = "RANDOM_EACH", name = "Splotch", effects = { { op = "STATUS", status = "MARK" } } },
		},
	},
	{
		id = "margin_echo",
		name = "Big Panels",
		text = "From the 3rd chase of a chain on, chases hit 30% harder.",
		longChain = { from = 3, bonus = 0.3 },
	},
	{
		id = "margin_ice",
		name = "Slippery Page",
		text = "Every 3rd round, one fighter on each side freezes.",
		pulses = {
			{ every = 3, on = "RANDOM_EACH", name = "Whoops", effects = { { op = "STATUS", status = "FREEZE" } } },
		},
	},
	{
		id = "margin_hop",
		name = "Bouncy Page",
		text = "Everyone may chase twice in one chain.",
		chases = 2,
	},
	{
		id = "margin_drip",
		name = "Dripping Ink",
		text = "Every 2nd round, ink drips on the front row: 5% of max HP.",
		pulses = {
			{ every = 2, on = "FRONT", name = "Drip", effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.05 } } },
		},
	},
	{
		id = "margin_cocoa",
		name = "Cocoa Stain",
		text = "Every 3rd round, the most tired fighter on each side heals 10%.",
		pulses = {
			{
				every = 3,
				on = "LOWEST_EACH",
				name = "Slurp",
				effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.1 } },
			},
		},
	},
}
Margins.fields = {} :: { [string]: BattleTypes.FieldDef }
Margins.fieldOrder = {} :: { string }
for _, field in fields do
	Margins.fields[field.id] = field
	table.insert(Margins.fieldOrder, field.id)
end

---------------------------------------------------------------------------
-- Once each, for good.
---------------------------------------------------------------------------

Margins.MILESTONES = {
	{
		id = "first",
		text = "Win a run",
		wins = 1,
		reward = { resources = { GOLD = 2000, GEAR_ORE = 40 }, cosmetics = { "title_margin_doodler" } },
	},
	{
		id = "heat2",
		text = "Win with 2 smudges",
		heat = 2,
		reward = { resources = { GOLD = 2000, AWAKEN_MAT = 15 }, cosmetics = { "trail_ink_drops" } },
	},
	{
		id = "wins5",
		text = "Win 5 runs",
		wins = 5,
		reward = { resources = { GOLD = 3000, UNIT_XP = 800 } },
	},
	{
		id = "bosses",
		text = "Beat every boss once",
		bosses = #Bosses.order,
		reward = { resources = { GOLD = 4000, GEAR_ORE = 80 }, cosmetics = { "frame_torn_page" } },
	},
	{
		id = "heat5",
		text = "Win with 5 smudges",
		heat = 5,
		reward = { resources = { GOLD = 4000, AWAKEN_MAT = 25 }, cosmetics = { "title_smudge_proof" } },
	},
	{
		id = "heat10",
		text = "Win with all 10 smudges",
		heat = 10,
		reward = { resources = { GOLD = 6000, AWAKEN_MAT = 40 }, cosmetics = { "title_off_the_page" } },
	},
} :: { Milestone }

Margins.boons = Boons
Margins.events = Events
Margins.bosses = Bosses
Margins.trim = Trim -- line-up -> how strong it is made; written by tools/margin_check

return table.freeze(Margins)
