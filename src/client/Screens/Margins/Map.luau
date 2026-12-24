--!strict
-- The map of a run, doodled on a notebook page: ten steps from left to right, up to
-- three places each, and the ways between them. Below it the place that was tapped.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Pieces = require("./Pieces")
local Press = require("../../UI/Press")
local Router = require("../../App/Router")
local Text = require("../../App/Text")

local ArenaTeam = require(ReplicatedStorage.Shared.Content.ArenaTeam)
local Data = require(ReplicatedStorage.Shared.Data.Margins)
local MarginFight = require(ReplicatedStorage.Shared.Content.MarginFight)
local Margins = require(ReplicatedStorage.Shared.Meta.Domains.Margins)
local State = require(ReplicatedStorage.Shared.Meta.State.Margins)

local Theme = Kit.Theme

local PAGE = { x = 8, y = 4, width = 944, height = 236 }
local FIRST, STEP, LANE = 54, 92, 72
local NODE = 56
local PAPER, RULE = Color3.fromRGB(247, 241, 222), Color3.fromRGB(176, 206, 232)
local RED, PENCIL = Color3.fromRGB(232, 120, 120), Color3.fromRGB(92, 84, 110)

local LOOK: { [string]: { icon: string, tone: string, name: string } } = {
	FIGHT = { icon = "ARENA", tone = "blue", name = "A FIGHT" },
	ELITE = { icon = "HARD", tone = "violet", name = "A TOUGH FIGHT" },
	EVENT = { icon = "MYSTERY", tone = "pink", name = "SOMETHING ODD" },
	REST = { icon = "REST", tone = "green", name = "A REST" },
	BOSS = { icon = "CROWN", tone = "red", name = "THE BOSS" },
}

local Map = {}

local function where(row: number, at: number, places: number): Vector2
	return Vector2.new(FIRST + (row - 1) * STEP, PAGE.height / 2 + (at - (places + 1) / 2) * LANE)
end

local function line(parent: Frame, size: UDim2, position: UDim2, color: Color3)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.Position, frame.Size = position, size
	frame.Parent = parent
end

-- Pencil dots from one place to the next.
local function way(paper: Frame, from: Vector2, to: Vector2, strong: boolean)
	local length = (to - from).Magnitude
	local dots = math.floor(length / 10)
	for i = 1, dots do
		local at = from + (to - from) * (i / dots)
		if (at - from).Magnitude > NODE / 2 and (to - at).Magnitude > NODE / 2 + 2 then
			local size = if strong then 6 else 4
			line(
				paper,
				UDim2.fromOffset(size, size),
				UDim2.fromOffset(math.floor(at.X) - size / 2, math.floor(at.Y) - size / 2),
				if strong then RED else PENCIL
			)
		end
	end
end

local function face(id: string, run: State.Run): string
	return Data.bosses.byId[id].face or ArenaTeam.looks(run.team)[1].unitId
end

type Chosen = { row: number, at: number }

-- What waits at a place, and the button that goes there.
local function details(root: Frame, run: State.Run, chosen: Chosen, open: boolean, pick: () -> ())
	local place = run.map[chosen.row][chosen.at]
	local fight = if run.step == "FIGHT" then run.fight else nil
	local kind = if fight then fight.kind else place.kind
	local look = LOOK[kind]
	local rules = Data.rules(run.heat)
	local panel = Kit.panel(root, {
		Name = "Details",
		Position = UDim2.fromOffset(8, 246),
		Size = UDim2.fromOffset(944, 112),
		edge = Theme.tone(look.tone).light,
	})
	local boss = if kind == "BOSS" then Data.bosses.byId[run.boss] else nil
	Kit.icon(panel, look.icon, { Position = UDim2.fromOffset(12, 8) })
	Kit.heading(panel, if boss then string.upper(boss.name) else look.name, {
		Name = "What",
		Position = UDim2.fromOffset(50, 10),
		Size = UDim2.fromOffset(360, 28),
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local text = if boss
		then boss.text
		elseif kind == "REST" then `Heal {math.round(rules.rest * 100)}%, or make a boon better.`
		elseif kind == "EVENT" then "Nobody knows. Not even the map."
		elseif kind == "ELITE" then "A leader and a battlefield with a twist. A rarer boon if you win."
		else "Win it and pick a boon."
	local field = if fight then fight.field else place.field
	if field and not boss then
		text = `{Data.fields[field].name}: {Data.fields[field].text}`
	end
	Kit.body(panel, text, {
		Name = "About",
		Position = UDim2.fromOffset(14, 42),
		Size = UDim2.fromOffset(396, 62),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local faces: { string } = {}
	if boss then
		for i, member in boss.members or {} do
			faces[i] = member.id
		end
		if boss.mirror then
			for i, own in ArenaTeam.looks(run.team) do
				faces[i] = own.unitId
			end
		end
	elseif kind == "FIGHT" or kind == "ELITE" then
		faces = MarginFight.faces((if fight then fight.foes else place.foes) :: string)
	end
	for i, id in faces do
		local tile = Kit.panel(panel, {
			Name = "Foe" .. i,
			tone = "raised",
			edge = Theme.BAD,
			Position = UDim2.fromOffset(420 + (i - 1) * 66, 12),
			Size = UDim2.fromOffset(62, 62),
		})
		Kit.portrait(tile, id, { Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(56, 56) })
	end
	local pays = if boss
		then Data.bossPages(run.heat)
		elseif kind == "FIGHT" or kind == "ELITE" then Data.PAGES[kind]
		else 0
	if pays > 0 then
		Kit.body(panel, `{Text.plural(pays, "page")} for winning`, {
			Name = "Pays",
			Position = UDim2.fromOffset(420, 78),
			Size = UDim2.fromOffset(260, 26),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
	end
	if boss and not open then
		Kit.body(panel, boss.tip, {
			Name = "Tip",
			Position = UDim2.fromOffset(692, 8),
			Size = UDim2.fromOffset(240, 96),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.GOOD,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	elseif not open then
		Kit.body(panel, if chosen.row <= run.row then "You have been past this one." else "Too far away for now.", {
			Name = "Later",
			Position = UDim2.fromOffset(700, 8),
			Size = UDim2.fromOffset(230, 96),
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
	else
		local fights = kind ~= "REST" and kind ~= "EVENT"
		local go = Kit.button(panel, {
			Name = "Go",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(232, 76),
			kind = "primary",
			icon = if fights then "PLAY" else nil,
			text = if fights then "FIGHT!" else "GO!",
			textSize = Theme.HEADING,
			onPress = function(button)
				-- A move that leads to a fight goes right into it.
				if run.step == "MAP" then
					local moved = Act.run(button, "Margins.move", { at = chosen.at })
					if not moved.ok or moved.data.step ~= "FIGHT" then
						return
					end
				end
				Router.open("Battle", { stageId = `margin-{run.id}-{chosen.row}` })
			end,
		})
		Kit.focus(go.root)
	end
	pick()
end

function Map.draw(root: Frame, run: State.Run)
	local paper = Kit.group(root, {
		Name = "Page",
		Position = UDim2.fromOffset(PAGE.x, PAGE.y),
		Size = UDim2.fromOffset(PAGE.width, PAGE.height),
	})
	paper.BackgroundTransparency = 0
	paper.BackgroundColor3 = PAPER
	for y = 20, PAGE.height - 8, 24 do
		line(paper, UDim2.new(1, 0, 0, 2), UDim2.fromOffset(0, y), RULE)
	end
	line(paper, UDim2.new(0, 2, 1, 0), UDim2.fromOffset(14, 0), RED)

	local ways = if run.step == "MAP" then Margins.ways(run) else {}
	for r, row in run.map do
		local after = run.map[r + 1]
		for i, place in row do
			for _, to in if after then place.to else {} do
				way(
					paper,
					where(r, i, #row),
					where(r + 1, to, #after),
					run.step == "MAP" and r == run.row and i == run.at
				)
			end
		end
	end

	local chosen: Chosen = if run.step == "FIGHT" or run.row == #run.map
		then { row = run.row, at = run.at }
		else { row = run.row + 1, at = ways[math.ceil(#ways / 2)] or 1 }
	local rings: { [string]: Frame } = {}
	local detail: Frame? = nil

	local function show()
		if detail then
			detail:Destroy()
		end
		local fresh = Kit.group(root, { Name = "Below", Size = UDim2.fromScale(1, 1) })
		detail = fresh
		local open = if run.step == "FIGHT"
			then chosen.row == run.row and chosen.at == run.at
			else chosen.row == run.row + 1 and table.find(ways, chosen.at) ~= nil
		details(fresh, run, chosen, open, function()
			for key, ring in rings do
				ring.Visible = key == `{chosen.row}-{chosen.at}`
			end
		end)
	end

	for r, row in run.map do
		for i, place in row do
			local look = LOOK[place.kind]
			local at = where(r, i, #row)
			local here = r == run.row and i == run.at
			local open = r == run.row + 1 and table.find(ways, i) ~= nil
			local tone = if open or here or (r > run.row and place.kind == "BOSS") then look.tone else "quiet"
			local size = if place.kind == "BOSS" then NODE + 16 else NODE
			local node = Press.button(`Place{r}-{i}`)
			node.AnchorPoint = Vector2.new(0.5, 0.5)
			node.Position = UDim2.fromOffset(at.X, at.Y)
			node.Size = UDim2.fromOffset(size, size)
			node.ZIndex = 3
			node.Parent = paper
			local ring = Instance.new("Frame")
			ring.Name = "Ring"
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.BackgroundColor3 = Theme.INK
			ring.BorderSizePixel = 0
			ring.Position = UDim2.fromScale(0.5, 0.5)
			ring.Size = UDim2.fromOffset(size + 10, size + 10)
			ring.ZIndex = 0
			ring.Parent = node
			rings[`{r}-{i}`] = ring
			Kit.panel(node, {
				Name = "Back",
				tone = tone,
				edge = if open or here then Theme.GOLD else nil,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 1,
			})
			if place.kind == "BOSS" then
				Kit.portrait(node, face(run.boss, run), {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(size - 10, size - 10),
					ZIndex = 2,
				})
			else
				Kit.icon(node, look.icon, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					ImageTransparency = if r <= run.row and not here then 0.5 else 0,
					ZIndex = 2,
				})
			end
			if here then
				Kit.portrait(node, ArenaTeam.looks(run.team)[1].unitId, {
					Name = "Here",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(1, -4, 0, 4),
					Size = UDim2.fromOffset(40, 40),
					ZIndex = 4,
				})
			end
			if open then
				Kit.Motion.loop(node, function(t)
					node.Rotation = math.sin(t * 3 + i) * 3
				end)
			end
			Press.bind(node, {
				press = function()
					chosen = { row = r, at = i }
					show()
				end,
			})
		end
	end
	show()

	local strip = Pieces.strip(root, run, 364)
	Kit.button(strip, {
		Name = "Quit",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(150, 48),
		kind = "quiet",
		text = "END RUN",
		textSize = Theme.SMALL,
		onPress = Pieces.quit,
	})
	Kit.body(
		strip,
		if run.row == 0
			then "Tap a place to see what waits there. HP carries over from fight to fight."
			else `Fights won: {run.won}. Pages: {run.pages}.`,
		{
			Name = "Hint",
			Position = UDim2.fromOffset(548, 10),
			Size = UDim2.fromOffset(220, 84),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		}
	)
end

return Map
