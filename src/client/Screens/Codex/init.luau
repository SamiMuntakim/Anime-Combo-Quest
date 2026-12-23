--!strict
-- The Codex: Crease's book about everybody the player has met, the worlds, how fights
-- work, and what filling it pays.
-- Params: tab ("people" | "worlds" | "guide" | "goals"), id (whose page), world, topic
-- (of the guide: see Guide.TOPICS).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atlas = require("@self/Atlas")
local Goals = require("@self/Goals")
local Guide = require("@self/Guide")
local Kit = require("../UI")
local Net = require("../App/Net")
local Paper = require("@self/Paper")
local People = require("@self/People")
local Screens = require("../Screens")
local Store = require("../App/Store")

local Codex = require(ReplicatedStorage.Shared.Meta.Domains.Codex)
local Data = require(ReplicatedStorage.Shared.Data.Codex)

local TABS = {
	{ id = "people", text = "PEOPLE", icon = "SMILE" },
	{ id = "worlds", text = "WORLDS", icon = "MAP" },
	{ id = "guide", text = "FIGHTS", icon = "INFO" },
	{ id = "goals", text = "GOALS", icon = "TROPHY" },
}
local TOP = 50

local function build(ctx: Screens.Ctx): Screens.Built
	local params = ctx.params
	local root = Kit.group(nil :: any, { Name = "Codex", Size = UDim2.fromScale(1, 1) })

	-- What was found since the last visit keeps its tag for this one.
	local fresh: { [string]: boolean } = {}
	for _, id in Store.profile.codex.fresh do
		fresh[id] = true
	end
	if not params.tab then
		params.tab = if Codex.ready(Store.profile, Store.ctx()) and next(fresh) == nil then "goals" else "people"
	end
	if next(fresh) then
		task.spawn(Net.request, "Codex.looked", {})
	end

	local draw: () -> ()
	local tabs: Kit.Tabs = Kit.tabs(root, {
		Position = UDim2.fromOffset(12, 0),
		tabs = TABS,
		selected = params.tab,
		tabWidth = 158,
		onSelect = function(id)
			params.tab = id
			draw()
		end,
	})
	local count = Kit.bar(root, {
		Name = "Found",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 10),
		Size = UDim2.fromOffset(300, 26),
		tone = "teal",
	})
	local place = Kit.group(root, { Name = "Place", Size = UDim2.fromScale(1, 1) })
	local size = Vector2.new(ctx.size.X - 24, ctx.size.Y - TOP - 4)

	function draw()
		place:ClearAllChildren()
		tabs.select(params.tab)
		tabs.setReady("goals", Codex.ready(Store.profile, Store.ctx()))
		local found = Codex.found(Store.profile)
		count.set(found, Data.total, `{found} OF {Data.total} PAGES`)
		local book = Paper.book(
			place,
			UDim2.fromOffset(12, TOP),
			size,
			if params.tab == "guide" then 0.3 elseif params.tab == "worlds" then 0.44 else 0.5
		)
		if params.tab == "worlds" then
			Atlas.draw(book, params, draw, function(tab)
				params.tab = tab
				draw()
			end)
		elseif params.tab == "guide" then
			Guide.draw(book, params, draw)
		elseif params.tab == "goals" then
			Goals.draw(book)
		else
			People.draw(book, params, fresh, draw)
		end
	end
	-- Not on every change of the profile: reading would lose its place.
	ctx.scope:add(Store.watch({ "story", "session" }, draw))
	ctx.scope:add(Store.on({ "codex" }, function()
		if params.tab == "goals" then
			draw()
		else
			tabs.setReady("goals", Codex.ready(Store.profile, Store.ctx()))
		end
	end))
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "CODEX",
	tone = "teal",
	backdrop = "STUDY",
	build = build,
} :: Screens.Screen
