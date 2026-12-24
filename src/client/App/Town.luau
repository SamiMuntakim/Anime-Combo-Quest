--!strict
-- Talking to the townsfolk, from the plaza or the quest list: the talk that is next,
-- then their errand. Nothing here starts by itself; the player taps somebody. The rules
-- are in Meta/Domains/Town, the texts in Data/Townsfolk.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("./Act")
local Kit = require("../UI")
local Net = require("./Net")
local Router = require("./Router")
local Store = require("./Store")
local Story = require("./Story")

local Rules = require(ReplicatedStorage.Shared.Meta.Domains.Town)
local Scenes = require(ReplicatedStorage.Shared.Data.Scenes)
local Townsfolk = require(ReplicatedStorage.Shared.Data.Townsfolk)

export type Neighbor = Rules.Neighbor

-- What waves over somebody's head: a reward, something new to say, or an errand.
export type Sign = "READY" | "TALK" | "ERRAND"

local Town = {}

local heard: { [string]: number } = {} -- person -> the last talk on this visit; the save hears later
local idle: { [string]: number } = {} -- person -> which idle line was said
local busy = false

local function settle(neighbor: Neighbor): Neighbor
	local talk = neighbor.talk
	if talk and talk.mark <= (heard[neighbor.person.id] or 0) then
		neighbor.talk = nil -- told, and the save doesn't know yet
	end
	return neighbor
end

-- Everybody who has moved in.
function Town.neighbors(): { Neighbor }
	local all = Rules.view(Store.profile, Store.ctx())
	for _, neighbor in all do
		settle(neighbor)
	end
	return all
end

function Town.neighbor(personId: string): Neighbor
	return settle(Rules.neighbor(Store.profile, Store.ctx(), Townsfolk.byId[personId]))
end

function Town.sign(neighbor: Neighbor): Sign?
	local errand = neighbor.errand
	if errand and errand.task.ready then
		return "READY"
	elseif neighbor.talk then
		return "TALK"
	end
	return if errand and not errand.taken then "ERRAND" else nil
end

local function say(lines: Scenes.Scene)
	local lead = Story.lead()
	lead.names = Townsfolk.names
	Kit.dialogue(lines, lead)
end

local function tell(neighbor: Neighbor)
	local talk = neighbor.talk :: Townsfolk.Talk
	heard[neighbor.person.id] = talk.mark
	task.spawn(Net.request, "Town.hear", { person = neighbor.person.id, mark = talk.mark })
	say(talk.lines)
end

-- The reward first, so that nothing is lost if the player leaves during the thanks.
local function finish(errand: Townsfolk.Errand)
	local result = Act.run(nil, "Town.finish", { errand = errand.id })
	if result.ok then
		say(errand.thanks)
		local granted = result.data.granted
		Kit.rewards(Kit.grantedEntries(granted, Store.profile.gear), {
			title = if errand.last then "NEW TITLE!" else "THANK YOU!",
			note = Act.waiting(granted),
		})
	end
end

-- What a tap on somebody does. Yields until it is over. `open` shows the errand.
function Town.visit(personId: string, open: (Neighbor) -> ())
	local neighbor = Town.neighbor(personId)
	if busy or not neighbor.here then
		return
	end
	busy = true
	local screen = Router.current()
	local ok, problem = pcall(function()
		local errand = neighbor.errand
		if errand and errand.task.ready then
			finish(errand.errand)
			return
		end
		local told = neighbor.talk ~= nil
		if told then
			tell(neighbor)
		elseif errand and not errand.taken then
			say(errand.errand.ask)
		elseif not errand then
			local lines = neighbor.person.idle
			local at = (idle[personId] or 0) % #lines + 1
			idle[personId] = at
			say(lines[at])
		end
		-- Not after a talk if they know the errand already, nor if they went somewhere
		-- else in the meantime.
		if errand and not (told and errand.taken) and Router.current() == screen then
			open(neighbor)
		end
	end)
	busy = false
	if not ok then
		warn(`[Town] {problem}`)
	end
end

-- Why somebody wants an errand done, as often as the player asks. Yields.
function Town.ask(errand: Townsfolk.Errand)
	say(errand.ask)
end

return Town
