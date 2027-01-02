--!strict
-- Type contracts for the meta game: everything outside a battle (economy,
-- summons, shop, quests, liveops). Meta/ is pure like BattleSim/: no Roblox
-- APIs, no os.time, no math.random. Time, dice and live entitlements come in
-- through Ctx, so the same code runs on the server, in Lune and in UI previews.
--
-- Profile tables are saved to a DataStore: string keys or gap-free arrays only,
-- never both in one table, and no Instances, functions or NaN.

local Arena = require("./State/Arena")
local Auction = require("./State/Auction")
local Codex = require("./State/Codex")
local Guild = require("./State/Guild")
local HeroStories = require("./State/HeroStories")
local Hub = require("./State/Hub")
local Margins = require("./State/Margins")
local Pets = require("./State/Pets")
local Raid = require("./State/Raid")
local Trials = require("./State/Trials")

export type Rarity = "RARE" | "EPIC" | "LEGENDARY" | "MYTHIC"
export type ResourceId =
	"GOLD"
	| "FREE_GEMS" -- earned; also in Robux bundles and VIP
	| "PAID_GEMS" -- Robux only; pay for the paid 10x summon and nothing else
	| "SUMMON_POINTS" -- one per normal pull; traded for a unit you pick
	| "UNIT_XP"
	| "AWAKEN_MAT"
	| "GEAR_ORE"
export type GearSlot = "WEAPON" | "CHARM"
export type GearQuality = "COMMON" | Rarity -- plain gear goes from COMMON to LEGENDARY, unique items from RARE up
export type StatId = "HP" | "ATK" | "DEF" | "CRIT_RATE" | "CRIT_DMG"
export type CosmeticKind = "SKIN" | "FRAME" | "TITLE" | "AURA" | "TRAIL" | "FINISHER_SOUND" | "VICTORY_POSE"

-- Fixed contents only: whatever is luck was rolled before it got here. That is summons,
-- which take gems and nothing else, and the unique items of bosses (Data/Drops).
export type Reward = {
	resources: { [string]: number }?, -- ResourceId -> amount
	gear: { { defId: string, secondary: StatId? } }?,
	units: { string }?, -- see Ledger.addUnit for what an extra one does
	pets: { string }?, -- pet ids, each a new pet at level 1
	cosmetics: { string }?,
	eventTokens: number?, -- ignored when no event is running
	seasonXp: number?, -- ignored when no season is running
}

export type RosterUnit = {
	level: number,
	xp: number?, -- from fights, towards the next level (Meta/FightXp)
	awakening: number, -- 0..5
	grade: number, -- 0..5, the "+" on screen: one per copy used; a small stat bonus
	weapon: string?, -- gear uid
	charm: string?,
	skin: string?, -- cosmetic id
	crest: string?, -- Data/Crests
	crestLevel: number?, -- 0..5, kept when the crest changes
	obtainedAt: number,
}

-- An extra copy of a unit, in the bag. The player spends it for +1 on that unit, or
-- sells it if it is a Legendary or Mythic.
export type CopyInstance = {
	unitId: string,
	originSource: string, -- ledger source that made it
	paid: boolean, -- Robux may have paid for it: IsPaidItemTradingAllowed applies
	createdAt: number,
}

export type GearInstance = {
	defId: string,
	level: number, -- 0..Economy.GEAR_MAX_LEVEL
	secondary: StatId,
	origin: string, -- ledger source that made it
	paidDerived: boolean,
	bound: boolean, -- can't be sold to other players
	favorite: boolean,
	createdAt: number,
}

export type EntitlementSource = "PASS" | "PRODUCT" | "GIFT" | "EARNED"
export type Entitlement = { source: EntitlementSource, purchaseId: string?, at: number }

export type TeamPreset = { name: string, slots: { string } } -- always 4 entries; "" = empty

-- Counter values that belong to one day / week / event / season. When `key` no
-- longer matches the current period the bucket starts over (see Counters).
export type Bucket = { key: string, values: { [string]: number }, claimed: { [string]: boolean } }

export type InboxItem = {
	id: string,
	kind: "GIFT" | "SYSTEM" | "REFUND_NOTICE",
	title: string,
	body: string,
	reward: Reward?,
	fromName: string?,
	purchaseId: string?,
	skuId: string?, -- a gift: the product inside, handed over when it is opened
	-- More of the same goes into this item instead of a new one, and a refund can
	-- find it: "quests", "vip", or "paid:<season id>".
	stack: string?,
	at: number,
}

export type Receipt = {
	purchaseId: string,
	skuId: string,
	at: number,
	robux: number,
	grantVersion: number,
	refunded: boolean,
	voucher: boolean?, -- it gave vouchers instead of the item
	gave: { [string]: number }?, -- the resources it really gave: doubled, or without gems
	counted: boolean?, -- it is in `commerce.bought`
	placement: string?, -- where in the game it was bought, for analytics
}

-- A pass a player owns without having bought it on Roblox: a gift, or part of a
-- bundle. The server adds these to the passes Roblox reports.
export type Perk = { purchaseId: string, at: number, fromName: string? }

export type Settings = {
	music: number, -- 0..1
	sfx: number,
	impact: number,
	vfxQuality: "LOW" | "MED" | "HIGH",
	battleSpeed: "1" | "2" | "3",
	reducedMotion: boolean,
	autoBattle: boolean,
	skipSummonReveal: boolean,
	refuseGifts: boolean,
	storyScenes: boolean,
	teamCutscene: boolean,
}

export type Profile = {
	schemaVersion: number,
	createdAt: number,
	wallet: { [string]: number },
	roster: { [string]: RosterUnit },
	copies: { [string]: CopyInstance }, -- by uid
	gear: { [string]: GearInstance },
	gearSeen: { [string]: number }, -- by GearSlot: when the player last looked; what came later is NEW
	cosmetics: { [string]: Entitlement },
	equipped: { [string]: string }, -- CosmeticKind -> cosmetic id (skins live on the unit)
	teams: { active: number, presets: { TeamPreset }, showcase: string },
	-- `scene`: how far the story has been told, see Domains/Story
	-- `dry`: wins in a row over a boss without its unique item, by stage (Data/Drops)
	-- `goal`: for a stage with two stars, which one came with the win: 2 or 3
	story: {
		stars: { [string]: number },
		chests: { [string]: boolean },
		scene: number,
		dry: { [string]: number },
		goal: { [string]: number },
	},
	-- `run`: last wave won in the current run, 0 without one. `revives`: used in it.
	-- `lost`: the wave that ended the last run, until a new one starts
	-- `tries`: how often the next wave of the run was begun and not finished
	waves: {
		best: number,
		checkpoint: number,
		run: number,
		revives: number,
		lost: number,
		tries: number,
		claimed: { [string]: boolean },
	},
	pity: { [string]: { epic: number, legendary: number, mythic: number } }, -- per pity family
	counters: { life: Bucket, day: Bucket, week: Bucket, event: Bucket, season: Bucket },
	checkIn: { days: number, lastDay: number, claimed: { [string]: boolean } },
	codes: { [string]: number }, -- code id -> time redeemed
	event: { id: string, tokens: number, bought: { [string]: number } },
	season: { id: string, xp: number, premium: boolean, free: { [string]: boolean }, paid: { [string]: boolean } },
	commerce: {
		receipts: { Receipt }, -- newest last, capped; the durable archive is a DataStore
		xpHelper: { { purchaseId: string, winsLeft: number } }, -- used in order
		inbox: { InboxItem },
		vouchers: { [string]: number }, -- cosmetic tier -> count
		wishlist: { [string]: boolean },
		perks: { [string]: Perk }, -- pass skuId -> how it was got
		bought: { [string]: number }, -- skuId -> times, for one-per-account items and first-time doubles
		robuxGems: boolean, -- has ever had gems that Robux paid for
		gemDebt: { [string]: number }, -- gems taken back by a refund after they were spent
		vipDay: number, -- last UTC day the VIP gems were handed out; -1 never
		revives: number, -- bought and not used yet
	},
	pets: Pets.State,
	arena: Arena.State,
	raid: Raid.State,
	guild: Guild.State,
	auction: Auction.State,
	hub: Hub.State,
	trials: Trials.State,
	heroStories: HeroStories.State,
	codex: Codex.State,
	margins: Margins.State,
	settings: Settings,
	-- `seen`: features (Domains/Ftue) the player has visited since they opened.
	ftue: { step: string, skipped: boolean, seen: { [string]: boolean } },
}

-- One line of the economy / analytics log. The server forwards these.
export type LogEntry = { name: string, fields: { [string]: any } }

export type Ctx = {
	now: number, -- UTC seconds
	roll: () -> number, -- 0 <= n < 1, private server dice
	newId: () -> string, -- unique id (GUID on the server)
	flags: { [string]: boolean }, -- see Flags
	passes: { [string]: boolean }, -- skuId -> active right now, gifted ones included
	trials: { [string]: boolean }, -- the ones active only through a free trial
	passesPending: boolean?, -- Roblox hasn't said yet, so `passes` may miss some
	restricted: boolean, -- Roblox bars this player from paid random items
	policyPending: boolean?, -- Roblox hasn't said yet, so `restricted` is only a safe guess
	canTrade: boolean, -- Roblox lets this player trade items that Robux paid for
	previewUnits: boolean, -- Isolated tests may include fixtures and upcoming units
	serverXpMult: number, -- 1, or more during a server celebration
	findCode: (code: string) -> any, -- CodeDef? from server-private data
	log: { LogEntry }, -- filled while an action runs
}

export type Ok = { ok: true, data: any }
export type Err = { ok: false, err: string } -- UPPER_SNAKE code; the client owns the wording
export type Result = Ok | Err

-- "data" is any value the server worked out itself, so only for internal actions.
export type ArgType =
	"string"
	| "string?"
	| "number"
	| "number?"
	| "boolean"
	| "boolean?"
	| "strings"
	| "strings?"
	| "data"
	| "data?"
export type Action = {
	args: { [string]: ArgType },
	-- Server code only (battle settlement, receipts...). Clients can't call it.
	internal: boolean?,
	-- May change `p` freely: Actions runs it on a copy and keeps it only when
	-- the result is ok.
	run: (p: Profile, ctx: Ctx, args: any) -> Result,
}

export type Domain = { actions: { [string]: Action } }

return nil
