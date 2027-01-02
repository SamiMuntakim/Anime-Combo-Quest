--!strict
-- Points for the player's guild, from the places that earn them. On its own because
-- Domains/Guild needs other domains, which call this.

local Calendar = require("./Calendar")
local Data = require("../Data/Guilds")
local State = require("./State/Guild")
local Types = require("./Types")

local GuildPoints = {}

-- The player's work of a week, made if there is none yet.
function GuildPoints.work(p: Types.Profile, week: number): State.Work
	local key = tostring(week)
	local work = p.guild.weeks[key]
	if not work then
		work = { points = 0, damage = 0, attacks = 0 }
		p.guild.weeks[key] = work
	end
	return work
end

function GuildPoints.earn(p: Types.Profile, ctx: Types.Ctx, source: Data.Source)
	local guild, rule = p.guild, Data.POINTS[source]
	local times = guild.today[source] or 0
	if not ctx.flags.GUILDS or guild.id == "" or times >= rule.most then
		return
	end
	guild.today[source] = times + 1
	GuildPoints.work(p, Calendar.week(ctx.now)).points += rule.points
end

return table.freeze(GuildPoints)
