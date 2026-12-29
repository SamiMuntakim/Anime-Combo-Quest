--!strict
-- Stat profiles (GAME_DESIGN.md §5.3): each unit grades HP/ATK/DEF/Crit/Speed D–S on
-- a shared 15-point budget. Values are level-1 placeholders at Rare; tune with
-- BattleSim runs.

export type Grade = "S" | "A" | "B" | "C" | "D"
export type GradeProfile = { hp: Grade, atk: Grade, def: Grade, crit: Grade, spd: Grade }

local StatGrades = {}

StatGrades.BUDGET = 15

export type GradeValues = { hp: number, atk: number, def: number, crit: number, spd: number }

StatGrades.COST = table.freeze({ S = 5, A = 4, B = 3, C = 2, D = 1 }) :: { [Grade]: number }

StatGrades.VALUES = table.freeze({
	S = table.freeze({ hp = 640, atk = 160, def = 120, crit = 0.25, spd = 120 }),
	A = table.freeze({ hp = 590, atk = 140, def = 100, crit = 0.15, spd = 110 }),
	B = table.freeze({ hp = 540, atk = 120, def = 80, crit = 0.10, spd = 100 }),
	C = table.freeze({ hp = 490, atk = 100, def = 60, crit = 0.05, spd = 90 }),
	D = table.freeze({ hp = 440, atk = 80, def = 40, crit = 0.0, spd = 80 }),
}) :: { [Grade]: GradeValues }

-- Rarity multiplies HP / ATK / DEF (never crit or speed, never the grades).
StatGrades.RARITY_MULT = table.freeze({ RARE = 1.0, EPIC = 1.1, LEGENDARY = 1.2, MYTHIC = 1.3 }) :: { [string]: number }

-- HP, ATK and DEF grow by the same % per level, so a unit keeps its shape.
StatGrades.GROWTH_PER_LEVEL = 0.05

StatGrades.CRIT_DMG = 1.5

function StatGrades.cost(profile: GradeProfile): number
	local c = StatGrades.COST
	return c[profile.hp] + c[profile.atk] + c[profile.def] + c[profile.crit] + c[profile.spd]
end

return table.freeze(StatGrades)
