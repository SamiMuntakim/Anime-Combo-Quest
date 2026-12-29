--!strict
-- What a story enemy is made of, and the builder for one crew of them. The first
-- two crews are in Data/Mobs, the later worlds' in Data/Worlds.

local Types = require("../BattleSim/Types")

export type Tier = "NORMAL" | "ELITE"
export type Slot = "SKILL" | "ULT" | "CHASE"

export type MobDef = {
	id: string,
	name: string,
	title: string, -- what they do in the crew
	faction: string,
	tier: Tier,
	element: Types.Element,
	stats: { hp: number, atk: number, def: number, crit: number, spd: number? },
	kit: { ATTACK: string, SKILL: string?, ULT: string?, CHASE: string? },
	passive: Types.PassiveDef?, -- a boss's trick; `text` is what the player reads
}

-- A move is named after the mob and its slot: "<prefix>_<key>_attack".
return function(prefix: string, faction: string)
	return function(
		key: string,
		name: string,
		title: string,
		element: Types.Element,
		hp: number,
		atk: number,
		def: number,
		extra: { Slot }?, -- for elites: the slots they have besides ATTACK
		passive: Types.PassiveDef?
	): MobDef
		local id = `{prefix}_{key}`
		local kit: any = { ATTACK = id .. "_attack" }
		for _, slot in extra or {} do
			kit[slot] = `{id}_{string.lower(slot)}`
		end
		return {
			id = id,
			name = name,
			title = title,
			faction = faction,
			tier = if extra then "ELITE" else "NORMAL",
			element = element,
			stats = { hp = hp, atk = atk, def = def, crit = 0.05 },
			kit = kit,
			passive = passive,
		}
	end
end
