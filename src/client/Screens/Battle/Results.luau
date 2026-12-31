--!strict
-- After a battle: how it went, what it paid, and what to do next. It opens at
-- once and fills in when the server has checked the battle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleStats = require("../../Battle/BattleStats")
local Beaten = require("./Beaten")
local CosmeticFx = require("../../UI/CosmeticFx")
local Kit = require("../../UI")
local Overlay = require("../../UI/Overlay")
local Store = require("../../App/Store")
local Text = require("../../App/Text")
local Tips = require("./Tips")
local Unlocks = require("../../App/Unlocks")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local FightXp = require(ReplicatedStorage.Shared.Meta.FightXp)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

export type View = {
	stage: StageData.StageDef?, -- nil in a mode's battle (Battle/Modes)
	title: string, -- the stage's
	won: boolean,
	plain: boolean?, -- no best combo and chases
	headline: string?, -- a mode's own word for how it went, always in gold
	stats: BattleStats.BattleStats,
	comboBefore: number, -- the player's best combo ever, when the battle began
	team: { { id: string, unitId: string, skin: string? } }, -- id: "A1"
	-- A mode's own part of the result, see Modes.Mode.result.
	extra: ((parent: Frame, data: any, x: number, y: number, width: number) -> number)?,
}

-- One way on. `main` is the big gold one.
export type Choice = {
	name: string,
	text: string,
	note: string?,
	icon: string?,
	width: number?,
	main: boolean?,
	onPress: (button: Kit.Button) -> (),
}

-- Battles that start by themselves, and what they have brought in so far.
export type Run = {
	onward: boolean, -- Auto Next: on to the next stage. Otherwise the same one again
	auto: boolean, -- the moves are picked by Auto
	wins: number,
	resources: { [string]: number },
	gear: number,
	tokens: number,
}

-- One thing worth doing now, in the free place under the numbers.
export type Offer = {
	icon: string,
	title: string,
	text: string,
	button: string,
}
-- What became of it: other words in the same place, and no button.
export type Offered = { done: (title: string, text: string) -> () }

export type Results = {
	root: Frame,
	-- `data` is the settlement. Yields nothing.
	fill: (data: any, choices: { Choice }, run: Run?) -> (),
	setChoices: (choices: { Choice }) -> (),
	wait: () -> (), -- back to "counting"
	note: (text: string) -> (), -- one more pill beside the best combo
	-- The result didn't arrive; the buttons say what can be done.
	trouble: (text: string, choices: { Choice }) -> (),
	countdown: (seconds: number, done: () -> ()) -> () -> (), -- shown on the main button; returns stop
	tip: (tip: Tips.Tip, onPress: () -> ()) -> (),
	reason: (reason: Beaten.Reason) -> (), -- why it was lost, above the tip
	news: (item: Unlocks.Item, onPress: () -> ()) -> (), -- what this win opened
	-- There is room for one of news, offer and the totals of a run. First come, first
	-- served: ask `free` before an offer.
	free: () -> boolean,
	offer: (offer: Offer, onPress: (button: Kit.Button) -> ()) -> Offered,
}

local Results = {}

local RIGHT, WIDE = 424, 520 -- the column with the numbers

-- The stars ring first, then a coin for each reward, then the level-ups, all within a
-- second and a half. The buttons don't wait for it.
local STARS_TAKE = 0.95
local COIN, COINS = 0.08, 5 -- seconds between them, and how many at most

-- Feet of the team at the left; the first spot is the best fighter's.
local SPOTS = {
	{ x = 214, y = 420, scale = 2, z = 5 },
	{ x = 84, y = 404, scale = 1, z = 3 },
	{ x = 348, y = 402, scale = 1, z = 3 },
	{ x = 392, y = 384, scale = 1, z = 2 },
}

local function scene(root: Frame, view: View)
	local own = view.stats:mvp("A")
	local order = table.clone(view.team)
	table.sort(order, function(a: any, b: any): boolean
		return own ~= nil and a.id == own.id and b.id ~= own.id
	end)
	local pose = Store.profile.equipped.VICTORY_POSE
	if view.won and pose then
		local feet = {}
		for i in order do
			table.insert(feet, Vector2.new(SPOTS[i].x, SPOTS[i].y))
		end
		CosmeticFx.victory(root, pose, feet)
	end
	for i, unit in order do
		local spot = SPOTS[i]
		local figure = Kit.figure(root, {
			unitId = unit.unitId,
			skin = unit.skin,
			scale = spot.scale,
			look = if i > 2 then -1 else 1,
			Position = UDim2.fromOffset(spot.x, spot.y),
			ZIndex = spot.z,
		})
		if view.won and i == 1 then
			task.delay(0.5, function()
				if figure.root.Parent then
					figure:play("SKILL")
				end
			end)
		end
	end
	if own and #order > 0 and own.damage + own.healing > 0 then
		local plate = Kit.plate(root, {
			Name = "Best",
			Position = UDim2.fromOffset(20, 124),
			width = 230,
			height = 36,
			tone = "violet",
			text = "BEST FIGHTER",
			textSize = Theme.SMALL,
			icon = "CROWN",
			ZIndex = 6,
		})
		Kit.Motion.slide(plate, -60, 0, 0.3)
		Kit.heading(root, `{string.upper(Units.byId[order[1].unitId].name)}`, {
			Name = "BestName",
			Position = UDim2.fromOffset(28, 164),
			Size = UDim2.fromOffset(300, 20),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 6,
			fit = true,
		})
	end
end

local function goals(parent: Frame, stage: StageData.StageDef, data: any)
	local texts = { "Win the fight", "Nobody is knocked out", (stage.star :: any).text }
	local panel = Kit.panel(parent, {
		Name = "Stars",
		Position = UDim2.fromOffset(RIGHT, 62),
		Size = UDim2.fromOffset(WIDE, 104),
	})
	for i, text in texts do
		local met = data.starsMet[i]
		local spot = Kit.group(panel, {
			Name = "Goal" .. i,
			Position = UDim2.fromOffset((i - 1) * WIDE / 3, 0),
			Size = UDim2.fromScale(1 / 3, 1),
		})
		local star = Kit.icon(spot, if met then "STAR" else "STAR_EMPTY", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 34),
			Size = UDim2.fromOffset(48, 48),
		})
		Kit.body(spot, text, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 60),
			Size = UDim2.new(1, -16, 0, 38),
			TextSize = Theme.NOTE,
			TextColor3 = if met then Theme.TEXT else Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
			fit = true,
		})
		if met then
			task.delay(0.15 + i * 0.22, function()
				if star.Parent then
					Kit.Motion.pop(star, 1.9, 0.3)
					Kit.Sound.play("crit", 0.8 + i * 0.2)
				end
			end)
		end
	end
end

-- The coins start `at` seconds from now. Returns when they are done.
local function rewards(parent: Frame, data: any, y: number, at: number): number
	local entries = Kit.grantedEntries(data.granted, Store.profile.gear)
	local panel = Kit.panel(parent, {
		Name = "Rewards",
		title = "YOU GOT",
		Position = UDim2.fromOffset(RIGHT, y),
		Size = UDim2.fromOffset(WIDE, 146),
	})
	if data.firstClear then
		Kit.pill(panel, {
			Name = "First",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 8),
			tone = "green",
			text = "FIRST WIN BONUS",
		})
	elseif data.share == 1 then
		local full = Stages.repeatsLeft(Store.profile, math.floor(Store.now()))
		Kit.pill(panel, {
			Name = "FullLeft",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 8),
			text = `FULL PAY X{full} LEFT TODAY`,
		})
	elseif (data.share or 1) < 1 and #entries > 0 then
		Kit.pill(panel, {
			Name = "Late",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 8),
			text = "SMALLER REWARDS UNTIL TOMORROW",
		})
	end
	if #entries == 0 then
		Kit.body(
			panel,
			"You have all of today's rewards for stages you already won. New stages and new waves still pay!",
			{
				Name = "Late",
				Position = UDim2.fromOffset(20, 44),
				Size = UDim2.new(1, -40, 1, -54),
				TextSize = 20,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			}
		)
	end
	-- Up to five tiles at full size; more are drawn smaller.
	local pitch = math.min(100, (WIDE - 24) / math.max(#entries, 1))
	local size = math.min(1, (pitch - 4) / Kit.TILE_SIZE.X)
	for i, entry in entries do
		local spot = Kit.group(panel, {
			Name = "Reward" .. i,
			Position = UDim2.fromOffset(16 + (i - 1) * pitch + 46 * size, 88),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(Kit.TILE_SIZE.X, Kit.TILE_SIZE.Y),
		})
		local scale = Instance.new("UIScale")
		scale.Scale = size
		scale.Parent = spot
		local inner = Kit.group(spot, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
		})
		local tile = Kit.rewardTile(inner, { entry = entry })
		tile.root.Size = UDim2.fromScale(1, 1)
		Kit.Motion.pop(inner, 0.3, 0.2 + i * 0.05)
		if i <= COINS then
			task.delay(at + (i - 1) * COIN, function()
				if inner.Parent then
					Kit.Motion.pop(inner, 1.25, 0.2)
					Kit.Sound.play("coins", 0.94 + i * 0.06)
				end
			end)
		end
	end
	return at + math.min(#entries, COINS) * COIN
end

-- What each of the team learned, in a row under their feet. Level-ups are cheered `at`
-- seconds from now.
local function learned(parent: Frame, gains: { FightXp.Gain }, at: number)
	local up = false
	for i, gain in gains do
		local cell = Kit.group(parent, {
			Name = "Learned" .. i,
			Position = UDim2.fromOffset(14 + (i - 1) * 102, 424),
			Size = UDim2.fromOffset(98, 38),
		})
		local skin = Store.profile.roster[gain.unitId].skin
		Kit.portrait(cell, gain.unitId, { Size = UDim2.fromOffset(36, 36) }, Kit.skin(skin))
		Kit.heading(
			cell,
			if gain.levels > 0 then `LV {gain.level}!` elseif gain.xp > 0 then `+{gain.xp} XP` else "TOP",
			{
				Name = "Xp",
				Position = UDim2.fromOffset(40, 0),
				Size = UDim2.fromOffset(58, 20),
				TextSize = Theme.NOTE,
				TextColor3 = if gain.levels > 0 then Theme.GOLD elseif gain.xp > 0 then Theme.GOOD else Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Left,
				outline = 1,
				fit = true,
			}
		)
		local full = gain.need == 0
		local before = if gain.levels > 0 then 0 else gain.have - gain.xp
		local bar = Kit.bar(cell, {
			Position = UDim2.fromOffset(40, 21),
			Size = UDim2.fromOffset(58, 15),
			value = if full then 1 else math.max(0, before),
			max = if full then 1 else gain.need,
			tone = if full then "gold" else "green",
			text = "",
		})
		task.delay(0.4 + i * 0.1, function()
			if cell.Parent and not full then
				bar.set(gain.have, gain.need, "")
			end
		end)
		if gain.levels > 0 then
			up = true
			task.delay(at, function()
				if cell.Parent then
					Kit.Motion.pop(cell, 1.4, 0.3)
				end
			end)
		end
	end
	if up then
		task.delay(at, function()
			if parent:FindFirstChild("Learned1") then
				Kit.Sound.play("levelup")
			end
		end)
	end
end

local function starters(parent: Frame, data: any)
	for i, unit in data.granted.units do
		local tile = Kit.unitTile(parent, {
			Name = "Starter" .. i,
			unitId = unit.id,
			level = 1,
			slot = i,
			Position = UDim2.fromOffset(RIGHT + 8 + (i - 1) * 128, 96),
		})
		Kit.Motion.slide(tile.root, 200, 0, 0.2 + i * 0.12)
		Kit.body(parent, Units.byId[unit.id].name, {
			Name = "StarterName" .. i,
			Position = UDim2.fromOffset(RIGHT + 2 + (i - 1) * 128, 254),
			Size = UDim2.fromOffset(124, 40),
			TextSize = Theme.NOTE,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			fit = true,
		})
	end
	local gems = data.granted.resources.FREE_GEMS
	if gems then
		local row = Kit.panel(parent, {
			Name = "Gems",
			tone = "blue",
			Position = UDim2.fromOffset(RIGHT + 8, 304),
			Size = UDim2.fromOffset(496, 56),
		})
		Kit.icon(row, "FREE_GEMS", { Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(48, 48) })
		Kit.body(row, `{gems} Gems to summon new teammates!`, {
			Position = UDim2.fromOffset(72, 0),
			Size = UDim2.new(1, -84, 1, 0),
			TextSize = 20,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
end

-- Whether this battle has the longest combo the player ever landed. Not the very first one,
-- and only where the server counts it (not with a lent team).
local function isRecord(view: View, combo: number): boolean
	local best = Store.profile.counters.life.values.MAX_COMBO_REACHED or 0
	return view.comboBefore > 0 and combo > view.comboBefore and best >= combo
end

-- One line of plain text on a bar, so it reads over the wall of colour.
local function line(parent: Frame, name: string, text: string, y: number, color: Color3?)
	local bar = Kit.panel(parent, {
		Name = name,
		Position = UDim2.fromOffset(RIGHT, y),
		Size = UDim2.fromOffset(WIDE, 40),
	})
	Kit.body(bar, text, {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 1, 0),
		TextColor3 = color or Theme.TEXT,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
end

-- Everything a run has brought in: an icon and a number each.
local function runLine(parent: Frame, run: Run, y: number)
	local bar = Kit.panel(parent, {
		Name = "Run",
		Position = UDim2.fromOffset(RIGHT, y),
		Size = UDim2.fromOffset(WIDE, 40),
	})
	Kit.heading(bar, `{run.wins} WINS`, {
		Name = "Wins",
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(0, 92, 1, -2),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOOD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local all: { { icon: string, count: number } } = {}
	for _, id in Economy.RESOURCES do
		table.insert(all, { icon = id, count = run.resources[id] or 0 })
	end
	table.insert(all, { icon = "EVENT", count = run.tokens })
	table.insert(all, { icon = "WEAPON", count = run.gear })
	local shown = {}
	for _, item in all do
		if item.count > 0 then
			table.insert(shown, item)
		end
	end
	local pitch = math.min(100, (WIDE - 116) / math.max(1, #shown))
	for i, item in shown do
		local x = 110 + (i - 1) * pitch
		Kit.icon(bar, item.icon, { Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(24, 24) })
		Kit.heading(bar, Text.short(item.count), {
			Name = "Run_" .. item.icon,
			Position = UDim2.fromOffset(x + 27, 0),
			Size = UDim2.new(0, pitch - 31, 1, -2),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
	end
end

-- One thing worth doing now: picture, two lines and a button.
local function offerPanel(parent: Frame, offer: Offer, onPress: (button: Kit.Button) -> ()): Offered
	local panel = Kit.panel(parent, {
		Name = "Offer",
		tone = "raised",
		edge = Theme.GOLD,
		Position = UDim2.fromOffset(RIGHT, 366),
		Size = UDim2.fromOffset(WIDE, 66),
	})
	Kit.icon(panel, offer.icon, { Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(48, 48) })
	local words: Frame? = nil
	local function write(title: string, text: string, color: Color3)
		if words then
			words:Destroy()
		end
		local both = Kit.group(panel, {
			Name = "Words",
			Position = UDim2.fromOffset(68, 0),
			Size = UDim2.new(1, -206, 1, 0),
		})
		words = both
		Kit.heading(both, title, {
			Name = "What",
			Position = UDim2.fromOffset(0, 8),
			Size = UDim2.new(1, 0, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color,
			fit = true,
		})
		Kit.body(both, text, {
			Name = "Text",
			Position = UDim2.fromOffset(0, 34),
			Size = UDim2.new(1, 0, 0, 24),
			TextSize = Theme.NOTE,
			fit = true,
		})
	end
	write(offer.title, offer.text, Theme.GOLD)
	local button = Kit.button(panel, {
		Name = "Do",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(120, 46),
		text = offer.button,
		textSize = Theme.SMALL,
		kind = "secondary",
		onPress = onPress,
	})
	Kit.Motion.slide(panel, 560, 0, 0.35)
	return {
		done = function(newTitle, newText)
			if not panel.Parent then
				return
			end
			write(newTitle, newText, Theme.GOOD)
			button.root:Destroy()
			Kit.icon(panel, "CHECK", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -46, 0.5, 0),
				Size = UDim2.fromOffset(48, 48),
			})
		end,
	}
end

local function row(parent: Frame, y: number): Frame
	return Kit.stack(parent, {
		Name = "Facts",
		Position = UDim2.fromOffset(RIGHT, y),
		Size = UDim2.fromOffset(WIDE, 28),
		across = true,
		gap = 6,
	})
end

function Results.open(parent: Frame, view: View): Results
	local root = Kit.group(parent, { Name = "Results", Size = UDim2.fromScale(1, 1), ZIndex = 10 })
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Active = true -- taps don't reach the battle behind
	shade.AnchorPoint = Vector2.new(0.5, 0.5)
	shade.BackgroundColor3 = Theme.INK
	shade.BorderSizePixel = 0
	shade.Position = UDim2.fromScale(0.5, 0.5)
	shade.Size = UDim2.fromScale(3, 3)
	shade.ZIndex = 0
	shade.Parent = root
	Kit.Motion.run(shade, "fade", 0.25, "linear", function(a)
		shade.BackgroundTransparency = 1 - a * 0.8
	end)

	local kind = if view.stage then view.stage.kind else nil
	local dummy, prologue = kind == "DUMMY", kind == "PROLOGUE"
	local good = view.won or dummy or view.headline ~= nil
	-- A leaning wall of colour behind the team.
	local wall = Kit.slant(root, {
		tone = if dummy then "teal" elseif view.won then "gold" else "violet",
		width = 640,
		height = 300,
		lip = 0,
	}, { Name = "Wall", Position = UDim2.fromOffset(-150, 112), ZIndex = 1 })
	Kit.Motion.slide(wall, -500, 0, 0.3)
	local title = Kit.heading(
		root,
		if view.headline
			then view.headline
			elseif dummy then "NICE TEST!"
			elseif view.won and prologue then "YOUR TEAM!"
			elseif view.won then "VICTORY!"
			else "DEFEAT",
		{
			Name = "Title",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(212, 70),
			Size = UDim2.fromOffset(400, 70),
			TextSize = Theme.HUGE,
			TextColor3 = if good then Theme.GOLD else Theme.TEXT,
			outline = 2,
			ZIndex = 6,
			fit = true,
		}
	)
	Kit.Motion.pop(title, 1.8, 0.28)
	local team = Kit.group(root, { Name = "Team", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	scene(team, view)
	Kit.heading(root, string.upper(view.title), {
		Name = "Stage",
		Position = UDim2.fromOffset(RIGHT, 22),
		Size = UDim2.fromOffset(WIDE, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 6,
		fit = true,
	})

	local column = Kit.group(root, { Name = "Column", Size = UDim2.fromScale(1, 1), ZIndex = 4 })
	local buttons = Kit.group(root, { Name = "Buttons", Size = UDim2.fromScale(1, 1), ZIndex = 7 })
	local function wait()
		column:ClearAllChildren()
		buttons:ClearAllChildren()
		local loading = Kit.group(column, {
			Name = "Counting",
			Position = UDim2.fromOffset(RIGHT, 120),
			Size = UDim2.fromOffset(WIDE, 160),
		})
		Kit.loading(loading, { text = "COUNTING REWARDS" })
	end
	wait()
	local main: Kit.Button? = nil

	local function showStats()
		local window = Kit.window({ title = "BATTLE STATS", size = Vector2.new(620, 392) })
		local most = 1
		for _, line in view.stats:side("A") do
			most = math.max(most, line.damage)
		end
		for i, line in view.stats:side("A") do
			local unit = view.team[i]
			local item = Kit.panel(window.body, {
				Name = line.id,
				tone = "raised",
				Position = UDim2.fromOffset(0, (i - 1) * 76),
				Size = UDim2.new(1, 0, 0, 70),
			})
			Kit.portrait(
				item,
				unit.unitId,
				{ Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(56, 56) },
				Kit.skin(unit.skin)
			)
			Kit.body(item, Units.byId[unit.unitId].name, {
				Position = UDim2.fromOffset(76, 6),
				Size = UDim2.fromOffset(240, 24),
				fit = true,
			})
			local extra = {}
			if line.kills > 0 then
				table.insert(extra, `{line.kills} KO`)
			end
			if line.healing > 0 then
				table.insert(extra, `{Text.number(line.healing)} healed`)
			end
			Kit.body(item, table.concat(extra, "   "), {
				Position = UDim2.fromOffset(320, 6),
				Size = UDim2.fromOffset(248, 24),
				TextColor3 = Theme.GOOD,
				TextXAlignment = Enum.TextXAlignment.Right,
				fit = true,
			})
			Kit.bar(item, {
				Position = UDim2.fromOffset(76, 36),
				Size = UDim2.fromOffset(492, 24),
				value = line.damage,
				max = most,
				tone = "red",
				text = `{Text.number(line.damage)} damage`,
			})
		end
	end

	local function setChoices(choices: { Choice })
		buttons:ClearAllChildren()
		main = nil
		local x = 948
		for i, choice in choices do
			local width = choice.width or (if choice.main then 270 else 126)
			x -= width
			local height = if choice.main then 88 else 60
			local props: { [string]: any } = {
				Name = choice.name,
				Position = UDim2.fromOffset(x, 528 - height),
				Size = UDim2.fromOffset(width, height),
				kind = if choice.main then "primary" else "secondary",
				text = choice.text,
				textSize = if choice.main then Theme.HEADING else Theme.SMALL,
				note = choice.note or (if choice.main then "" else nil),
				icon = choice.icon,
				onPress = choice.onPress,
			}
			local button = if choice.main then Kit.hero(buttons, props) else Kit.button(buttons, props)
			x -= 8
			if i == 1 then
				Kit.focus(button.root)
			end
			if choice.main then
				main = button
			end
		end
		if #view.team > 0 then
			Kit.button(buttons, {
				Name = "Stats",
				Position = UDim2.fromOffset(12, 468),
				Size = UDim2.fromOffset(92, 60),
				kind = "quiet",
				text = "STATS",
				textSize = Theme.SMALL,
				onPress = showStats,
			})
		end
	end

	return {
		root = root,
		setChoices = setChoices,
		wait = wait,
		fill = function(data, choices, run)
			column:ClearAllChildren()
			setChoices(choices)
			local y = 62
			if prologue and data.granted then
				Kit.body(column, "These four are yours to keep.", {
					Position = UDim2.fromOffset(RIGHT + 8, 58),
					Size = UDim2.fromOffset(WIDE, 24),
					TextSize = 20,
				})
				starters(column, data)
				return
			end
			local at = 0.3
			if data.starsMet then
				at = STARS_TAKE
				goals(column, view.stage :: StageData.StageDef, data)
				y = 176
			end
			if view.extra then
				y += view.extra(column, data, RIGHT, y, WIDE) + 10
			end
			if data.granted then
				at = rewards(column, data, y, at)
				y += 156
			end
			if data.fightXp then
				learned(column, data.fightXp, at + 0.1)
			end
			if view.plain then
				return
			end
			local facts = row(column, y)
			local record = isRecord(view, data.maxCombo)
			local combo = Kit.pill(facts, {
				Name = "Combo",
				icon = "BOLT",
				tone = if record then "gold" else nil,
				text = if record then `NEW RECORD! {data.maxCombo} HITS` else `BEST COMBO {data.maxCombo}`,
				textColor = if record then Theme.INK else Theme.GOLD,
				LayoutOrder = 1,
			})
			if record then
				task.delay(1, function() -- after the stars
					if combo.Parent then
						Kit.Motion.pop(combo, 1.5, 0.35)
						Kit.Sound.play("launch", 1.2)
					end
				end)
			end
			Kit.pill(facts, {
				Name = "Chases",
				text = string.upper(Text.plural(data.chases, "chase")),
				LayoutOrder = 2,
			})
			if (data.xpBonus or 0) > 0 then
				Kit.pill(facts, {
					Name = "XpBonus",
					icon = "XP",
					tone = "green",
					text = `+{data.xpBonus} BONUS XP`,
					LayoutOrder = 3,
				})
			end
			y += 36
			if dummy then
				local damage = 0
				for _, line in view.stats:side("A") do
					damage += line.damage
				end
				line(column, "Damage", `Your team did {Text.number(damage)} damage in {data.rounds} rounds.`, y)
				return
			end
			if data.wave then
				local best = data.won and data.firstClear
				line(
					column,
					"Wave",
					if best
						then `New best: wave {data.bestWave}!`
						elseif data.won then `Your best is wave {data.bestWave}.`
						else `You reached wave {data.wave}. Your best is wave {data.bestWave}.`,
					y,
					if best then Theme.GOLD else nil
				)
				y += 46
			end
			if run and run.wins > 1 then
				runLine(column, run, y)
			end
		end,
		trouble = function(text, choices)
			column:ClearAllChildren()
			setChoices(choices)
			local panel = Kit.panel(column, {
				Name = "Trouble",
				title = "ONE MOMENT",
				Position = UDim2.fromOffset(RIGHT, 120),
				Size = UDim2.fromOffset(WIDE, 130),
			})
			Kit.body(panel, text, {
				Position = UDim2.fromOffset(16, 44),
				Size = UDim2.new(1, -32, 1, -56),
				TextSize = 20,
				TextYAlignment = Enum.TextYAlignment.Top,
			})
		end,
		note = function(text)
			local facts = column:FindFirstChild("Facts")
			if facts then
				Kit.pill(facts, { Name = "Note", icon = "QUESTS", tone = "green", text = text, LayoutOrder = 9 })
			end
		end,
		countdown = function(seconds, done)
			local button = main
			if not button then
				return function() end
			end
			local stopped = false
			-- Holds while a window is open (Battle Stats), so no fight starts behind it.
			local function goesOn(): boolean
				while Overlay.top() and not stopped and button.root.Parent do
					task.wait(0.1)
				end
				return not stopped and button.root.Parent ~= nil
			end
			task.spawn(function()
				for left = seconds, 1, -1 do
					if not goesOn() then
						return
					end
					button:setNote(`Starts in {left}...`)
					task.wait(1)
				end
				if goesOn() then
					done()
				end
			end)
			return function()
				stopped = true
			end
		end,
		news = function(item, onPress)
			local held = column:FindFirstChild("Run")
			if held then
				held:Destroy() -- the news takes its place
			end
			local panel = Kit.panel(column, {
				Name = "News",
				tone = item.tone,
				edge = Theme.GOLD,
				Position = UDim2.fromOffset(RIGHT, 366),
				Size = UDim2.fromOffset(WIDE, 66),
			})
			Kit.icon(panel, item.icon, { Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(48, 48) })
			Kit.heading(panel, `NEW: {string.upper(item.name)}`, {
				Name = "What",
				Position = UDim2.fromOffset(68, 8),
				Size = UDim2.new(1, -206, 0, 24),
				TextXAlignment = Enum.TextXAlignment.Left,
				fit = true,
			})
			Kit.body(panel, item.text, {
				Name = "Text",
				Position = UDim2.fromOffset(68, 34),
				Size = UDim2.new(1, -206, 0, 24),
				TextSize = Theme.NOTE,
				fit = true,
			})
			Kit.button(panel, {
				Name = "ShowMe",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(120, 46),
				text = "SHOW ME",
				textSize = Theme.SMALL,
				kind = "quiet",
				onPress = onPress,
			})
			Kit.Motion.slide(panel, 560, 0, 0.35)
			Kit.Sound.reward()
		end,
		free = function()
			for _, name in { "News", "Offer", "Run", "Tip", "Starter1" } do
				if column:FindFirstChild(name) then
					return false
				end
			end
			return true
		end,
		offer = function(offer, onPress)
			return offerPanel(column, offer, onPress)
		end,
		reason = function(reason)
			local panel = Kit.panel(column, {
				Name = "Reason",
				Position = UDim2.fromOffset(RIGHT, 242),
				Size = UDim2.fromOffset(WIDE, 50),
			})
			Kit.portrait(panel, reason.unitId, { Position = UDim2.fromOffset(10, 5), Size = UDim2.fromOffset(40, 40) })
			Kit.body(panel, reason.text, {
				Name = "Text",
				Position = UDim2.fromOffset(62, 4),
				Size = UDim2.new(1, -76, 1, -8),
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
		end,
		tip = function(tip, onPress)
			local panel = Kit.panel(column, {
				Name = "Tip",
				title = "TRY THIS",
				tone = "raised",
				edge = Theme.GOLD,
				Position = UDim2.fromOffset(RIGHT, 300),
				Size = UDim2.fromOffset(WIDE, 108),
			})
			Kit.body(panel, tip.text, {
				Position = UDim2.fromOffset(16, 38),
				Size = UDim2.new(1, if tip.button then -176 else -32, 1, -46),
				fit = true,
				TextYAlignment = Enum.TextYAlignment.Top,
			})
			if tip.button then
				Kit.button(panel, {
					Name = "Go",
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, -12, 1, -12),
					Size = UDim2.fromOffset(148, 52),
					text = tip.button,
					textSize = Theme.SMALL,
					kind = "secondary",
					onPress = onPress,
				})
			end
		end,
	}
end

return Results
