--!strict
-- What the client and server say to each other. One RemoteFunction and one
-- RemoteEvent carry everything; both live in ReplicatedStorage.Net, made by the
-- server at boot.
--
-- Request(name, args) -> Types.Result
--   Any public Meta action ("Summon.pull"), or one of SERVER_REQUESTS.
-- Sync(message: Sync)
--   Sent after every change. The first one is complete.

local Types = require("../Meta/Types")

export type Session = {
	serverNow: number, -- UTC seconds when sent; the client keeps the offset
	flags: { [string]: boolean },
	passes: { [string]: boolean }, -- skuId -> active, gifted ones included
	trials: { [string]: boolean }, -- skuId -> active only as a free trial, so still for sale
	previewUnits: boolean,
	isStudio: boolean, -- products without an asset id can be test-bought
	serverXpMult: number,
	disabledArt: { [string]: boolean }, -- unit ids whose art was taken down: show the stand-in
	celebration: { fromName: string, endsAt: number }?,
	policy: { ready: boolean, paidRandomRestricted: boolean, paidTrading: boolean, ads: boolean },
}

export type Sync = {
	full: boolean?, -- `sections` is the whole profile
	sections: { [string]: any }?, -- changed top-level Profile sections
	session: Session?,
	notice: { kind: string, text: string }?, -- e.g. MYTHIC_PULL, CELEBRATION
}

-- A battle the client may play. The server replays it from the same ticket.
export type BattleTicket = {
	battleId: string,
	stageId: string, -- "s1-01", "wave-17", "dummy" or "prologue"
	teamA: any, -- BattleSim.TeamSnapshot
	teamB: any,
	seed: number,
	options: any, -- BattleSim.BattleOptions
}

local Protocol = {
	FOLDER = "Net",
	REQUEST = "Request",
	SYNC = "Sync",

	-- Requests the server answers itself instead of passing to Meta.run.
	SERVER_REQUESTS = {
		["Session.hello"] = {}, -- client is ready: answers with a full Sync
		["Battle.begin"] = { stageId = "string" }, -- -> BattleTicket
		["Battle.finish"] = { battleId = "string", inputs = "inputs" }, -- -> settlement
		["Battle.abandon"] = { battleId = "string" },
		["Shop.prompt"] = { skuId = "string", placement = "string" }, -- opens the Roblox prompt
		["Shop.prices"] = {}, -- -> { [skuId]: live Robux price }
		["Gift.recipients"] = {}, -- -> players in this server who accept gifts
		["Gift.prompt"] = { skuId = "string", userId = "number" },
	} :: { [string]: { [string]: string } },
}

export type Result = Types.Result

return table.freeze(Protocol)
