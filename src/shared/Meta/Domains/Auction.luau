--!strict
-- Auction house, the profile side: escrow, payouts and limits.

local Types = require("../Types")

local Auction = {}

-- See ROLLERS in Meta/init.
function Auction.refresh(_p: Types.Profile, _ctx: Types.Ctx) end

Auction.actions = {} :: { [string]: Types.Action }

return Auction
