--!strict
-- Who comes in the deep waves (61 and on; Data/Stages has the first sixty by
-- hand). Every ten waves belong to one world of the story, whose crew sends them:
-- chapter 3 first, up to 10, then 1 and 2, and around again after a hundred.
-- Nobody is listed here: a crew is whatever Data/Worlds holds, and the rules below
-- mix it, the same way every time. How strong each line-up is made is measured by
-- `lune run tools/wave_tune` and kept in Data/WaveTrim.

local Crew = require("./Crew")
local Mobs = require("./Mobs")
local Moves = require("./Moves")
local WaveTrim = require("./WaveTrim")
local Worlds = require("./Worlds")

type MobDef = Crew.MobDef

-- `trim` multiplies the HP and ATK of the whole line-up; `scale` is for one mob.
export type Entry = { unitId: string, scale: number, boss: boolean }
export type LineUp = { world: number, entries: { Entry }, trim: number }

local FIRST = 61 -- the first deep wave
local BLOCK = 10 -- waves in one world
local FIRST_WORLDS = { "redwake_", "duskveil_" } -- their crews are in Data/Mobs itself
local TANK = { hp = 780, def = 80 }
-- Giants are as big as a whole team in their own story. Here they are one of four.
local MOST_HP: { [string]: number } = { NORMAL = 1100, ELITE = 1300 }

local function trick(mob: MobDef): any
	return mob.passive or {}
end

-- What makes a mob a job of its own. A line-up avoids two of the same.
local function jobs(mob: MobDef): { [string]: boolean }
	local out: { [string]: boolean } = {}
	local attack: any = Moves[mob.kit.ATTACK]
	local passive = trick(mob)
	out.tank = mob.stats.hp >= TANK.hp and mob.stats.def >= TANK.def or passive.protects ~= nil
	out.helper = string.find(attack.target, "ALLY") ~= nil
	out.reviver = passive.reviveAlly ~= nil
	out.hider = passive.immuneWhile ~= nil
	out.giant = mob.stats.hp > MOST_HP.NORMAL
	for _, effect in attack.effects do
		if effect.op == "STATUS" then
			out[effect.status] = true
		end
	end
	return out
end

type Pool = { normal: { MobDef }, elite: { MobDef } }

local worlds: { Pool } = {}
local function pool(mobs: { MobDef })
	local out: Pool = { normal = {}, elite = {} }
	for _, mob in mobs do
		table.insert(if mob.tier == "ELITE" then out.elite else out.normal, mob)
	end
	table.insert(worlds, out)
end
for _, prefix in FIRST_WORLDS do
	local mobs = {}
	for _, id in Mobs.order do
		if string.sub(id, 1, #prefix) == prefix then
			table.insert(mobs, Mobs.byId[id])
		end
	end
	pool(mobs)
end
for _, world in Worlds do
	pool(world.mobs)
end

-- How badly somebody fits beside the others: two of one job is worst, then having
-- nobody who can take a hit, then two of one element, then having come often.
local function misfit(mob: MobDef, team: { MobDef }, came: { [string]: number }): number
	local bad = came[mob.id] or 0
	local mine, tanks = jobs(mob), 0
	for _, other in team do
		bad += if other.element == mob.element then 3 else 0
		local theirs = jobs(other)
		tanks += if theirs.tank then 1 else 0
		for job, on in mine do
			bad += if on and theirs[job] then 8 else 0
		end
	end
	return bad + (if tanks == 0 and not mine.tank then 4 else 0)
end

-- Adds whoever fits best until there are `size`, leaving out `without`.
local function fill(team: { MobDef }, size: number, from: { MobDef }, came: { [string]: number }, without: { MobDef })
	while #team < size do
		local best, least = nil :: MobDef?, math.huge
		for _, mob in from do
			local bad = if table.find(team, mob) or table.find(without, mob) then math.huge else misfit(mob, team, came)
			if bad < least then
				best, least = mob, bad
			end
		end
		if not best then
			return -- a very small crew
		end
		table.insert(team, best)
	end
end

-- The toughest stand in front, and whoever helps the others stands last.
local function row(a: MobDef, b: MobDef): boolean
	local function front(mob: MobDef): number
		return if jobs(mob).helper then 0 else mob.stats.hp * (1 + mob.stats.def / 100)
	end
	local x, y = front(a), front(b)
	return if x == y then a.id < b.id else x > y
end

-- The ten line-ups of one world, in order.
local function block(world: number): { { MobDef } }
	local crew, out = worlds[world], {}
	local came: { [string]: number } = {}
	local ahead = worlds[world % #worlds + 1].normal
	local lead = 0
	local seen: { [string]: boolean } = {}
	local function build(start: { MobDef }, size: number): { MobDef }
		local team, without: { MobDef } = {}, {}
		repeat
			team = table.clone(start)
			fill(team, size, crew.normal, came, without)
			local ids = {}
			for n, mob in team do
				ids[n] = mob.id
			end
			table.sort(ids)
			local key = table.concat(ids, ",")
			local again = seen[key] and #team == size
			seen[key] = true
			-- The same four twice in one world: somebody else comes for the last one.
			table.insert(without, team[#team])
		until not again
		for _, mob in team do
			came[mob.id] = (came[mob.id] or 0) + 1
		end
		return team
	end
	for i = 1, BLOCK do
		local team: { MobDef } = {}
		if i % 5 == 0 then
			-- The mid-boss of the chapter on the fifth, the boss on the tenth.
			local boss = crew.elite[math.min(i // 5, #crew.elite)]
			team = { boss }
			local friend = trick(boss).protects
			if friend and friend.ally then
				table.insert(team, Mobs.byId[friend.ally])
			end
			team = build(team, 3)
			table.remove(team, 1)
			table.sort(team, row)
			table.insert(team, 2, boss)
		else
			-- Everybody leads one wave. In the ninth, somebody from the next world is
			-- early.
			lead += 1
			local first = if i == 9 then ahead[1] else crew.normal[(lead - 1) % #crew.normal + 1]
			team = build({ first }, 4)
			table.sort(team, row)
		end
		out[i] = team
	end
	return out
end

local WaveCrews = { FIRST = FIRST }

local blocks: { { { MobDef } } } = {} -- made when first asked for

-- The chapter whose world a deep wave is in; nil for the first sixty.
function WaveCrews.world(n: number): number?
	return if n < FIRST then nil else ((n - FIRST) // BLOCK + 2) % #worlds + 1
end

-- How a line-up is written down in Data/WaveTrim.
function WaveCrews.key(n: number, entries: { Entry }): string
	local ids = {}
	for i, entry in entries do
		ids[i] = entry.unitId
	end
	return `{(n - FIRST) % (BLOCK * #worlds) + 1}:{table.concat(ids, ",")}`
end

function WaveCrews.of(n: number): LineUp
	local world = WaveCrews.world(n) :: number
	blocks[world] = blocks[world] or block(world)
	local entries: { Entry } = {}
	for i, mob in blocks[world][(n - FIRST) % BLOCK + 1] do
		entries[i] = {
			unitId = mob.id,
			scale = math.min(1, MOST_HP[mob.tier] / mob.stats.hp),
			boss = mob.tier == "ELITE",
		}
	end
	return { world = world, entries = entries, trim = WaveTrim[WaveCrews.key(n, entries)] or 1 }
end

return table.freeze(WaveCrews)
