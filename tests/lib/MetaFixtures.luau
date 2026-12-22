--!strict
-- Profiles and contexts for meta tests: fixed clock, scripted dice, counted ids.

local Flags = require("../../src/shared/Meta/Flags")
local Ledger = require("../../src/shared/Meta/Ledger")
local Profile = require("../../src/shared/Meta/Profile")
local Types = require("../../src/shared/Meta/Types")

local MetaFixtures = {}

MetaFixtures.NOW = 1798848000 -- 2027-01-02 00:00 UTC, a Saturday

-- `rolls` are used in order, then repeat. Default: seeded, so runs repeat exactly.
function MetaFixtures.ctx(overrides: { [string]: any }?, rolls: { number }?): Types.Ctx
	local random = 12345
	local rollCount, idCount = 0, 0
	local ctx: any = {
		now = MetaFixtures.NOW,
		roll = function(): number
			rollCount += 1
			if rolls then
				return rolls[(rollCount - 1) % #rolls + 1]
			end
			random = (random * 1103515245 + 12345) % 2147483648
			return random / 2147483648
		end,
		newId = function(): string
			idCount += 1
			return `id{idCount}`
		end,
		flags = Flags.resolve(true),
		passes = {},
		trials = {},
		restricted = false,
		canTrade = true,
		previewUnits = false,
		serverXpMult = 1,
		findCode = function(): any
			return nil
		end,
		log = {},
	}
	for key, value in overrides or {} do
		ctx[key] = value
	end
	return ctx
end

-- Summoned units that chain well together: what most tests play with.
MetaFixtures.TEAM = table.freeze({ "yellow_flash", "crimson_crow", "lightning_avenger", "orange_fox_ninja" })

-- A player with one team of four, all at level 1, and an empty wallet. `team`
-- defaults to MetaFixtures.TEAM; a new player has Profile.STARTERS.
function MetaFixtures.profile(ctx: Types.Ctx, wallet: { [string]: number }?, team: { string }?): Types.Profile
	local units: { string } = team or MetaFixtures.TEAM
	local p = Profile.new(ctx.now)
	for i, id in units do
		Ledger.addUnit(p, ctx, id, "starter")
		p.teams.presets[1].slots[i] = id
	end
	p.teams.showcase = units[1]
	for resource, amount in wallet or {} do
		p.wallet[resource] = amount
	end
	table.clear(ctx.log)
	return p
end

return MetaFixtures
