--!strict
-- The raid while it lasts: the boss with everyone's HP bar, what the others are
-- doing, and which team to send next.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Boss = require("./Boss")
local Cheers = require("./Cheers")
local Kit = require("../../UI")
local RaidNews = require("../../App/RaidNews")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raid = require(ReplicatedStorage.Shared.Meta.Domains.Raid)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Fight = {}

local PERSON = Vector2.new(292, 74)
local TEAM = Vector2.new(302, 72)
local FEET = Vector2.new(462, 448)

local function status(member: Protocol.RaidMember, mine: boolean): (string, Color3)
	if not member.here then
		return "Lost connection", Theme.MUTED
	elseif member.fighting then
		return if mine then "Your battle is waiting" else "Fighting now!", Theme.GOLD
	elseif member.done then
		return "Cheering for everyone", Theme.GOOD
	end
	return if member.battles == 0 then "Picking a team" else `{Text.plural(member.battles, "battle")} fought`,
		Theme.MUTED
end

-- One player: face, name, damage, and what they are up to.
local function person(parent: Frame, member: Protocol.RaidMember, me: number)
	local mine = member.userId == me
	local root = Kit.panel(parent, {
		Name = "Card",
		Size = UDim2.fromScale(1, 1),
		edge = if mine then Theme.GOLD else nil,
	})
	local box = Instance.new("Frame")
	box.Name = "Face"
	box.BackgroundColor3 = Theme.elementTone(Units.byId[member.unitId].element).base
	box.BorderSizePixel = 0
	box.Position = UDim2.fromOffset(10, 10)
	box.Size = UDim2.fromOffset(54, 54)
	box.Parent = root
	Kit.portrait(box, member.unitId, { Size = UDim2.fromScale(1, 1) }, Kit.skin(member.skin))
	Kit.heading(root, if mine then "You" else member.name, {
		outline = 1,
		raw = true,
		Name = "Who",
		Position = UDim2.fromOffset(74, 9),
		Size = UDim2.fromOffset(118, 20),
		TextSize = Theme.SMALL,
		TextColor3 = if mine then Theme.GOLD else Theme.TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.heading(root, if member.battles > 0 then Text.number(member.damage) else "", {
		outline = 1,
		Name = "Damage",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 7),
		Size = UDim2.fromOffset(88, 24),
		TextXAlignment = Enum.TextXAlignment.Right,
		fit = true,
	})
	local text, color = status(member, mine)
	Kit.body(root, text, {
		Name = "Status",
		Position = UDim2.fromOffset(74, 42),
		Size = UDim2.fromOffset(if member.best > 0 then 134 else 204, 22),
		TextSize = Theme.NOTE,
		TextColor3 = color,
		fit = true,
	})
	if member.best > 0 then
		Kit.pill(root, {
			Name = "Chain",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 40),
			tone = if member.best >= Raids.COMBO_WORTH_CHEERING then "gold" else "violet",
			text = `{member.best} HITS`,
		})
	end
end

local function teamRow(parent: Instance, lineup: Raid.Lineup, selected: boolean, onPress: () -> ()): GuiObject
	local root = Kit.button(parent, {
		Name = "Team" .. lineup.index,
		Size = UDim2.fromOffset(TEAM.X, TEAM.Y),
		text = "",
		tone = if selected then "blue" else "raised",
		onPress = onPress,
	}).root
	Kit.heading(root, string.upper(lineup.name), {
		outline = 1,
		Name = "TeamName",
		Position = UDim2.fromOffset(12, 14),
		Size = UDim2.fromOffset(116, 18),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
		fit = true,
	})
	Kit.heading(root, `POWER {Text.number(lineup.power)}`, {
		outline = 1,
		Name = "TeamPower",
		Position = UDim2.fromOffset(12, 36),
		Size = UDim2.fromOffset(116, 18),
		TextSize = Theme.SMALL,
		TextColor3 = if selected then Theme.TEXT else Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
		fit = true,
	})
	for i, id in lineup.units do
		local box = Instance.new("Frame")
		box.Name = "Unit" .. i
		box.BackgroundColor3 = Theme.elementTone(Units.byId[id].element).base
		box.BorderSizePixel = 0
		box.Position = UDim2.fromOffset(134 + (i - 1) * 40, 15)
		box.Size = UDim2.fromOffset(38, 38)
		box.ZIndex = 5
		box.Parent = root
		Kit.portrait(box, id, { Size = UDim2.fromScale(1, 1) }, Kit.skin(Store.profile.roster[id].skin))
	end
	return root
end

-- The right side: what the player can do now.
local function orders(parent: Frame, room: Protocol.RaidView, mine: Protocol.RaidMember, picked: { index: number? })
	parent:ClearAllChildren()
	local lineups = Raid.lineups(Store.profile, room.spent)
	local late = Store.now() >= room.endsAt
	local open = room.battle
	local panel = Kit.panel(parent, {
		Name = "Orders",
		title = if open then "YOUR BATTLE" else "SEND A TEAM",
		Size = UDim2.new(1, 0, 0, 290),
	})
	local function say(text: string)
		Kit.body(panel, text, {
			Name = "Say",
			Position = UDim2.fromOffset(20, 48),
			Size = UDim2.new(1, -40, 1, -64),
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	local can = false
	if open then
		say(
			"Your team is in the middle of a fight. It goes on from the first turn, with the same boss. Nothing is lost!"
		)
	elseif late then
		say("Time is up! The last battles are still going. Hold on...")
	elseif #lineups == 0 then
		say("All your units have fought. Great work! Send some cheers while the others finish.")
	else
		can = true
		local selected = lineups[1].index
		for _, lineup in lineups do
			if lineup.index == picked.index then
				selected = lineup.index
			end
		end
		picked.index = selected
		local list: Kit.Grid
		list = Kit.grid(panel, {
			Name = "Teams",
			Position = UDim2.fromOffset(4, 42),
			Size = UDim2.new(1, -8, 1, -50),
			cell = TEAM,
			gap = 6,
			columns = 1,
			items = lineups,
			render = function(spot, lineup)
				return teamRow(spot, lineup, lineup.index == picked.index, function()
					picked.index = lineup.index
					list.refresh()
				end)
			end,
		})
	end
	if open or can then
		Kit.focus(Kit.hero(parent, {
			Name = "Attack",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromOffset(if open then 330 else 226, 92),
			kind = "primary",
			text = if open then "FIGHT ON" else "ATTACK",
			textSize = Theme.HEADING,
			note = if open then "Your battle is waiting" else "All damage counts",
			icon = "WEAPON",
			onPress = function()
				Router.open("Battle", { stageId = open or `raid-{picked.index}` })
			end,
		}).root)
	end
	if can then
		Kit.button(parent, {
			Name = "Done",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -14),
			Size = UDim2.fromOffset(100, 60),
			text = "I'M DONE",
			textSize = Theme.SMALL,
			kind = "quiet",
			enabled = not mine.done,
			onDenied = function()
				Kit.toast("Waiting for the others. You can still send another team!", "info")
			end,
			onPress = function(button)
				Act.run(button, "Raid.done", nil, { good = "Good work! Now cheer for the others." })
			end,
		})
	end
end

-- A number that flies up from the boss.
local function pop(parent: Frame, text: string, color: Color3, shift: number, size: number?)
	local label = Kit.heading(parent, text, {
		Name = "Pop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(FEET.X + shift, if size then 306 else 250), -- a chain below its damage
		Size = UDim2.fromOffset(300, 48),
		TextSize = size or Theme.TITLE,
		TextColor3 = color,
		outline = 2,
		ZIndex = 9,
	})
	local from = label.Position
	Kit.Motion.run(label, "rise", 1.6, "outQuad", function(a)
		label.Position = from - UDim2.fromOffset(0, 80 * a)
		label.TextTransparency = math.max(0, a * 4 - 3)
	end)
	task.delay(1.7, function()
		label:Destroy()
	end)
end

-- Returns what to call when the room or the profile changes.
function Fight.new(root: Frame, room: Protocol.RaidView): (room: Protocol.RaidView) -> ()
	local me = (Players.LocalPlayer :: Player).UserId
	local boss = Raids.bosses[room.boss]
	local figure = Boss.stand(root, boss, FEET.X, FEET.Y)

	local top = Kit.panel(root, {
		Name = "BossBar",
		Position = UDim2.fromOffset(12, 68),
		Size = UDim2.fromOffset(936, 58),
		ZIndex = 4,
	})
	Kit.portrait(top, boss.id, { Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(48, 48) })
	local hp = Kit.bar(top, {
		Name = "Hp",
		Position = UDim2.fromOffset(64, 10),
		Size = UDim2.new(1, -76, 0, 38),
		value = room.hp,
		max = room.max,
		tone = "red",
		text = "",
	})
	local amount = Kit.heading(top, "", {
		Name = "HpText",
		Position = UDim2.fromOffset(64, 10),
		Size = UDim2.new(1, -76, 0, 38),
		ZIndex = 5,
	})

	local spots: { Frame } = {}
	for i in room.members do
		spots[i] = Kit.group(root, {
			Name = "Person" .. i,
			Position = UDim2.fromOffset(12, 134 + (i - 1) * (PERSON.Y + 6)),
			Size = UDim2.fromOffset(PERSON.X, PERSON.Y),
			ZIndex = 4,
		})
	end
	Kit.body(root, boss.tip, {
		Name = "Tip",
		Position = UDim2.fromOffset(320, 474),
		Size = UDim2.fromOffset(288, 52),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 4,
		fit = true,
	})
	Cheers.row(root, { Position = UDim2.fromOffset(12, 482), ZIndex = 4 })
	local right = Kit.group(root, {
		Name = "Right",
		Position = UDim2.fromOffset(614, 134),
		Size = UDim2.fromOffset(334, 394),
		ZIndex = 4,
	})

	local fresh = RaidNews.feed(room)
	local picked: { index: number? } = {}
	local shown: { [number]: string } = {}
	local ordered = ""
	local function update(now: Protocol.RaidView)
		hp.set(now.hp, now.max, "")
		amount.Text = `{Text.number(now.hp)} / {Text.number(now.max)}`
		local mine: Protocol.RaidMember = now.members[1]
		for i, member in now.members do
			mine = if member.userId == me then member else mine
			local key = `{member.damage} {member.here} {member.fighting} {member.done} {member.battles} {member.best}`
			if shown[i] ~= key and spots[i] then
				shown[i] = key
				spots[i]:ClearAllChildren()
				person(spots[i], member, me)
			end
		end
		for order, item in fresh(now) do
			if item.kind == "HIT" and item.value > 0 then
				pop(root, `-{Text.number(item.value)}`, Theme.TEXT, (order % 3 - 1) * 60)
				figure:play("HURT")
				Kit.Sound.play("hit")
			elseif item.kind == "COMBO" then
				pop(root, `{item.value} HIT CHAIN!`, Theme.GOLD, 0, Theme.HEADING)
			elseif item.kind == "CHEER" then
				for i, member in now.members do
					if member.userId == item.userId and spots[i] then
						Cheers.bubble(spots[i], item.value, UDim2.new(1, 14, 0.5, 0))
					end
				end
			end
		end
		-- Drawing this again would lose the place in the list.
		local key = `{table.concat(now.spent, " ")} {now.battle} {mine.done} {Store.now() >= now.endsAt}`
		if key ~= ordered then
			ordered = key
			orders(right, now, mine, picked)
		end
	end
	update(room)
	return update
end

return Fight
