--!strict
-- Everything about the chosen stage before the fight: who is there and how the
-- player's team matches up, the star goals, the pay, and FIGHT.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearText = require("../Units/GearText")
local Info = require("./Info")
local Kit = require("../../UI")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")
local Unlocks = require("../../App/Unlocks")

local Drops = require(ReplicatedStorage.Shared.Data.Drops)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Fighters = require(ReplicatedStorage.Shared.Data.Fighters)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Mobs = require(ReplicatedStorage.Shared.Data.Mobs)
local Query = require(ReplicatedStorage.Shared.BattleSim.Query)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Detail = {}

Detail.SIZE = Vector2.new(340, 464)

local WIDE = Detail.SIZE.X

local function left(parent: Instance, text: string, x: number, y: number, width: number, color: Color3?): TextLabel
	return Kit.heading(parent, text, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, 20),
		TextSize = Theme.SMALL,
		TextColor3 = color or Theme.TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
end

local function list(names: { string }): string
	local last = table.remove(names)
	return if #names == 0 then last :: string else `{table.concat(names, ", ")} and {last}`
end

-- Who in the team hits this enemy harder, and who it hits harder.
function Detail.matchup(team: { string }, enemyId: string): ({ string }, { string })
	local good, bad = {}, {}
	local enemy = Fighters.get(enemyId).element
	for _, unitId in team do
		local unit = Units.byId[unitId]
		if Query.elementRelation(unit.element, enemy) > 0 then
			table.insert(good, unit.name)
		end
		if Query.elementRelation(enemy, unit.element) > 0 then
			table.insert(bad, unit.name)
		end
	end
	return good, bad
end

local function enemies(parent: Frame, stage: Info.StageDef, team: { string })
	local count = math.max(#stage.enemies, 1)
	local size = 70
	local gap = 10
	local x = (WIDE - count * size - (count - 1) * gap) / 2
	for i, enemy in stage.enemies do
		local def = Fighters.get(enemy.unitId)
		local tile: TextButton = Instance.new("TextButton")
		tile.Name = "Enemy" .. i
		tile.AutoButtonColor = false
		tile.BackgroundTransparency = 1
		tile.Text = ""
		tile.Position = UDim2.fromOffset(x + (i - 1) * (size + gap), 92)
		tile.Size = UDim2.fromOffset(size, size)
		tile.Parent = parent
		Kit.panel(tile, {
			Name = "Back",
			Size = UDim2.fromScale(1, 1),
			tone = if enemy.boss then "red" else "raised",
			edge = Theme.elementTone(def.element).light,
			ZIndex = 0,
		})
		Kit.portrait(tile, enemy.unitId, {
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.fromOffset(58, 58),
		})
		Kit.icon(tile, def.element, {
			Name = "Element",
			Position = UDim2.fromOffset(-5, -5),
			Size = UDim2.fromOffset(26, 26),
			ZIndex = 3,
		})
		if enemy.boss then
			Kit.icon(tile, "CROWN", {
				Name = "Boss",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, -3),
				Size = UDim2.fromOffset(32, 32),
				ZIndex = 4,
			})
		end
		Kit.heading(tile, `Lv{enemy.level}`, {
			outline = 1,
			Name = "Level",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, 3),
			Size = UDim2.fromOffset(size, 18),
			TextSize = Theme.SMALL,
			ZIndex = 3,
		})
		local good, bad = Detail.matchup(team, enemy.unitId)
		local marks = {}
		if #good > 0 then
			table.insert(marks, { icon = "ARROW_UP", tone = "green" })
		end
		if #bad > 0 then
			table.insert(marks, { icon = "ARROW_DOWN", tone = "red" })
		end
		for n, mark in marks do
			local spot = Kit.panel(tile, {
				Name = mark.icon,
				tone = mark.tone,
				Position = UDim2.new(1, -17, 0, -6 + (n - 1) * 24),
				Size = UDim2.fromOffset(24, 24),
				ZIndex = 4,
			})
			Kit.icon(spot, mark.icon, {
				Position = UDim2.fromOffset(4, 4),
				Size = UDim2.fromOffset(16, 16),
			})
		end
		local mob = Mobs.byId[enemy.unitId]
		local trick = if mob then mob.passive else nil
		if trick and trick.text then
			-- It can do something of its own: worth a tap.
			Kit.icon(tile, "INFO", {
				Name = "Trick",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, -6, 1, 4),
				Size = UDim2.fromOffset(24, 24),
				ZIndex = 4,
			})
		end
		tile.Activated:Connect(function()
			local lines = {}
			if #good > 0 then
				table.insert(lines, `{list(good)} {if #good == 1 then "hits" else "hit"} it harder.`)
			end
			if #bad > 0 then
				table.insert(lines, `It hits {list(bad)} harder.`)
			end
			if #lines == 0 then
				table.insert(lines, "An even match for your team.")
			end
			if trick and trick.text then
				table.insert(lines, 1, `{trick.name}: {trick.text}`)
			end
			Kit.tip(tile, def.name, table.concat(lines, " "), true)
		end)
	end
end

-- Icons with amounts in a row. "Got it" once a first win is collected.
local function pay(parent: Frame, title: string, reward: any, y: number, taken: boolean)
	local row = Kit.group(parent, {
		Name = string.gsub(title, " ", ""),
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(WIDE, 30),
	})
	left(row, title, 14, 5, 82, if taken then Theme.MUTED else Theme.GOLD)
	if taken then
		Kit.icon(row, "CHECK", { Position = UDim2.fromOffset(110, 3), Size = UDim2.fromOffset(24, 24) })
		Kit.body(row, "Got it!", {
			Position = UDim2.fromOffset(140, 3),
			Size = UDim2.fromOffset(150, 24),
			TextColor3 = Theme.GOOD,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		return
	end
	-- The same thing twice (two pieces of gear) is one icon and a count.
	local shown, order = {}, {}
	for _, entry in Kit.rewardEntries(reward) do
		local icon = if entry.kind == "resource"
			then entry.id
			elseif entry.kind == "gear" then Kit.gearIcon(entry.id)
			elseif entry.kind == "unit" then "TEAM"
			else "GIFT"
		if not shown[icon] then
			shown[icon] = 0
			table.insert(order, icon)
		end
		shown[icon] += entry.amount
	end
	local tight = #order > 3
	local pitch, size = if tight then 240 // #order else 72, if tight then 18 else 24
	for i, icon in order do
		local x = (if tight then 98 else 108) + (i - 1) * pitch
		Kit.icon(row, icon, { Position = UDim2.fromOffset(x, 15 - size / 2), Size = UDim2.fromOffset(size, size) })
		Kit.heading(row, Text.short(shown[icon], if tight then 1000 else nil), {
			Name = "Amount" .. i,
			Position = UDim2.fromOffset(x + size + 1, 5),
			Size = UDim2.fromOffset(pitch - size - 1, 20),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
	end
end

-- Where the first win's pay was: the boss's own item, how likely it is, and by when it
-- comes for sure. A tap tells the rest.
local function dropRow(parent: Frame, stage: Info.StageDef, drop: StageData.Drop)
	local item = Gear.items[drop.item]
	local sure = Stages.dropIn(Store.profile, stage.id)
	local row: Kit.Button
	row = Kit.button(parent, {
		Name = "Drop",
		Position = UDim2.fromOffset(10, 238),
		Size = UDim2.fromOffset(WIDE - 20, 40),
		kind = "quiet",
		onPress = function()
			Kit.tip(
				row.root,
				item.name,
				`{item.text} If it drops: {GearText.odds(Drops.ODDS[drop.odds])}. `
					.. `Only your first {Economy.REPEATS_FULL} repeat wins a day can drop it.`,
				true
			)
		end,
	})
	Kit.icon(row.face, string.upper(item.id), {
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.fromOffset(24, 24),
	})
	left(row.face, `{item.name} {Text.percent(Drops.CHANCE)}`, 36, 8, 150, Theme.GOLD).Name = "Chance"
	local by = left(
		row.face,
		if sure == 1 then "Next win for sure" else `Sure in {sure} wins`,
		188,
		8,
		WIDE - 20 - 196,
		Theme.MUTED
	)
	by.Name, by.TextXAlignment = "Sure", Enum.TextXAlignment.Right
end

local function goals(parent: Frame, stage: Info.StageDef)
	if stage.star then
		local met = Store.profile.story.stars[stage.id] or 0
		for i, text in { "Win the fight", "Nobody is knocked out", stage.star.text } do
			-- The win is always one of the stars; with two, `goal` says which the other
			-- was. Saves from before that was kept only know the count.
			local on = met == 3 or (i == 1 and met > 0) or (met == 2 and Store.profile.story.goal[stage.id] == i)
			Kit.icon(parent, if on then "STAR" else "STAR_EMPTY", {
				Name = "Goal" .. i,
				Position = UDim2.fromOffset(14, 146 + i * 24),
				Size = UDim2.fromOffset(24, 24),
			})
			Kit.body(parent, text, {
				Position = UDim2.fromOffset(46, 146 + i * 24),
				Size = UDim2.fromOffset(WIDE - 150, 24),
				TextSize = Theme.NOTE,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
		end
		if met > 0 then
			Kit.pill(parent, {
				Name = "Best",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromOffset(WIDE - 12, 170),
				icon = "STAR",
				text = `{met}/3`,
			})
		end
		return
	end
	-- Waves and events have no stars: say what is special instead.
	local box = Kit.panel(parent, {
		Name = "Special",
		tone = "raised",
		Position = UDim2.fromOffset(12, 176),
		Size = UDim2.fromOffset(WIDE - 24, 60),
	})
	local modifier = stage.modifier
	Kit.icon(box, if modifier then "BOLT" elseif stage.kind == "EVENT" then "EVENT" else "WAVES", {
		Position = UDim2.fromOffset(12, 14),
	})
	Kit.explained(
		box,
		if modifier
			then `{modifier.name}: {modifier.text}`
			elseif stage.kind == "EVENT" then "Every win pays event tokens."
			else "Beat a wave to reach the next one.",
		{
			Position = UDim2.fromOffset(54, 4),
			Size = UDim2.new(1, -64, 1, -8),
			TextSize = Theme.NOTE,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		}
	)
end

-- What the first win opens, where the best result is shown later on.
local function opensChip(parent: Frame, item: Unlocks.Item)
	local chip: Kit.Button
	chip = Kit.button(parent, {
		Name = "Opens",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(WIDE - 12, 166),
		Size = UDim2.fromOffset(118, 40),
		text = "OPENS",
		textSize = Theme.SMALL,
		icon = item.icon,
		iconSize = 28,
		tone = "pink",
		onPress = function()
			Kit.tip(chip.root, string.upper(item.name), item.text)
		end,
	})
end

-- The battlefield's own rule: its name beside the goals, and all of it on a tap.
local function fieldChip(parent: Frame, field: { name: string, text: string }, y: number)
	local chip: Kit.Button
	chip = Kit.button(parent, {
		Name = "Field",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(WIDE - 12, y),
		Size = UDim2.fromOffset(118, 40),
		text = field.name,
		textSize = Theme.SMALL,
		note = "Battlefield",
		kind = "secondary",
		onPress = function()
			Kit.tip(chip.root, field.name, field.text, true)
		end,
	})
end

local function myTeam(parent: Frame, stage: Info.StageDef, slots: { string })
	local row = Kit.panel(parent, {
		Name = "MyTeam",
		tone = "raised",
		Position = UDim2.fromOffset(12, 308),
		Size = UDim2.fromOffset(WIDE - 24, 62),
	})
	for i = 1, 4 do
		local unitId = slots[i] or ""
		local spot = Kit.panel(row, {
			Name = "Slot" .. i,
			tone = if unitId ~= "" then "raised" else "panel",
			edge = if unitId ~= "" then Theme.elementTone(Units.byId[unitId].element).light else nil,
			Position = UDim2.fromOffset(8 + (i - 1) * 28, 14),
			Size = UDim2.fromOffset(34, 34),
			ZIndex = 5 - i,
		})
		if unitId ~= "" then
			Kit.portrait(spot, unitId, {
				Position = UDim2.fromOffset(2, 1),
				Size = UDim2.fromOffset(30, 30),
			}, Kit.skin(Store.profile.roster[unitId].skin))
		end
	end
	local mine = Snapshot.teamPower(Store.profile, slots)
	left(row, `POWER {Text.number(mine)}`, 134, 11, 98, if mine >= stage.power then Theme.GOOD else Theme.GOLD).Name =
		"TeamPower"
	Kit.body(row, `Try {Text.number(stage.power)}`, {
		Name = "Power",
		Position = UDim2.fromOffset(134, 31),
		Size = UDim2.fromOffset(98, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		fit = true,
	})
	Kit.button(row, {
		Name = "Team",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(72, 46),
		text = "TEAM",
		textSize = Theme.SMALL,
		kind = "secondary",
		onPress = function()
			Router.open("Team")
		end,
	})
end

-- How many more wins pay today, on the button that wins again.
local function repeatNote(p: any): string
	local full, half = Stages.repeatsLeft(p, math.floor(Store.now()))
	return if full > 0 then `Full pay x{full}` elseif half > 0 then `Half pay x{half}` else "No pay today"
end

-- Why a stage can't be played yet, or nil.
function Detail.locked(stage: Info.StageDef): string?
	local p = Store.profile
	if stage.kind == "STORY" and not Stages.unlocked(p, stage) then
		local before = Stages.opensAfter(stage) :: string
		return `Clear {Info.title(StageData.get(before) :: any)} first.`
	elseif stage.kind == "WAVE" and not Stages.unlocked(p, stage) then
		return "Win the waves before it first."
	end
	return nil
end

-- Draws `stage` into `parent`, Detail.SIZE big.
function Detail.draw(parent: Frame, stage: Info.StageDef)
	parent:ClearAllChildren()
	local p = Store.profile
	local card = Kit.panel(parent, { Name = "Card", Size = UDim2.fromOffset(WIDE, Detail.SIZE.Y - 74) })
	Kit.plate(card, {
		Name = "Title",
		Position = UDim2.fromOffset(-8, -2),
		width = WIDE + 4,
		height = 44,
		tone = if stage.boss then "red" else "blue",
		text = string.upper(Info.title(stage)),
	})
	-- A wave's modifier has a box of its own; in Hard Mode it matters more than the
	-- story, which the player knows by now.
	local about = if stage.kind == "WAVE"
		then if stage.field
			then `{stage.field.name}: {stage.field.text}`
			else "Win to go one wave deeper. You can stop any time."
		elseif stage.modifier then `{stage.modifier.name}! {stage.modifier.text}`
		elseif stage.text ~= "" then stage.text -- its battlefield has a chip below
		elseif stage.field then `{stage.field.name}: {stage.field.text}`
		else "A special fight for this event."
	Kit.explained(card, about, {
		Name = "About",
		Position = UDim2.fromOffset(14, 44),
		Size = UDim2.fromOffset(WIDE - 28, 40),
		TextSize = Theme.NOTE,
		TextColor3 = if stage.modifier or (stage.field and (stage.kind == "WAVE" or stage.text == ""))
			then Theme.GOLD
			else Theme.MUTED,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local slots = Teams.active(p).slots
	local team: { string } = {}
	for _, unitId in slots do
		if unitId ~= "" then
			table.insert(team, unitId)
		end
	end
	enemies(card, stage, team)
	goals(card, stage)
	local opens = Unlocks.at(stage.id)
	if opens and stage.kind == "STORY" and not Info.cleared(stage) then
		opensChip(card, opens)
	end
	-- (A wave has its rule in the line above, and its modifier where the chip would be.)
	if stage.field and stage.kind ~= "WAVE" then
		fieldChip(card, stage.field, if card:FindFirstChild("Opens") then 208 else 200)
	end
	local drop = if Info.cleared(stage) then stage.drop else nil
	local won = Info.cleared(stage) and (stage.kind ~= "WAVE" or stage.index :: number <= p.waves.best)
	if drop then
		dropRow(card, stage, drop)
	elseif stage.firstClear then
		pay(card, "FIRST WIN", stage.firstClear, 246, won)
	end
	pay(card, "EVERY WIN", stage.reward, if drop then 278 elseif stage.firstClear then 274 else 260, false)
	myTeam(card, stage, slots)

	local locked = Detail.locked(stage)
	-- Beside FIGHT: REPEAT on a stage won before, AUTO NEXT on a new one and on waves.
	-- Neither for a player's very first stage, where the guide points at FIGHT.
	local ready = not locked and #team > 0
	local repeats = ready and stage.kind ~= "WAVE" and Info.cleared(stage)
	local autoNext = ready and not repeats and Info.onward(stage) ~= nil and Stages.stars(p, "s1-01") > 0
	local fight = Kit.hero(parent, {
		Name = "Fight",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(if repeats or autoNext then WIDE - 120 else WIDE, 66),
		kind = "primary",
		text = if locked then "LOCKED" elseif #team == 0 then "PICK A TEAM" else "FIGHT",
		textSize = if #team == 0 and not locked then Theme.LABEL else Theme.TITLE,
		icon = if locked then "LOCK" elseif #team == 0 then "TEAM" else "PLAY",
		iconSize = 32,
		enabled = not locked,
		onPress = function()
			if #team == 0 then
				Router.open("Team")
			else
				Router.open("Battle", { stageId = stage.id })
			end
		end,
		onDenied = function()
			Kit.toast(locked or "", "info")
		end,
	})
	-- The guide goes on from the hub's PLAY button. Its "Skip tips" would cover the map
	-- here, so it goes in the empty middle of the title row. The arrow points from the
	-- left: over the button it would cover the team's power.
	-- With a button on its left there is no place for the label: only the brackets stay.
	fight.root:SetAttribute("GuideNoLabel", repeats or autoNext)
	Kit.anchor("Home.Stages", fight.root, Vector2.new(330, 10), true)
	if repeats or autoNext then
		Kit.button(parent, {
			Name = if repeats then "Repeat" else "AutoNext",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromOffset(112, 66),
			kind = "secondary",
			text = if repeats then "REPEAT" else "AUTO NEXT",
			textSize = Theme.SMALL,
			note = if repeats then repeatNote(p) else "Until you lose",
			onPress = function()
				Router.open("Battle", { stageId = stage.id, repeating = repeats, autoNext = autoNext })
			end,
		})
	end
end

return Detail
