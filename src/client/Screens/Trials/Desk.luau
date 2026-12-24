--!strict
-- What the player is working on in Combo Trials: the chosen trial, the order
-- they left each team in and the hints they opened. Kept for this visit, so a
-- battle and a look at another screen don't lose it. The Trials screen and the
-- results of a battle both use it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Router = require("../../App/Router")
local Store = require("../../App/Store")

local Data = require(ReplicatedStorage.Shared.Data.Trials)
local TrialFight = require(ReplicatedStorage.Shared.Content.TrialFight)
local Trials = require(ReplicatedStorage.Shared.Meta.Domains.Trials)

local Desk = {}

local chosen: string? = nil
local orders: { [string]: string } = {}
local hints: { [string]: number } = {}

-- The chosen trial: at first the next one to solve, or the last of all.
function Desk.trial(): Data.Trial
	if not chosen or not Trials.setOpen(Store.profile, Data.byId[chosen].set) then
		chosen = Trials.next(Store.profile) or Data.order[1]
	end
	return Data.byId[chosen :: string]
end

function Desk.choose(trialId: string)
	chosen = trialId
end

function Desk.order(trial: Data.Trial): string
	return orders[trial.id] or TrialFight.order(trial)
end

-- Two units change places.
function Desk.swap(trial: Data.Trial, a: number, b: number)
	local places = string.split(Desk.order(trial), "")
	places[a], places[b] = places[b], places[a]
	orders[trial.id] = table.concat(places)
end

function Desk.hints(trial: Data.Trial): number
	return hints[trial.id] or 0
end

function Desk.showHint(trial: Data.Trial)
	hints[trial.id] = math.min(#trial.hints, Desk.hints(trial) + 1)
end

function Desk.stageId(trial: Data.Trial): string
	return Trials.stageId(trial.id, Desk.order(trial))
end

function Desk.start(trial: Data.Trial)
	Desk.choose(trial.id)
	Router.open("Battle", { stageId = Desk.stageId(trial) })
end

return Desk
