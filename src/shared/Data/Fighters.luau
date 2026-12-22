--!strict
-- Anyone who can stand on a battle stage: playable units, mobs and raid bosses, by id.

local Mobs = require("./Mobs")
local Raids = require("./Raids")
local Types = require("../BattleSim/Types")
local Units = require("./Units")

export type Fighter = { id: string, name: string, element: Types.Element }

local Fighters = {}

function Fighters.get(id: string): Fighter
	local def: any = Units.byId[id] or Mobs.byId[id] or Raids.bosses[id]
	assert(def, `nobody is called {id}`)
	return def
end

return table.freeze(Fighters)
