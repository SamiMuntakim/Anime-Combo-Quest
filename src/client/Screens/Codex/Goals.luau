--!strict
-- What reading on pays: two goals for each world on the left, the big ones on the right.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Paper = require("./Paper")
local People = require("./People")
local Store = require("../../App/Store")

local Codex = require(ReplicatedStorage.Shared.Meta.Domains.Codex)
local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Data = require(ReplicatedStorage.Shared.Data.Codex)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Theme = Kit.Theme

local Goals = {}

local ROW = 34
local HEAD = 30
local CELL = 122
local KIND = { TITLE = "Title", FRAME = "Frame" }

-- One goal of a world: how far, and what it pays.
local function cell(row: GuiObject, view: Codex.GoalView, x: number)
	local gold = (view.reward.resources :: { [string]: number }).GOLD
	local spot = Kit.group(row, {
		Name = view.id,
		Position = UDim2.new(1, x, 0, 0),
		Size = UDim2.new(0, CELL, 1, -2),
	})
	if view.claimed then
		Kit.icon(spot, "CHECK", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(24, 24),
		})
		return
	end
	if view.ready then
		Paper.frame(spot, {
			Name = "Ready",
			BackgroundColor3 = Theme.GOLD,
			Position = UDim2.fromOffset(2, 3),
			Size = UDim2.new(1, -4, 1, -6),
			ZIndex = 0,
		})
	end
	Paper.title(spot, `{view.progress}/{view.target}`, {
		Name = "Progress",
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(0, 48, 1, 0),
		TextSize = Theme.SMALL,
	})
	Kit.icon(spot, "GOLD", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 54, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
	})
	Paper.words(spot, tostring(gold), {
		Name = "Pays",
		Position = UDim2.fromOffset(76, 0),
		Size = UDim2.new(1, -78, 1, 0),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
end

local function worlds(page: Frame, views: { [string]: Codex.GoalView })
	for i, text in { "PAGES", "SECRETS" } do
		Paper.title(page, text, {
			Name = text,
			Position = UDim2.new(1, (i - 3) * CELL, 0, 0),
			Size = UDim2.fromOffset(CELL, HEAD - 4),
			TextSize = Theme.SMALL,
			TextColor3 = Paper.BLUE,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	for world = 1, Data.RAIDS - 1 do
		local row = Paper.row(page, "World" .. world, {
			Position = UDim2.fromOffset(0, HEAD + (world - 1) * ROW),
			Size = UDim2.new(1, 0, 0, ROW),
		}, false)
		local open = People.worldOpen(world)
		Paper.words(row, `{world}  {if open then People.worldName(world) else "?"}`, {
			Name = "WorldName",
			Position = UDim2.fromOffset(4, 0),
			Size = UDim2.new(1, -2 * CELL - 8, 1, 0),
			TextSize = Theme.NOTE,
			TextColor3 = if open then Paper.INK else Paper.SOFT,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		cell(row, views[`pages_{world}`], -2 * CELL)
		cell(row, views[`secrets_{world}`], -CELL)
	end
end

local function big(page: Frame, view: Codex.GoalView, y: number, height: number)
	local row = Paper.row(page, view.id, {
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, height),
	}, view.ready)
	local prize = Cosmetics.byId[(view.reward.cosmetics :: { string })[1]]
	local gold = if view.reward.resources then view.reward.resources.GOLD else nil
	Paper.words(row, if view.goal.world then "Meet every raid boss" else view.text, {
		Name = "Goal",
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.new(0.44, -6, 0, 24),
		fit = true,
	})
	Paper.words(row, `{KIND[prize.kind]}: {prize.name}{if gold then ` + {gold} Gold` else ""}`, {
		Name = "Prize",
		Position = UDim2.new(0.44, 0, 0, 4),
		Size = UDim2.new(0.56, -6, 0, 24),
		TextColor3 = Paper.SOFT,
		TextXAlignment = Enum.TextXAlignment.Right,
		fit = true,
	})
	Kit.bar(row, {
		Name = "Bar",
		Position = UDim2.fromOffset(6, 32),
		Size = UDim2.new(1, -12, 0, 22),
		value = view.progress,
		max = view.target,
		tone = if view.claimed or view.ready then "gold" else "teal",
		text = if view.claimed then "DONE" else nil,
	})
end

-- The last word belongs to whoever drew the book.
local function closing(): string
	if Stages.stars(Store.profile, "s10-10") > 0 then
		return "I counted the pages. Not one of them is blank. Thank you. - The Editor"
	end
	return "A book with blank pages makes me nervous. Let's fill it! - Crease"
end

function Goals.draw(book: Paper.Book)
	local views: { [string]: Codex.GoalView } = {}
	local large = {}
	local ready = false
	for _, view in Codex.goals(Store.profile, Store.ctx()) do
		views[view.id] = view
		ready = ready or view.ready
		if view.reward.cosmetics then
			table.insert(large, view)
		end
	end
	worlds(book.left, views)
	local page = book.right
	local height = math.min(68, (book.size.Y - 100) // #large)
	for i, view in large do
		big(page, view, (i - 1) * height, height)
	end
	Paper.words(page, closing(), {
		Name = "Closing",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -54),
		Size = UDim2.new(1, 0, 0, 40),
		TextSize = Theme.NOTE,
		TextColor3 = Paper.SOFT,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.button(page, {
		Name = "Collect",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(260, 48),
		text = "COLLECT",
		kind = "primary",
		enabled = ready,
		onPress = function(button)
			Act.claim(button, "Codex.claim", {}, "GOOD READING!")
		end,
		onDenied = function()
			Kit.toast("Nothing to collect yet. Meet some more people!", "info")
		end,
	})
end

return Goals
