--!strict
-- The Margins: one screen that shows where the run is. Without one it is the place to
-- start it.

local Kit = require("../UI")
local Lobby = require("@self/Lobby")
local Map = require("@self/Map")
local Odd = require("@self/Odd")
local Offer = require("@self/Offer")
local Screens = require("../Screens")
local Store = require("../App/Store")

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Margins", Size = UDim2.fromScale(1, 1) })
	local function draw()
		root:ClearAllChildren()
		local run = Store.profile.margins.run
		if not run then
			Lobby.draw(root)
		elseif run.step == "PICK" then
			Offer.draw(root, run)
		elseif run.step == "EVENT" then
			Odd.draw(root, run)
		elseif run.step == "RESULT" then
			Odd.result(root, run)
		elseif run.step == "REST" then
			Odd.rest(root, run)
		else
			Map.draw(root, run)
		end
	end
	ctx.scope:add(Store.watch({ "margins", "session" }, draw))
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "THE MARGINS",
	tone = "pink",
	backdrop = "STUDY",
	wallet = {},
	build = build,
} :: Screens.Screen
