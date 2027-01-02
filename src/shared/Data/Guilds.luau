--!strict
-- Guilds: what earns points, the weekly chest, and the weekly boss with one HP bar
-- for the whole guild. Rules in Meta/Domains/Guild and server/Lib/GuildBook.
-- Nothing here is sold, and nothing adds stats.

local Raids = require("./Raids")
local Types = require("../Meta/Types")

export type Source = "QUEST" | "TRACK" | "RAID" | "ARENA"
export type Tier = { need: number, reward: Types.Reward }
export type EmblemDef = { id: string, icon: string, tone: string, level: number } -- guild level that opens it
-- How far a boss is: bars emptied, and what is left of the one that is up now.
export type BossState = { level: number, hp: number, max: number }

-- Points for what has a limit each day anyway. `most`: how often a day it counts.
local POINTS: { [Source]: { points: number, most: number } } = {
	QUEST = { points = 10, most = 3 }, -- a daily quest, collected
	TRACK = { points = 10, most = 1 }, -- the daily track, collected
	RAID = { points = 10, most = 3 }, -- a raid that pays
	ARENA = { points = 6, most = 5 }, -- a ticket used
}

-- `need`: points of the whole guild in one week. Every member gets every tier reached.
local CHEST: { Tier } = {
	{ need = 500, reward = { resources = { GOLD = 1000 } } },
	{ need = 1500, reward = { resources = { GOLD = 1500, GEAR_ORE = 20 } } },
	{ need = 3000, reward = { resources = { GOLD = 2000, GEAR_ORE = 30 } } },
	{ need = 5000, reward = { resources = { GOLD = 2500, GEAR_ORE = 50, AWAKEN_MAT = 10 } } },
	{ need = 7500, reward = { resources = { GOLD = 3000, AWAKEN_MAT = 20, FREE_GEMS = 50 } } },
}

-- `need`: damage of the whole guild in one week, counted from the first bar.
local BOSS: { Tier } = {
	{ need = 200000, reward = { resources = { GOLD = 500 } } },
	{ need = 550000, reward = { resources = { GOLD = 500, GEAR_ORE = 20 } } },
	{ need = 1100000, reward = { resources = { GOLD = 750, AWAKEN_MAT = 10 } } },
	{ need = 1900000, reward = { resources = { GOLD = 1000, GEAR_ORE = 30, AWAKEN_MAT = 10 } } },
	{
		need = 3100000,
		reward = { resources = { GOLD = 1250, AWAKEN_MAT = 20 }, cosmetics = { "title_guild_breaker" } },
	},
}

local EMBLEMS: { EmblemDef } = {
	{ id = "star", icon = "STAR", tone = "blue", level = 1 },
	{ id = "blade", icon = "WEAPON", tone = "red", level = 1 },
	{ id = "paw", icon = "PETS", tone = "green", level = 1 },
	{ id = "wave", icon = "WAVES", tone = "teal", level = 1 },
	{ id = "book", icon = "CODEX", tone = "blue", level = 1 },
	{ id = "flame", icon = "FIRE", tone = "red", level = 1 },
	{ id = "heart", icon = "HEART", tone = "teal", level = 1 },
	{ id = "chest", icon = "CHEST", tone = "green", level = 1 },
	{ id = "gem", icon = "GEMS", tone = "blue", level = 2 },
	{ id = "mask", icon = "RAID", tone = "red", level = 3 },
	{ id = "trophy", icon = "TROPHY", tone = "green", level = 4 },
	{ id = "crown", icon = "CROWN", tone = "red", level = 5 },
}
local emblems: { [string]: EmblemDef } = {}
for _, emblem in EMBLEMS do
	emblems[emblem.id] = emblem
end

local Guilds = {
	SIZE = 20, -- members
	OFFICERS = 3,
	REQUESTS = 20, -- waiting to be let in
	COST = 5000, -- Gold to make one
	NAME_MIN = 3,
	NAME_MAX = 18,
	COOLDOWN = 86400, -- seconds between leaving one and joining another
	LEADER_AWAY = 14 * 86400, -- then somebody else leads

	POINTS = POINTS,
	OWN_POINTS = 100, -- of a player's own in a week, to open the chest
	CHEST = table.freeze(CHEST),

	ATTACKS_NEEDED = 2, -- in a week, for the rewards of the boss
	TRIES = 2, -- a battle that breaks off starts again this often, counting the first
	BOSS = table.freeze(BOSS),
	BOSS_HP = 400000, -- of the one everyone fights: more than an attack can take
	DIFFICULTY = "HARD", -- its stats, always the same so that damage can be compared
	ATTACK_REWARD = { resources = { GOLD = 200, GEAR_ORE = 8 } } :: Types.Reward,

	LEVELS = table.freeze({ 0, 5000, 20000, 60000, 150000 }), -- points ever earned
	TOP_FRAME = "frame_guild_banner", -- for everyone in a guild of the last level

	EMBLEMS = table.freeze(EMBLEMS),
	emblems = table.freeze(emblems),
}

-- The raid bosses take turns, a week each.
function Guilds.boss(week: number): Raids.BossDef
	return Raids.BOSSES[week % #Raids.BOSSES + 1]
end

function Guilds.bossState(damage: number): BossState
	local before = 0
	for i, tier in BOSS do
		if damage < tier.need then
			return { level = i - 1, hp = tier.need - damage, max = tier.need - before }
		end
		before = tier.need
	end
	return { level = #BOSS, hp = 0, max = BOSS[#BOSS].need - BOSS[#BOSS - 1].need }
end

function Guilds.level(total: number): number
	local level = 1
	for i, need in Guilds.LEVELS do
		level = if total >= need then i else level
	end
	return level
end

-- Names are letters, numbers and single spaces. Returns it cleaned up, or nil.
function Guilds.cleanName(name: string): string?
	local text = string.gsub(string.match(name, "^%s*(.-)%s*$") or "", "%s+", " ")
	if #text < Guilds.NAME_MIN or #text > Guilds.NAME_MAX or not string.match(text, "^[%w ]+$") then
		return nil
	end
	return text
end

return table.freeze(Guilds)
