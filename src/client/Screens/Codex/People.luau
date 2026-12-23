--!strict
-- The pages about everybody: one world's faces on the left, the one picked on the right.
-- Somebody the player hasn't met is only an outline, with a hint where to look.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Explain = require("./Explain")
local Kit = require("../../UI")
local Paper = require("./Paper")
local Press = require("../../UI/Press")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Codex = require(ReplicatedStorage.Shared.Meta.Domains.Codex)
local Data = require(ReplicatedStorage.Shared.Data.Codex)
local Query = require(ReplicatedStorage.Shared.BattleSim.Query)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Theme = Kit.Theme

local People = {}

local SHORT = 16 -- letters below a face
local COLUMNS = 4
local TILE = Vector2.new(98, 110)
local GAP = 8
local SHADOW = Color3.fromRGB(66, 54, 78) -- of somebody not met yet

function People.worldName(world: number): string
	return if world == Data.RAIDS then "Raids" else StageData.chapters[world].name
end

function People.worlds(): number
	return if Store.flag("RAIDS") then Data.RAIDS else Data.RAIDS - 1
end

-- Whether the player has been let into this world.
function People.worldOpen(world: number): boolean
	return world == Data.RAIDS
		or Stages.unlocked(Store.profile, StageData.get(StageData.chapters[world].stages[1]) :: StageData.StageDef)
end

-- Where to look for somebody.
function People.hint(id: string): string
	local entry = Data.byId[id]
	if entry.world == Data.RAIDS then
		for weeks = 0, #Raids.ROTATION - 1 do
			local boss = Raids.boss(Store.now(), weeks)
			if boss.id == id or (boss.helper and boss.helper.id == id) then
				return if weeks == 0
					then "It's the raid boss of this week!"
					else `Comes to the raids in {Text.plural(weeks, "week")}.`
			end
		end
	end
	if not People.worldOpen(entry.world) then
		return `Somewhere in {People.worldName(entry.world)}. We can't get there yet.`
	end
	local stage = StageData.get(entry.stages[1]) :: StageData.StageDef
	return `Look in {People.worldName(entry.world)}, at Stage {stage.chapter}-{stage.index}.`
end

-- "Commander Holdfast" is Holdfast where there is little room.
local function short(name: string): string
	return if #name > SHORT then string.match(name, "%S+$") or name else name
end

local function tile(parent: Frame, id: string, i: number, selected: boolean, fresh: boolean, onPress: () -> ())
	local who, seen = Explain.who(id), Codex.seen(Store.profile, id)
	local entry = Data.byId[id]
	local root = Press.button("Page_" .. id)
	root.Position = UDim2.fromOffset((i - 1) % COLUMNS * (TILE.X + GAP), (i - 1) // COLUMNS * (TILE.Y + GAP))
	root.Size = UDim2.fromOffset(TILE.X, TILE.Y)
	root.BackgroundTransparency = 0
	root.BackgroundColor3 = if selected then Paper.INK else Paper.LINE
	root.BorderSizePixel = 0
	root.Parent = parent
	local inside = Paper.frame(root, {
		Name = "Picture",
		BackgroundColor3 = if seen.met then Paper.PAGE:Lerp(Theme.ELEMENT_COLOR[who.element], 0.4) else Paper.SHADE,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 1, -28),
	})
	local face = Kit.portrait(inside, id, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(78, 78),
	})
	if not seen.met then
		face.ImageColor3 = SHADOW
	end
	Paper.words(root, if seen.met then short(who.name) else "?", {
		Name = "PageName",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 4, 1, -2),
		Size = UDim2.new(1, -8, 0, 22),
		TextSize = 15,
		TextColor3 = if selected then Paper.PAGE else Paper.INK,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if entry.boss then
		Kit.icon(root, "CROWN", { Position = UDim2.fromOffset(2, -4), Size = UDim2.fromOffset(28, 28), ZIndex = 3 })
	end
	if seen.secret then
		Kit.icon(root, "STAR", {
			Name = "Secret",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -2, 0, 2),
			Size = UDim2.fromOffset(22, 22),
			ZIndex = 3,
		})
	elseif fresh then
		Kit.pill(root, {
			Name = "New",
			tone = "pink",
			text = "NEW",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 6, 0, -6),
			ZIndex = 4,
		})
	end
	Press.bind(root, { press = onPress })
	if selected then
		Kit.focus(root)
	end
end

local function faces(page: Frame, params: { [string]: any }, fresh: { [string]: boolean }, redraw: () -> ())
	local world: number = params.world
	local ids = Data.worlds[world]
	local tally = Codex.tally(Store.profile)
	local function step(by: number)
		params.world = (world - 1 + by) % People.worlds() + 1
		params.id = nil
		redraw()
	end
	Kit.iconButton(page, "ARROW_LEFT", {
		Name = "WorldBefore",
		Size = UDim2.fromOffset(44, 40),
		iconSize = 24,
		onPress = function()
			step(-1)
		end,
	})
	Kit.iconButton(page, "ARROW_RIGHT", {
		Name = "WorldAfter",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(44, 40),
		iconSize = 24,
		onPress = function()
			step(1)
		end,
	})
	Paper.title(page, string.upper(People.worldName(world)), {
		Name = "WorldName",
		Position = UDim2.fromOffset(50, 0),
		Size = UDim2.new(1, -100, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Paper.words(page, `{tally.pages[world]} of {#ids} pages, {tally.secrets[world]} of {#ids} secrets`, {
		Name = "Count",
		Position = UDim2.fromOffset(50, 22),
		Size = UDim2.new(1, -100, 0, 18),
		TextSize = 14,
		TextColor3 = Paper.SOFT,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local spots = Kit.group(page, {
		Name = "Faces",
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 1, -48),
	})
	for i, id in ids do
		tile(spots, id, i, id == params.id, fresh[id] == true, function()
			params.id = id
			redraw()
		end)
	end
end

-- Whom it hits harder and who hits it harder, as icons.
local function elements(parent: Frame, element: string, x: number, y: number)
	local good, bad = {}, {}
	for _, other in { "FIRE", "WIND", "WATER", "LIGHT", "DARK" } :: { any } do
		if Query.elementRelation(other, element :: any) > 0 then
			table.insert(good, other)
		end
		if Query.elementRelation(element :: any, other) > 0 then
			table.insert(bad, other)
		end
	end
	local at = x
	for _, part in { { "Bring", good }, { "Careful with", bad } } :: { { any } } do
		if #part[2] == 0 then
			continue
		end
		local wide = if part[1] == "Bring" then 44 else 90
		Paper.words(parent, part[1], {
			Name = part[1],
			Position = UDim2.fromOffset(at, y),
			Size = UDim2.fromOffset(wide, 24),
			TextSize = 14,
			TextColor3 = Paper.SOFT,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		at += wide
		for _, id in part[2] do
			Kit.icon(parent, id, { Position = UDim2.fromOffset(at, y), Size = UDim2.fromOffset(24, 24) })
			at += 28
		end
		at += 10
	end
end

local FIGURE = Vector2.new(126, 126)

local function picture(page: Frame, id: string, met: boolean): Kit.Figure
	local who = Explain.who(id)
	local box = Paper.frame(page, {
		Name = "Drawing",
		BackgroundColor3 = if met then Paper.PAGE:Lerp(Theme.ELEMENT_COLOR[who.element], 0.3) else Paper.SHADE,
		ClipsDescendants = true,
		Size = UDim2.fromOffset(FIGURE.X, FIGURE.Y),
	})
	Paper.frame(box, {
		Name = "Ground",
		BackgroundColor3 = Paper.LINE,
		Position = UDim2.new(0, 0, 1, -20),
		Size = UDim2.new(1, 0, 0, 20),
	})
	local figure = Kit.figure(box, {
		unitId = id,
		look = -1,
		scale = if who.raid then 0.5 else 0.75,
		still = not met,
		Position = UDim2.new(0.5, 0, 1, -12),
		ZIndex = 3,
	})
	if not met and figure.image then
		figure.image.ImageColor3 = SHADOW
	end
	return figure
end

local function blank(page: Frame, id: string)
	picture(page, id, false)
	Paper.title(page, "???", {
		Name = "EntryName",
		Position = UDim2.fromOffset(FIGURE.X + 14, 2),
		Size = UDim2.new(1, -FIGURE.X - 14, 0, 30),
		TextSize = Theme.HEADING,
	})
	Paper.words(page, "This page is still blank.", {
		Name = "Blank",
		Position = UDim2.fromOffset(FIGURE.X + 14, 38),
		Size = UDim2.new(1, -FIGURE.X - 14, 0, 24),
		TextColor3 = Paper.SOFT,
	})
	Paper.words(page, People.hint(id), {
		Name = "Hint",
		Position = UDim2.fromOffset(FIGURE.X + 14, 66),
		Size = UDim2.new(1, -FIGURE.X - 14, 0, 60),
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
	for i = 1, 8 do
		Paper.frame(page, {
			Name = "Empty" .. i,
			BackgroundColor3 = Paper.LINE,
			Position = UDim2.fromOffset(0, FIGURE.Y + 6 + i * 26),
			Size = UDim2.new(1, 0, 0, 2),
		})
	end
end

local function wins(seen: Codex.Seen): string
	if seen.wins == 0 then
		return "Met, not beaten yet"
	elseif seen.secret then
		return "Beaten many times"
	end
	return `Beaten {Text.plural(seen.wins, "time")}`
end

local function locked(flow: Paper.Flow, left: number)
	flow.item("LOCK", nil, `Win {Text.plural(left, "more fight", "more fights")} here to read on.`)
end

local function filled(page: Frame, size: Vector2, id: string)
	local who, seen, entry = Explain.who(id), Codex.seen(Store.profile, id), Data.byId[id]
	local figure = picture(page, id, true)
	local tap = Press.button("ShowOff")
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromOffset(FIGURE.X, FIGURE.Y)
	tap.ZIndex = 4
	tap.Parent = page
	Press.bind(tap, {
		press = function()
			figure:play("ATTACK")
		end,
	})
	local left = FIGURE.X + 14
	Kit.icon(page, who.element, { Name = "Element", Position = UDim2.fromOffset(left, 0) })
	Paper.title(page, who.name, {
		Name = "EntryName",
		Position = UDim2.fromOffset(left + 38, 2),
		Size = UDim2.new(1, -left - 38, 0, 28),
		TextSize = Theme.HEADING,
	})
	Paper.words(page, `{who.title}. {wins(seen)}.`, {
		Name = "Title",
		Position = UDim2.fromOffset(left, 34),
		Size = UDim2.new(1, -left, 0, 20),
		TextSize = 14,
		TextColor3 = Paper.SOFT,
		fit = true,
	})
	Paper.words(page, entry.page.text, {
		Name = "Note",
		Position = UDim2.fromOffset(left, 54),
		Size = UDim2.new(1, -left, 0, 46),
		TextSize = Theme.NOTE,
		TextColor3 = Paper.BLUE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	elements(page, who.element, left, 102)

	local flow = Paper.flow(page, UDim2.fromOffset(0, FIGURE.Y + 4), Vector2.new(size.X, size.Y - FIGURE.Y - 4))
	flow.section("HOW TO WIN", Paper.RED)
	for _, tip in Explain.tips(id) do
		flow.item(nil, nil, tip)
	end
	flow.section("WHAT IT DOES")
	if who.passive then
		flow.item("INFO", `{who.passive.name} (trick)`, who.passive.text)
	end
	for _, move in Explain.moves(id) do
		flow.item(nil, `{move.name} ({string.lower(move.slot)})`, move.plain, if seen.facts then move.exact else nil)
	end
	if who.raid and who.raid.field then
		flow.item(nil, who.raid.field.name, who.raid.field.text)
	end
	flow.section("THE NUMBERS")
	if seen.facts then
		local bars = Explain.bars(id)
		if bars then
			local box = flow.box(24)
			for i, stat in bars do
				Kit.bar(box, {
					Name = stat.label,
					Position = UDim2.fromScale((i - 1) / 3, 0),
					Size = UDim2.new(1 / 3, -8, 0, 22),
					value = stat.share,
					max = 1,
					tone = ({ "green", "red", "blue" })[i],
					text = `{stat.label} {stat.value}`,
				})
			end
			flow.text("At level 1. The bars show the toughest enemies there are.", Paper.SOFT, 14)
		end
		for _, line in Explain.numbers(id) do
			flow.item(nil, nil, line)
		end
	else
		locked(flow, entry.facts - seen.wins)
	end
	flow.section("CREASE'S SECRET NOTE", Paper.RED)
	if seen.secret then
		flow.item("STAR", nil, entry.page.secret)
	else
		locked(flow, entry.secret - seen.wins)
	end
end

function People.draw(book: Paper.Book, params: { [string]: any }, fresh: { [string]: boolean }, redraw: () -> ())
	if params.id and Data.byId[params.id] then
		params.world = Data.byId[params.id].world
	end
	if not params.world or params.world > People.worlds() then
		-- The newest world the player is in.
		params.world = 1
		for world = 1, Data.RAIDS - 1 do
			params.world = if People.worldOpen(world) then world else params.world
		end
	end
	if not params.id then
		local ids = Data.worlds[params.world]
		params.id = ids[1]
		for _, id in ids do
			if fresh[id] then
				params.id = id
				break
			end
		end
	end
	faces(book.left, params, fresh, redraw)
	if Codex.met(Store.profile, params.id) then
		filled(book.right, book.size, params.id)
	else
		blank(book.right, params.id)
	end
end

return People
