--!strict
-- Training XP boosts on PvE wins. Boosts add to the win's base XP and never
-- multiply each other, so stacking them stays predictable.

local Types = require("./Types")

type Profile = Types.Profile

local Boosts = {}

-- Uses up one XP-helper win if there is one. Returns the XP to pay and how much
-- of it came from boosts. Call only for a win that pays XP.
function Boosts.xp(p: Profile, ctx: Types.Ctx, base: number): (number, number)
	local bonus = math.floor(base * math.max(0, ctx.serverXpMult - 1))
	local helpers = p.commerce.xpHelper
	local first = helpers[1]
	if first then
		bonus += base
		first.winsLeft -= 1
		if first.winsLeft <= 0 then
			table.remove(helpers, 1)
		end
	end
	return base + bonus, bonus
end

function Boosts.helperWins(p: Profile): number
	local wins = 0
	for _, helper in p.commerce.xpHelper do
		wins += helper.winsLeft
	end
	return wins
end

return table.freeze(Boosts)
