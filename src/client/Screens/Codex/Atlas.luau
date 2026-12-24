--!strict
-- A page for each world: its story so far, its scenes to watch again, what is special
-- about its battlefields and how many secrets are found.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Paper = require("./Paper")
local People = require("./People")
local Store = require("../../App/Store")
local StoryLog = require("../Stages/StoryLog")

local Codex = require(ReplicatedStorage.Shared.Meta.Domains.Codex)
local Data = require(ReplicatedStorage.Shared.Data.Codex)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Theme = Kit.Theme

local Atlas = {}

local ROW = 40

-- The battlefield rules of a world whose stages the player has been to.
function Atlas.fields(world: number): { { name: string, text: string } }
	local out, had = {}, {}
	for _, stageId in StageData.chapters[world].stages do
		local stage = StageData.get(stageId) :: StageData.StageDef
		local field = stage.field
		if field and not had[field.id] and Stages.stars(Store.profile, stageId) > 0 then
			had[field.id] = true
			table.insert(out, { name = field.name, text = field.text })
		end
	end
	return out
end

local function contents(page: Frame, params: { [string]: any }, redraw: () -> ())
	local tally = Codex.tally(Store.profile)
	for world = 1, Data.RAIDS - 1 do
		local open = People.worldOpen(world)
		local all = #Data.worlds[world]
		local row = Paper.row(
			page,
			"World" .. world,
			{
				Position = UDim2.fromOffset(0, (world - 1) * ROW - 5),
				Size = UDim2.new(1, 0, 0, ROW),
			},
			world == params.world,
			function()
				if open then
					params.world = world
					redraw()
				else
					Kit.toast(`Beat Chapter {world - 1} to get there.`, "info")
				end
			end
		)
		Paper.title(row, tostring(world), {
			Name = "Number",
			Position = UDim2.fromOffset(4, 0),
			Size = UDim2.new(0, 34, 1, 0),
			TextColor3 = Paper.RED,
		})
		Paper.words(row, if open then People.worldName(world) else "A page nobody has turned yet", {
			Name = "WorldName",
			Position = UDim2.fromOffset(42, 0),
			Size = UDim2.new(1, -150, 1, 0),
			TextColor3 = if open then Paper.INK else Paper.SOFT,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		Paper.title(row, if open then `{tally.pages[world]}/{all}` else "", {
			Name = "Pages",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 0),
			Size = UDim2.new(0, 90, 1, 0),
			TextSize = Theme.SMALL,
			TextColor3 = if tally.pages[world] == all then Paper.BLUE else Paper.SOFT,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end
end

local function tale(book: Paper.Book, params: { [string]: any }, goTo: (tab: string) -> ())
	local world: number = params.world
	local page, size = book.right, book.size
	local p = Store.profile
	local chapter = StageData.chapters[world]
	Paper.title(page, string.upper(chapter.name), {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 28),
		TextSize = Theme.HEADING,
	})
	Kit.button(page, {
		Name = "Scenes",
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.fromOffset(size.X / 2 - 4, 44),
		icon = "PLAY",
		iconSize = 24,
		text = "WATCH AGAIN",
		textSize = Theme.SMALL,
		tone = "violet",
		onPress = function()
			StoryLog.open(page, chapter)
		end,
	})
	Kit.button(page, {
		Name = "Everybody",
		Position = UDim2.fromOffset(size.X / 2 + 4, 38),
		Size = UDim2.fromOffset(size.X / 2 - 4, 44),
		icon = "SMILE",
		iconSize = 24,
		text = "WHO LIVES HERE",
		textSize = Theme.SMALL,
		onPress = function()
			params.id = nil
			goTo("people")
		end,
	})
	local flow = Paper.flow(page, UDim2.fromOffset(0, 90), Vector2.new(size.X, size.Y - 90))
	flow.section("THE STORY SO FAR", Paper.RED)
	local story = Data.tales[world]
	local parts =
		{ { text = story.arrive, stage = 0 }, { text = story.middle, stage = 5 }, { text = story.ending, stage = 10 } }
	for _, part in parts do
		if part.stage == 0 or Stages.stars(p, chapter.stages[part.stage]) > 0 then
			flow.text(part.text)
		else
			flow.item("LOCK", nil, `Win Stage {world}-{part.stage} and I'll write on.`)
			break -- one thing to look forward to
		end
	end
	local tally = Codex.tally(p)
	flow.section("SECRETS")
	local all = #Data.worlds[world]
	Kit.bar(flow.box(24), {
		Name = "Secrets",
		Size = UDim2.new(1, 0, 0, 22),
		value = tally.secrets[world],
		max = all,
		tone = if tally.secrets[world] == all then "gold" else "teal",
		text = `{tally.secrets[world]} OF {all} SECRET NOTES`,
	})
	if tally.secrets[world] < all then
		flow.text("Beat somebody a few times, and I'll tell you their secret.", Paper.SOFT, 14)
	end
	local fields = Atlas.fields(world)
	if #fields > 0 then
		flow.section("HOUSE RULES")
		for _, field in fields do
			flow.item("MAP", field.name, field.text)
		end
	end
end

function Atlas.draw(book: Paper.Book, params: { [string]: any }, redraw: () -> (), goTo: (tab: string) -> ())
	if not params.world or params.world >= Data.RAIDS or not People.worldOpen(params.world) then
		params.world = 1
		for world = 1, Data.RAIDS - 1 do
			params.world = if People.worldOpen(world) then world else params.world
		end
	end
	contents(book.left, params, redraw)
	tale(book, params, goTo)
end

return Atlas
