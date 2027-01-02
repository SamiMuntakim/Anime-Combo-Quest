--!strict
-- Finds screens. A screen is a module in this folder, named by its id. One that
-- doesn't exist, isn't switched on or isn't unlocked can't be opened.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("./UI")
local Store = require("./App/Store")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local LiveOps = require(ReplicatedStorage.Shared.Meta.LiveOps)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)

export type Ctx = {
	id: string,
	params: { [string]: any }, -- kept while the screen is in the back history: put the open tab here
	scope: Kit.Scope, -- cleaned when the screen closes
	size: Vector2, -- room for `root`, in canvas pixels
}

export type Built = {
	root: GuiObject,
	onOpen: (() -> ())?, -- on screen, after the opening move
	onClose: (() -> ())?, -- about to leave
	destroy: () -> (),
}

export type Screen = {
	title: string,
	backdrop: string?, -- see UI/Backdrop; default QUIET. NONE for a screen that covers everything itself
	header: boolean?, -- false: the screen gets the whole canvas and draws its own
	wallet: { string }?, -- currencies in the header; default Gold and Gems, {} for none
	build: (ctx: Ctx) -> Built,
}

-- What has to be true for a screen, besides having a module.
type Gate = { feature: string?, open: (() -> boolean)? }
local GATES: { [string]: Gate } = {
	Stages = { feature = "STAGES" },
	Summon = { feature = "SUMMON" },
	Team = { feature = "TEAM" },
	Units = { feature = "UNITS" },
	Shop = {
		feature = "SHOP",
		open = function()
			return Store.flag("SHOP_CORE")
		end,
	},
	Quests = { feature = "QUESTS" },
	CheckIn = { feature = "CHECK_IN" },
	Codes = { feature = "CODES" },
	Pets = {
		feature = "PETS",
		open = function()
			return Store.flag("PETS")
		end,
	},
	Arena = {
		feature = "ARENA",
		open = function()
			return Store.flag("ARENA")
		end,
	},
	Modes = { feature = "STAGES" }, -- PLAY must be available as soon as Story is.
	Trials = {
		feature = "TRIALS",
		open = function()
			return Store.flag("COMBO_TRIALS")
		end,
	},
	HeroStories = {
		feature = "HERO_STORIES",
		open = function()
			return Store.flag("HERO_STORIES")
		end,
	},
	Codex = {
		feature = "CODEX",
		open = function()
			return Store.flag("CODEX")
		end,
	},
	Margins = {
		feature = "MARGINS",
		open = function()
			return Store.flag("MARGINS")
		end,
	},
	Raid = {
		feature = "RAIDS",
		open = function()
			return Store.flag("RAIDS")
		end,
	},
	Guild = {
		feature = "GUILDS",
		open = function()
			return Store.flag("GUILDS")
		end,
	},
	Auction = {
		feature = "AUCTION",
		open = function()
			return Store.flag("AUCTION")
		end,
	},
	Leaders = {
		feature = "LEADERS",
		open = function()
			return Store.flag("HUB")
		end,
	},
	Event = {
		feature = "EVENTS",
		open = function()
			return LiveOps.event(Store.now(), Store.session.flags) ~= nil
		end,
	},
	Season = {
		feature = "SEASON",
		open = function()
			return LiveOps.season(Store.now(), Store.session.flags) ~= nil
		end,
	},
}

local Screens = {}

function Screens.exists(id: string): boolean
	local module = script:FindFirstChild(id)
	return module ~= nil and module:IsA("ModuleScript")
end

-- Keep scheduled shortcuts in place between events and seasons.
function Screens.visible(id: string): boolean
	if not Screens.exists(id) then
		return false
	end
	if id == "Event" then
		return Store.flag("EVENTS")
	end
	if id == "Season" then
		return Store.flag("SEASON_PASS")
	end
	local gate = GATES[id]
	return not gate or not gate.open or gate.open()
end

-- The player has got this far, but nothing runs there now: between two seasons or events.
function Screens.resting(id: string): boolean
	local gate = GATES[id]
	return (id == "Event" or id == "Season")
		and Ftue.unlocked(Store.profile, gate.feature :: string)
		and not (gate.open :: () -> boolean)()
end

function Screens.lockHint(id: string): string
	local gate = GATES[id]
	if gate and gate.feature and not Ftue.unlocked(Store.profile, gate.feature) then
		local stageId = Ftue.opensAt(gate.feature)
		if stageId == "prologue" then
			return "Win your first battle to open it."
		end
		local stage = stageId and StageData.get(stageId)
		if stage then
			return `Win Stage {stage.chapter}-{stage.index} to open it.`
		end
	end
	if id == "Event" then
		return "No event is running right now."
	end
	if id == "Season" then
		return "There is no active season right now."
	end
	return "Unavailable right now."
end

-- True if the player may go there now.
function Screens.canOpen(id: string): boolean
	if not Screens.exists(id) then
		return false
	end
	local gate = GATES[id]
	if not gate or not Store.ready then
		return true
	end
	if gate.feature and not Ftue.unlocked(Store.profile, gate.feature) then
		return false
	end
	return not gate.open or gate.open()
end

function Screens.get(id: string): Screen
	return (require :: any)(script:FindFirstChild(id))
end

-- Every screen there is, for tests and tools.
function Screens.list(): { string }
	local out = {}
	for _, module in script:GetChildren() do
		if module:IsA("ModuleScript") then
			table.insert(out, module.Name)
		end
	end
	table.sort(out)
	return out
end

return Screens
