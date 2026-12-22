--!strict
-- Battles that aren't stages: how the Battle screen shows them. A mode answers
-- for every stage id that starts with its name and a dash, like its server side
-- (Services/BattleService). To add one, write a module of type `Mode` next to
-- the mode's own screen and list it in MODES.
--
-- Such a battle has no START OVER, REPEAT or stars, and going back leads to the
-- screen it was started from. Units wear `ticket.mode.skins` (battle unit id ->
-- cosmetic id).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaMode = require("../Arena/BattleMode")
local RaidMode = require("../Raid/BattleMode")
local Results = require("./Results")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

export type Mode = {
	-- Known before the server answers.
	tint: { number },
	-- "MOONRUNNER": who or what is fought. Shown at the start and on the result.
	title: (ticket: Protocol.BattleTicket) -> string,
	note: (ticket: Protocol.BattleTicket) -> string?, -- a line below it at the start
	-- What leaving early costs, asked before it happens. Nil: it costs nothing.
	leaveCost: (ticket: Protocol.BattleTicket) -> string?,
	-- The big word after the battle. Nil: VICTORY! or DEFEAT.
	headline: ((won: boolean) -> string)?,
	-- Draws the mode's part of the result (from `x`, `y`, `width` wide) and says
	-- how much height it took. Rewards in `data.granted` are drawn below it.
	result: (parent: Frame, ticket: Protocol.BattleTicket, data: any, x: number, y: number, width: number) -> number,
	-- The buttons after the battle. `again` starts another stage id.
	choices: (ticket: Protocol.BattleTicket, data: any, again: (stageId: string) -> ()) -> { Results.Choice },
	-- A finished battle to watch, for stage ids that are only that: nothing is
	-- asked of the server and nothing is paid. `text` says how it ended.
	tape: ((stageId: string) -> Tape?)?,
}
export type Tape = { ticket: Protocol.BattleTicket, inputs: { any }, text: string }

local MODES: { [string]: Mode } = {
	arena = ArenaMode :: Mode,
	raid = RaidMode :: Mode,
}

local Modes = {}

function Modes.find(stageId: string): Mode?
	return MODES[string.match(stageId, "^(%a+)%-") or ""]
end

return Modes
