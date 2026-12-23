--!strict
-- The end of the story: a page that fills up. Each world's boss runs through a
-- picture of their world, then every hero runs by, and the player's own team
-- comes last. Plays after the first win of the last stage (Screens/Battle) and
-- again from the story log. A tap turns the page; SKIP, Backspace and B end it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require("../../UI")
local Landscape = require("./Landscape")
local Press = require("../../UI/Press")
local Store = require("../../App/Store")

local Fighters = require(ReplicatedStorage.Shared.Data.Fighters)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme, Motion = Kit.Theme, Kit.Motion
local CANVAS = Theme.CANVAS
local rgb = Color3.fromRGB

local Credits = {}

Credits.STAGE = "s10-10"

-- What became of them, by chapter, and the colour their world adds to the page.
local WORLDS = {
	{ color = rgb(226, 92, 88), text = "Sails from page to page now, singing. The bucket still leaks." },
	{ color = rgb(110, 92, 190), text = "Leaves the door open. Dinner is at seven, and it is loud." },
	{ color = rgb(112, 178, 140), text = "Checked the file again. New stamp: NOT ENDED." },
	{ color = rgb(64, 84, 150), text = "Stops at every station. Two of them are drawn in crayon." },
	{ color = rgb(168, 84, 160), text = "Calls every name out loud, every morning. It takes a while." },
	{ color = rgb(196, 156, 108), text = "Keeps the gate open. Finally got that soup bowl back." },
	{ color = rgb(92, 178, 230), text = "Sat down. The city stayed up, and clapped." },
	{ color = rgb(250, 190, 84), text = "Shared the noodles. Once." },
	{ color = rgb(150, 64, 84), text = "Is writing the next page himself. There is a funny hat in it." },
	{ color = rgb(120, 116, 128), text = "Gave back the last Link. Drawing again. Please don't ask when it's done." },
}

local WORLD_SECONDS, HEROES_SECONDS = 4.6, 3.4 -- the heroes' is for a picture of them standing still
local GROUND = 392 -- where the feet are
local RUN = 210 -- canvas pixels a second
local GAP = 150 -- between two heroes
local STANDING = 6 -- heroes in one picture, if nothing may move
local FRAME = Vector2.new(186, 44) -- where a world's picture hangs

-- The boss of a chapter's last stage.
local function bossOf(chapter: StageData.Chapter): string
	local stage = StageData.get(chapter.stages[#chapter.stages]) :: StageData.StageDef
	for _, enemy in stage.enemies do
		if enemy.boss then
			return enemy.unitId
		end
	end
	return stage.enemies[1].unitId
end

type Hero = { unitId: string, skin: string? }

-- The player's own team, and everybody else who is out.
local function heroes(): ({ Hero }, { Hero })
	local profile = Store.profile
	local team: { Hero }, others: { Hero } = {}, {}
	for _, unitId in Teams.active(profile).slots do
		local unit = profile.roster[unitId]
		if unit then
			table.insert(team, { unitId = unitId, skin = unit.skin })
		end
	end
	for _, unitId in Units.roster do
		local mine = false
		for _, hero in team do
			mine = mine or hero.unitId == unitId
		end
		if not mine then
			table.insert(others, { unitId = unitId })
		end
	end
	return team, others
end

-- Ten little panels along the top. One gets its colour with each world.
local function strip(parent: Frame): (count: number) -> ()
	local panels: { Frame } = {}
	for i = 1, #WORLDS do
		local panel = Instance.new("Frame")
		panel.Name = "Panel" .. i
		panel.BackgroundColor3 = rgb(236, 229, 216)
		panel.BorderColor3 = Theme.INK
		panel.BorderSizePixel = 2
		panel.Position = UDim2.fromOffset(CANVAS.X / 2 - 222 + (i - 1) * 45, 10)
		panel.Size = UDim2.fromOffset(38, 22)
		panel.Parent = parent
		panels[i] = panel
	end
	return function(count)
		for i, panel in panels do
			if i <= count then
				panel.BackgroundColor3 = WORLDS[i].color
			end
		end
		if panels[count] then
			Motion.pop(panels[count], 1.5, 0.3)
		end
	end
end

-- The page drawn full: ten panels, one in each world's colour, behind everybody.
local function fullPage(parent: Frame)
	local paper = rgb(236, 229, 216)
	for i, world in WORLDS do
		local row, column = (i - 1) // 5, (i - 1) % 5
		local panel = Instance.new("Frame")
		panel.Name = "Full" .. i
		panel.BackgroundColor3 = world.color:Lerp(paper, 0.45)
		panel.BorderColor3 = Theme.INK
		panel.BorderSizePixel = 3
		-- The gutters of the two rows don't meet, as on a good manga page.
		local x = 40 + column * 176 + (if row == 1 and column > 0 then -44 else 0)
		local wide = if row == 1 and column == 0 then 124 elseif row == 1 and column == 4 then 212 else 168
		panel.Position = UDim2.fromOffset(x, 46 + row * 176)
		panel.Size = UDim2.fromOffset(wide, 168)
		panel.ZIndex = 0
		panel.Parent = parent
	end
end

-- Runs in from the right and stops at `x`.
local function runIn(parent: Frame, unitId: string, skin: string?, x: number, scale: number, seconds: number)
	local figure = Kit.figure(parent, {
		unitId = unitId,
		skin = skin,
		scale = scale,
		look = -1,
		Position = UDim2.fromOffset(x, GROUND),
		ZIndex = 3,
	})
	if not Motion.reduced then
		figure:setStance("DASH", -1)
	end
	Motion.run(figure.root, "position", seconds, "outQuad", function(a)
		figure.root.Position = UDim2.fromOffset(math.round(x + (CANVAS.X + 200 - x) * (1 - a)), GROUND)
	end, function()
		figure:setStance("IDLE", -1)
	end)
	return figure
end

-- Yields until it is over. True if the player saw the last page.
function Credits.play(): boolean
	local thread = coroutine.running()
	local finished = false
	-- A window, so back closes it and changing screens cleans it up.
	local window = Kit.window({
		size = Vector2.new(100, 100),
		onClose = function()
			task.defer(thread, finished)
		end,
	})
	window.scope:add(Kit.Music.scene("soft"));
	(window.body.Parent :: Frame).Visible = false
	local paper = window.root:FindFirstChild("Shade") :: GuiObject
	paper.BackgroundColor3 = rgb(214, 205, 190)
	paper.BackgroundTransparency = 0

	local root = Kit.group(window.root, { Name = "Credits", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	local colour = strip(Kit.group(root, { Name = "Strip", Size = UDim2.fromScale(1, 1), ZIndex = 2 }))
	local box = Kit.panel(root, {
		Name = "Words",
		Position = UDim2.fromOffset(150, 424),
		Size = UDim2.fromOffset(660, 100),
		edge = Theme.GOLD,
		ZIndex = 3,
	})
	local name = Kit.heading(box, "", {
		Name = "Name",
		Position = UDim2.fromOffset(24, 16),
		Size = UDim2.new(1, -48, 0, 32),
		TextSize = Theme.HEADING,
		TextColor3 = Theme.GOLD,
		fit = true,
	})
	local text = Kit.body(box, "", {
		Name = "Text",
		Position = UDim2.fromOffset(24, 50),
		Size = UDim2.new(1, -48, 0, 34),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local function say(title: string, words: string)
		name.Text, text.Text = string.upper(title), words
	end

	local team, others = heroes()
	-- One page each: draws itself and says how long it stays, or nothing if it waits
	-- for the player.
	local pages: { (page: Frame) -> number? } = {}
	for i, chapter in StageData.chapters do
		local world = WORLDS[i]
		if not world then
			break
		end
		table.insert(pages, function(page: Frame): number?
			local boss = bossOf(chapter)
			local at = UDim2.fromOffset(FRAME.X, FRAME.Y)
			Landscape.draw(page, at, chapter.id, false)
			local picture = page:FindFirstChild("Landscape") :: GuiObject
			Motion.slide(picture, 60, 0, 0.3)
			Kit.plate(page, {
				Name = "World",
				Position = UDim2.fromOffset(FRAME.X - 24, FRAME.Y + 12),
				width = 330,
				height = 40,
				tone = "violet",
				text = string.upper(`{chapter.id}. {chapter.name}`),
				textSize = Theme.SMALL,
				ZIndex = 2,
			})
			local figure = runIn(page, boss, nil, if i % 2 == 0 then 400 else 560, 2, 0.9)
			task.delay(1.5, function()
				if figure.root.Parent and not Motion.reduced then
					figure:play("ATTACK")
				end
			end)
			colour(i)
			say(Fighters.get(boss).name, world.text)
			return WORLD_SECONDS
		end)
	end
	local function crowd(list: { Hero }): (page: Frame) -> number?
		return function(page)
			fullPage(page)
			say("And all the heroes", "Everyone who ran, kicked, healed, froze, shouted and chased.")
			if Motion.reduced then
				for i, hero in list do
					Kit.figure(page, {
						unitId = hero.unitId,
						scale = 1.5,
						Position = UDim2.fromOffset(CANVAS.X / 2 + (i - (#list + 1) / 2) * 140, GROUND),
					})
				end
				return HEROES_SECONDS
			end
			-- Only those in sight have a picture: a phone can't hold them all at once.
			local shown: { [number]: Kit.Figure } = {}
			Motion.loop(page, function(t)
				for i, hero in list do
					local x = CANVAS.X + 160 + (i - 1) * GAP - t * RUN
					local seen = x > -160 and x < CANVAS.X + 160
					local figure = shown[i]
					if seen and not figure then
						figure = Kit.figure(page, { unitId = hero.unitId, scale = 1.5, look = -1 })
						figure:setStance("DASH", -1)
						shown[i] = figure
					elseif figure and not seen then
						figure.root:Destroy()
						shown[i] = nil
					end
					if seen then
						figure.root.Position = UDim2.fromOffset(math.round(x / 2) * 2, GROUND - i % 2 * 70)
						figure.root.ZIndex = 3 - i % 2
					end
				end
			end)
			return (CANVAS.X + 320 + (#list - 1) * GAP) / RUN
		end
	end
	if not Motion.reduced then
		table.insert(pages, crowd(others))
	else
		for from = 1, #others, STANDING do
			table.insert(pages, crowd(table.move(others, from, math.min(from + STANDING - 1, #others), 1, {})))
		end
	end
	table.insert(pages, function(page: Frame): number?
		fullPage(page)
		Kit.heading(page, "THANK YOU FOR PLAYING!", {
			Name = "Thanks",
			Position = UDim2.fromOffset(80, 62),
			Size = UDim2.fromOffset(CANVAS.X - 160, 60),
			TextSize = Theme.TITLE,
			TextColor3 = Theme.GOLD,
			outline = 3,
			fit = true,
		})
		local names = {}
		for i, hero in team do
			local x = CANVAS.X / 2 + (i - (#team + 1) / 2) * 190
			runIn(page, hero.unitId, hero.skin, x, 2, 0.7 + i * 0.2)
			table.insert(names, Fighters.get(hero.unitId).name)
		end
		local crease = Kit.pet(page, {
			petId = "paper_crane",
			scale = 2,
			shadow = false,
			ZIndex = 4,
			Position = UDim2.fromOffset(CANVAS.X / 2, 190),
		})
		Motion.loop(crease.root, function(t)
			local look = if math.cos(t * 0.9) >= 0 then 1 else -1
			if crease.look ~= look then
				crease.look, crease.cell = look, -1
			end
			crease.root.Position = UDim2.fromOffset(
				CANVAS.X / 2 + math.round(math.sin(t * 0.9) * 130) * 2,
				186 + math.round(math.sin(t * 2.2) * 5) * 2
			)
		end)
		say(table.concat(names, ", "), "Page eleven is still blank. See you there!")
		Kit.Sound.play("chapter")
		return nil
	end)

	local page: Frame? = nil
	local at, since, stays = 0, 0, nil :: number?
	local now = 0
	local function turn()
		if window.closed then
			return
		end
		at += 1
		local draw = pages[at]
		if not draw then
			finished = true
			window.close()
			return
		end
		if page then
			page:Destroy()
			Kit.Sound.play("page")
		end
		local fresh = Kit.group(root, { Name = "Page", Size = UDim2.fromScale(1, 1), ZIndex = 1 })
		page = fresh
		since, stays = now, draw(fresh)
	end

	-- One tap area over the canvas, for a gamepad to rest on, and one around it.
	for i, size in { 3, 1 } do
		local tap = Press.button(if i == 1 then "Around" else "Tap")
		tap.AnchorPoint = Vector2.new(0.5, 0.5)
		tap.Position = UDim2.fromScale(0.5, 0.5)
		tap.Size = UDim2.fromScale(size, size)
		tap.Selectable = i == 2
		tap.SelectionImageObject = Kit.group(tap, { Name = "NoFrame", Visible = false })
		tap.ZIndex = 4
		tap.Parent = root
		Press.bind(tap, { quiet = true, press = turn })
		if i == 2 then
			Press.focus(tap)
		end
	end
	Kit.button(root, {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(CANVAS.X - 16, 6),
		Size = UDim2.fromOffset(120, 46),
		text = "SKIP",
		textSize = Theme.SMALL,
		kind = "quiet",
		ZIndex = 5,
		quietPress = true,
		onPress = function()
			Kit.Sound.back()
			window.close()
		end,
	})
	window.scope:add(UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space then
			turn()
		end
	end))
	turn()
	Motion.loop(root, function(t)
		now = t
		if stays and t - since >= stays then
			turn()
		end
	end, true)
	return coroutine.yield()
end

return Credits
