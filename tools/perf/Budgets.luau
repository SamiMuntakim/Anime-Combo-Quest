--!strict
-- What the game may cost. tools/perf_report prints every figure beside its budget, and
-- tests/client/performance.spec.luau fails when one is badly exceeded. Raise a limit only
-- with a reason, and write it in docs/build-log/performance.md.
--
-- `phone`  the figure is a count, and the same count on a phone
--          (bytes, instances, property writes)
-- `here`   milliseconds in Lune on the computer that ran it. Only for comparing one
--          version of the game with another: Lune runs no engine, no layout and no GPU.

export type Budget = {
	id: string,
	section: string,
	text: string,
	unit: string,
	limit: number?, -- nil: only shown
	kind: "phone" | "here",
}

local function budget(id: string, text: string, unit: string, limit: number?, kind: ("phone" | "here")?): Budget
	return {
		id = id,
		section = string.match(id, "^%a+") :: string,
		text = text,
		unit = unit,
		limit = limit,
		kind = kind or "phone",
	}
end

local Budgets: { Budget } = {
	budget("download.raw", "Scripts sent to every client", "MB", 17),
	budget("download.packed", "The same, gzipped (Roblox packs in its own way)", "MB", 5.5),
	budget("download.sprites", "Of that, unit sheets, gzipped", "MB", 4.3),
	budget("download.arenas", "Of that, arenas, gzipped", "MB", 0.4),

	budget("start.modules", "Modules run before the first turn of the prologue", "", 350),
	budget("start.source", "Their source", "MB", 3.5),
	budget("start.pixels", "Pixels painted by then", "Mpx", 7),
	budget("start.made", "Instances made by then", "", 1500),
	budget("start.seconds", "Seconds of game time until the units stand", "s", 3),
	budget("start.ms", "Time spent in scripts", "ms", nil, "here"),

	budget("battle.chain", "Longest chain in the measured fight, in hits", "hits", nil),
	budget("battle.writes", "Property writes in a frame, mean", "", 255),
	budget("battle.changes", "Of those, real changes, mean", "", 185),
	budget("battle.busy", "Real changes, 95 of 100 frames stay under", "", 450),
	budget("battle.moves", "Changes that make Roblox lay out again, mean", "", 85),
	budget("battle.values", "UDim2, Vector2 and Color3 made in a frame, mean", "", 180),
	budget("battle.made", "Instances made in a frame, mean", "", 8),
	budget("battle.instances", "Instances on the battle screen", "", 1200),
	budget("battle.images", "Images held in a heavy battle", "MB", 50),
	budget("battle.pixels", "Pixels painted while it plays, a few ms a frame: effects", "Mpx", 12),
	budget("battle.ms", "Script time in a frame, mean", "ms", nil, "here"),
	budget("battle.worst", "Script time in a frame, worst", "ms", nil, "here"),

	budget("plaza.writes", "Property writes in a frame, mean", "", 420),
	budget("plaza.changes", "Of those, real changes, mean", "", 280),
	budget("plaza.busy", "Real changes, 95 of 100 frames stay under", "", 420),
	budget("plaza.instances", "Instances with 20 players", "", 1700),
	budget("plaza.images", "Images held with 20 players", "MB", 40),
	budget("plaza.ms", "Script time in a frame, mean", "ms", nil, "here"),

	budget("screens.instances", "Instances on the fullest screen", "", 1200),
	budget("screens.shown", "Images on the heaviest screen", "MB", 20),
	budget("screens.held", "Images held after a visit to every screen", "MB", 45),
	budget("screens.redraw", "Instances remade by one profile change, worst screen", "", 750),
	budget("screens.idle", "Property writes in a frame, busiest screen", "", 110),

	budget("worlds.peak", "Most images held in any of ten battles, one per world", "MB", 95),
	budget("worlds.after", "Images held in the town afterwards", "MB", 60),
	budget("worlds.growth", "How much more the last three held than the first three", "MB", 12),
	budget("worlds.lost", "Images left for Luau to find instead of destroyed", "", 0),

	budget("server.memory", "Luau memory of all rules and data", "MB", 8),
	budget("server.load", "Time to load them", "ms", nil, "here"),
	budget("server.replay", "Replaying one finished battle, mean of ten worlds", "ms", 12, "here"),
	budget("server.worst", "The slowest of them", "ms", 30, "here"),
	budget("server.rush", "20 players finishing in the same second", "ms", 250, "here"),
	budget("server.hub", "One plaza tick for 30 players", "ms", 2, "here"),
	budget("server.plaza", "Plaza messages to one player among 30, all walking", "KB/s", 1.5),
	budget("server.profile", "A big profile as JSON, sent once on joining", "KB", 80),
}

return Budgets
