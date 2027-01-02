--!strict
-- What the client and server say to each other. One RemoteFunction and one
-- RemoteEvent carry everything but the plaza, which has two events of its own.
-- They live in ReplicatedStorage.Net, made by the server at boot.
--
-- Request(name, args) -> Types.Result
--   Any public Meta action ("Summon.pull"), or one of SERVER_REQUESTS. A second
--   value is the `n` of the newest Sync by then: Roblox promises no order between
--   the two, so App/Net waits for that Sync before it hands over the answer.
-- Sync(message: Sync)
--   Sent after every change. The first one is complete.
-- Plaza(message: PlazaMessage), and from the client Plaza(what, value):
--   "HERE"; "AWAY", "BATTLE" or "MENU"; "EMOTE", id; "HIT" (the training dummy)
-- PlazaMoves(buffer), see Net/PlazaCodec; from the client PlazaMoves(x, lane):
--   where it wants to walk

local Auction = require("../Meta/State/Auction")
local Types = require("../Meta/Types")

export type Session = {
	serverNow: number, -- UTC seconds when sent; the client keeps the offset
	flags: { [string]: boolean },
	passes: { [string]: boolean }, -- skuId -> active, gifted ones included
	trials: { [string]: boolean }, -- skuId -> active only as a free trial, so still for sale
	previewUnits: boolean,
	testPurchases: boolean, -- products without an asset id can be test-bought
	serverXpMult: number,
	disabledArt: { [string]: boolean }, -- unit ids whose art was taken down: show the stand-in
	disabledProducts: { [string]: boolean }, -- SKUs taken off sale
	celebration: { fromName: string, endsAt: number }?,
	policy: { ready: boolean, paidRandomRestricted: boolean, paidTrading: boolean, ads: boolean },
}

export type Sync = {
	n: number?, -- 1 for the player's first, then one more each time
	full: boolean?, -- `sections` is the whole profile
	sections: { [string]: any }?, -- changed top-level Profile sections
	session: Session?,
	notice: { kind: string, text: string }?, -- e.g. MYTHIC_PULL, CELEBRATION
	raid: RaidLive?, -- the raids of this server, all of it every time
	guild: GuildLive?, -- the player's guild, all of it every time
}

export type RaidLobby = {
	id: string,
	boss: string,
	difficulty: string,
	people: { { name: string, unitId: string, skin: string? } }, -- the host first
}
export type RaidMember = {
	userId: number,
	name: string,
	unitId: string,
	skin: string?,
	power: number, -- of their active team
	ready: boolean,
	here: boolean,
	fighting: boolean,
	done: boolean,
	damage: number,
	battles: number,
	best: number, -- longest chain, in hits
}
-- `n` counts up, so a client can tell what it has shown. Kinds and values: JOIN,
-- LEFT, START, HIT (damage), COMBO (hits), CHEER (emote id), WON, LOST.
export type RaidNews = { n: number, kind: string, userId: number, name: string, value: any }
export type RaidView = {
	id: string,
	boss: string,
	difficulty: string,
	phase: "LOBBY" | "FIGHT" | "OVER",
	host: number,
	hp: number,
	max: number,
	endsAt: number, -- when the last battle can begin
	fair: number, -- once it is over: an equal part of the damage
	won: boolean,
	members: { RaidMember },
	news: { RaidNews },
	-- Of the player it is sent to:
	spent: { string }, -- units that have fought
	battle: string?, -- stageId of a battle that is still open
	reward: any?, -- what Raid.settle answered
}
export type RaidLive = { lobbies: { RaidLobby }, room: RaidView? }

-- A guild in a list.
export type GuildCard = {
	id: string,
	name: string,
	emblem: string, -- Data/Guilds.emblems
	door: string, -- "OPEN", or "ASK": the leader lets people in
	members: number,
	level: number,
	points: number, -- this week
}
export type GuildMember = {
	userId: number,
	name: string,
	unitId: string,
	skin: string?,
	role: "LEADER" | "OFFICER" | "MEMBER",
	points: number, -- these three: this week
	damage: number,
	attacks: number,
	seenAt: number, -- to the hour
}
export type GuildRequest = { userId: number, name: string, unitId: string, skin: string?, at: number }
export type GuildView = {
	id: string,
	name: string,
	emblem: string,
	door: string,
	members: { GuildMember }, -- the leader first, then by points
	requests: { GuildRequest }, -- for the leader and officers
	progress: { weeks: { { week: number, points: number, damage: number } }, total: number }, -- this week first
}
export type GuildLive = { guild: GuildView? }

-- What everyone on the plaza may see of a player. Made by the server.
export type PlazaLook = {
	userId: number,
	name: string,
	unit: string,
	skin: string?,
	title: string?,
	aura: string?,
	trail: string?,
	pet: string?, -- the pet walking behind them
	vip: boolean,
	stars: number,
	best: number, -- best wave
	gifts: boolean, -- takes gifts
	guild: { name: string, emblem: string }?,
}

-- `slot` stands for the player in every later message.
export type PlazaPerson = {
	slot: number,
	x: number,
	lane: number,
	toX: number,
	toLane: number,
	look: PlazaLook,
	away: string?, -- "BATTLE" or "MENU"
}

export type PlazaMessage =
	{ kind: "ENTER", you: number, people: { PlazaPerson } } -- answers HERE
	| { kind: "JOIN", person: PlazaPerson }
	| { kind: "LEAVE", slot: number }
	| { kind: "LOOK", slot: number, look: PlazaLook }
	| { kind: "AWAY", slot: number, away: string? }
	| { kind: "EFFECTS", effects: { { slot: number, emote: string?, hit: number? } } }

-- A battle the client may play. The server replays it from the same ticket.
export type BattleTicket = {
	battleId: string,
	stageId: string, -- "s1-01", "h1-01", "wave-17", "dummy", "prologue", or a mode's: "arena-2"
	teamA: any, -- BattleSim.TeamSnapshot
	teamB: any,
	seed: number,
	options: any, -- BattleSim.BattleOptions
	mode: any?, -- what a mode wants the screen to show, e.g. Domains/Arena.Mode
}

-- What Auction.browse shows. "" means any.
export type MarketFilter = {
	kind: string, -- "COPY" or "GEAR"
	rarity: string, -- copies
	unit: string,
	slot: string, -- gear
	quality: string,
}
export type MarketCard = {
	id: string, -- of the listing
	sellerId: number,
	sellerName: string,
	price: number,
	expiresAt: number,
	item: Auction.Goods,
}
export type MarketPage = { cards: { MarketCard }, page: number, pages: number, total: number }

local Protocol = {
	FOLDER = "Net",
	REQUEST = "Request",
	SYNC = "Sync",
	PLAZA = "Plaza",
	PLAZA_MOVES = "PlazaMoves",

	-- Requests the server answers itself instead of passing to Meta.run.
	SERVER_REQUESTS = {
		["Session.hello"] = {}, -- client is ready: answers with a full Sync
		["Battle.begin"] = { stageId = "string" }, -- -> BattleTicket
		["Battle.finish"] = { battleId = "string", inputs = "inputs" }, -- -> settlement
		["Battle.abandon"] = { battleId = "string" },
		["Arena.find"] = {}, -- puts three new rivals in profile.arena.opponents
		["Arena.spar"] = { userId = "number" }, -- someone in this server -> { stageId } to begin
		["Shop.prompt"] = { skuId = "string", placement = "string" }, -- opens the Roblox prompt
		["Shop.prices"] = {}, -- -> { [skuId]: live Robux price }
		["Gift.recipients"] = {}, -- -> players in this server who accept gifts
		["Gift.prompt"] = { skuId = "string", userId = "number" },
		-- The auction house. Everything but browse and price changes profile.auction.
		["Auction.browse"] = { -- a MarketFilter -> MarketPage
			kind = "string",
			rarity = "string",
			unit = "string",
			slot = "string",
			quality = "string",
			sort = "string", -- "CHEAP" or "DEAR" first
			page = "number",
		},
		["Auction.price"] = { kind = "string", id = "string" }, -- -> { percent? } for Data/Auction.suggest
		["Auction.sync"] = {}, -- looks up what happened to the player's listings
		["Auction.sell"] = { uid = "string", price = "number" }, -- -> { listingId, live }
		["Auction.takeBack"] = { listingId = "string" }, -- -> { item }
		["Auction.collect"] = { listingId = "string" }, -- -> { gold } for a sold one
		["Auction.buy"] = { listingId = "string" }, -- -> { item, price, added? } or { pending }
		-- Co-op raids of this server. What changes comes in Sync.raid.
		["Raid.create"] = { boss = "string", difficulty = "string" },
		["Raid.join"] = { raidId = "string" },
		["Raid.leave"] = {}, -- also closes the results
		["Raid.ready"] = {}, -- on and off
		["Raid.kick"] = { userId = "number" }, -- the host only
		["Raid.start"] = {}, -- the host only
		["Raid.done"] = {}, -- no more battles from this player
		["Raid.cheer"] = { emote = "string" }, -- one of Data/Plaza.EMOTES
		-- Guilds. What changes comes in Sync.guild and profile.guild.
		["Guild.sync"] = {}, -- a fresh look at the player's guild
		["Guild.browse"] = { query = "string" }, -- "" or a whole name -> { cards = { GuildCard } }
		["Guild.top"] = {}, -- -> { cards }, the most points of this week first
		["Guild.create"] = { name = "string", emblem = "string", door = "string" },
		["Guild.join"] = { guildId = "string" }, -- -> { joined }; false: the leader was asked
		["Guild.cancel"] = {}, -- takes that back
		["Guild.leave"] = {}, -- -> { granted? }
		["Guild.answer"] = { userId = "number", answer = "string" }, -- "YES" or "NO"; leader and officers
		["Guild.remove"] = { userId = "number" }, -- leader and officers
		["Guild.officer"] = { userId = "number" }, -- on and off; this and the next two: the leader only
		["Guild.lead"] = { userId = "number" }, -- hands the guild over
		["Guild.edit"] = { emblem = "string", door = "string" },
		["Guild.collect"] = {}, -- -> { granted }: the chest and the boss
		["Leaders.top"] = { board = "string" }, -- -> { rows = { { userId, name, score } } }, best first
	} :: { [string]: { [string]: string } },
}

export type Result = Types.Result

return table.freeze(Protocol)
