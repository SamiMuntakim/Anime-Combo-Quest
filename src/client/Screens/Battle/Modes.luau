--!strict
-- Battles that aren't stages: how the Battle screen shows them. A mode answers
-- for every stage id that starts with its name and a dash, like its server side
-- (Services/BattleService). To add one, write a module of type `Mode` next to
-- the mode's own screen and list it in MODES.
--
-- Such a battle has no REPEAT or stars, START OVER only if it says so, and going
-- back leads to the screen it was started from. Units wear `ticket.mode.skins` (battle unit id ->
-- cosmetic id).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaMode = require("../Arena/BattleMode")
local RaidMode = require("../Raid/BattleMode")
local Results = require("./Results")
local TrialMode = require("../Trials/BattleMode")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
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
	restart: boolean?, -- START OVER in the pause menu
	plain: boolean?, -- the result doesn't list the best combo and the chases
	-- For a mode with its own idea of winning: follows the battle and may draw on
	-- `over`. See Follow.
	follow: ((over: Frame, ticket: Protocol.BattleTicket) -> Follow)?,
}
export type Follow = {
	alone: boolean, -- the team fights by itself, the player only watches
	-- What a turn did, once it was shown. True: it is decided, so the rest is played
	-- out by Auto without showing it.
	watch: (events: { BattleSim.Event }, state: BattleSim.BattleState) -> boolean,
	won: () -> boolean,
	-- The result data, if there is nothing to wait for because nothing is paid.
	known: () -> any?,
}
export type Tape = { ticket: Protocol.BattleTicket, inputs: { any }, text: string }

local MODES: { [string]: Mode } = {
	arena = ArenaMode :: Mode,
	raid = RaidMode :: Mode,
	trial = TrialMode :: Mode,
}

local Modes = {}

function Modes.find(stageId: string): Mode?
	return MODES[string.match(stageId, "^(%a+)%-") or ""]
end

return Modes
