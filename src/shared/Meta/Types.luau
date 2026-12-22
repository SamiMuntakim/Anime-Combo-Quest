--!strict
-- Type contracts for the meta game: everything outside a battle (economy,
-- summons, shop, quests, liveops). Meta/ is pure like BattleSim/: no Roblox
-- APIs, no os.time, no math.random. Time, dice and live entitlements come in
-- through Ctx, so the same code runs on the server, in Lune and in UI previews.
--
-- Profile tables are saved to a DataStore: string keys or gap-free arrays only,
-- never both in one table, and no Instances, functions or NaN.

export type Rarity = "RARE" | "EPIC" | "LEGENDARY" | "MYTHIC"
export type ResourceId = "GOLD" | "FREE_GEMS" | "UNIT_XP" | "AWAKEN_MAT" | "GEAR_ORE"
export type GearSlot = "WEAPON" | "CHARM"
export type GearQuality = "COMMON" | "REFINED" | "MASTERWORK"
export type StatId = "HP" | "ATK" | "DEF" | "CRIT_RATE" | "CRIT_DMG"
export type CosmeticKind = "SKIN" | "FRAME" | "TITLE" | "AURA" | "TRAIL" | "FINISHER_SOUND" | "VICTORY_POSE"

-- Fixed contents only. Nothing in a Reward is random; summons are the one
-- random system and they only take FREE_GEMS.
export type Reward = {
	resources: { [string]: number }?, -- ResourceId -> amount
	gear: { { defId: string, secondary: StatId? } }?,
	units: { string }?, -- a duplicate turns into Awakening Shards
	cosmetics: { string }?,
	eventTokens: number?, -- ignored when no event is running
	seasonXp: number?, -- ignored when no season is running
}

export type RosterUnit = {
	level: number,
	awakening: number, -- 0..3
	weapon: string?, -- gear uid
	charm: string?,
	skin: string?, -- cosmetic id
	obtainedAt: number,
}

export type GearInstance = {
	defId: string,
	level: number, -- 0..5
	secondary: StatId,
	origin: string, -- ledger source that made it
	paidDerived: boolean,
	bound: boolean, -- always true until trading exists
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
	-- More of the same goes into this item instead of a new one, and a refund can
	-- find it: "quests", or "paid:<season id>".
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
	voucher: boolean?, -- a season's premium that gave a voucher instead
}

export type Settings = {
	music: number, -- 0..1
	sfx: number,
	impact: number,
	vfxQuality: "LOW" | "MED" | "HIGH",
	reducedMotion: boolean,
	autoBattle: boolean,
	skipSummonReveal: boolean,
	refuseGifts: boolean,
}

export type Profile = {
	schemaVersion: number,
	createdAt: number,
	wallet: { [string]: number },
	roster: { [string]: RosterUnit },
	gear: { [string]: GearInstance },
	cosmetics: { [string]: Entitlement },
	equipped: { [string]: string }, -- CosmeticKind -> cosmetic id (skins live on the unit)
	teams: { active: number, presets: { TeamPreset }, showcase: string },
	story: { stars: { [string]: number }, chests: { [string]: boolean } },
	-- `run`: last wave won in the current run, 0 without one
	waves: { best: number, checkpoint: number, run: number, claimed: { [string]: boolean } },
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
	},
	settings: Settings,
	ftue: { step: string, skipped: boolean },
}

-- One line of the economy / analytics log. The server forwards these.
export type LogEntry = { name: string, fields: { [string]: any } }

export type Ctx = {
	now: number, -- UTC seconds
	roll: () -> number, -- 0 <= n < 1, private server dice
	newId: () -> string, -- unique id (GUID on the server)
	flags: { [string]: boolean }, -- see Flags
	passes: { [string]: boolean }, -- skuId -> active right now; live, never saved
	previewUnits: boolean, -- Studio only: also use units marked isFixture
	serverXpMult: number, -- 1, or more during a server celebration
	findCode: (code: string) -> any, -- CodeDef? from server-private data
	log: { LogEntry }, -- filled while an action runs
}

export type Ok = { ok: true, data: any }
export type Err = { ok: false, err: string } -- UPPER_SNAKE code; the client owns the wording
export type Result = Ok | Err

export type ArgType = "string" | "string?" | "number" | "number?" | "boolean" | "boolean?" | "strings" | "strings?"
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
