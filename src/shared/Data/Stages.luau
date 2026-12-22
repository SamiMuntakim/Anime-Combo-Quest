--!strict
-- Story chapters: one world each, ten stages, a mid-boss at 5 and the boss at 10
-- (docs/01-gameplay/modes-and-social.md §3.1). Enemies are in slot order: slots 1
-- and 3 stand in front, 2 and 4 behind.

export type Stage = {
	id: string, -- "1-1"
	name: string,
	level: number, -- of every enemy
	enemies: { string },
	boss: boolean?,
}
export type Chapter = { id: number, name: string, stages: { Stage } }

local R = "redwake_"

local chapters: { Chapter } = {
	{
		id = 1,
		name = "Redwake Harbor",
		stages = {
			{ id = "1-1", name = "Low Tide", level = 1, enemies = { R .. "deckhand", R .. "deckhand" } },
			{
				id = "1-2",
				name = "Crossed Blades",
				level = 1,
				enemies = { R .. "corsair", R .. "deckhand", R .. "deckhand" },
			},
			{
				id = "1-3",
				name = "Green Water",
				level = 2,
				enemies = { R .. "deckhand", R .. "viper", R .. "corsair" },
			},
			{
				id = "1-4",
				name = "Powder Deck",
				level = 3,
				enemies = { R .. "guard", R .. "marksman", R .. "deckhand", R .. "marksman" },
			},
			{
				id = "1-5",
				name = "The Executioner",
				level = 4,
				enemies = { R .. "headsman", R .. "deckhand", R .. "corsair" },
				boss = true,
			},
			{
				id = "1-6",
				name = "Storm Warning",
				level = 5,
				enemies = { R .. "corsair", R .. "tempest", R .. "brute", R .. "viper" },
			},
			{
				id = "1-7",
				name = "Doctor's Orders",
				level = 5,
				enemies = { R .. "guard", R .. "surgeon", R .. "brute", R .. "marksman" },
			},
			{
				id = "1-8",
				name = "Broadside",
				level = 6,
				enemies = { R .. "brute", R .. "marksman", R .. "corsair", R .. "tempest" },
			},
			{
				id = "1-9",
				name = "Last Watch",
				level = 6,
				enemies = { R .. "headsman", R .. "surgeon", R .. "guard", R .. "viper" },
			},
			{
				id = "1-10",
				name = "Captain Rosa",
				level = 6,
				enemies = { R .. "guard", R .. "captain", R .. "headsman", R .. "surgeon" },
				boss = true,
			},
		},
	},
}

return table.freeze({ chapters = table.freeze(chapters) })
