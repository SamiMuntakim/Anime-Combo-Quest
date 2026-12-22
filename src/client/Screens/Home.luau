--!strict
-- The hub: the player's team on the plaza, one thing to do next, and the way
-- to everything else. Buttons exist only for screens the player can open.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticArt = require("../UI/CosmeticArt")
local CosmeticFx = require("../UI/CosmeticFx")
local EarnGuide = require("../App/EarnGuide")
local Guide = require("../App/Guide")
local Kit = require("../UI")
local Press = require("../UI/Press")
local Ready = require("../App/Ready")
local Router = require("../App/Router")
local Screen = require("../App/Screen")
local Screens = require("../Screens")
local Store = require("../App/Store")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Profile = require(ReplicatedStorage.Shared.Meta.Profile)
local Quests = require(ReplicatedStorage.Shared.Meta.Domains.Quests)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)

local Theme = Kit.Theme

type Destination = { id: string, text: string, icon: string, tone: string }

local MAIN: { Destination } = {
	{ id = "Team", text = "TEAM", icon = "TEAM", tone = "blue" },
	{ id = "Units", text = "UNITS", icon = "WEAPON", tone = "teal" },
	{ id = "Summon", text = "SUMMON", icon = "SUMMON", tone = "pink" },
	{ id = "Shop", text = "SHOP", icon = "SHOP", tone = "violet" },
}
local SMALL: { Destination } = {
	{ id = "Quests", text = "Quests", icon = "QUESTS", tone = "quiet" },
	{ id = "CheckIn", text = "Check-in", icon = "CALENDAR", tone = "quiet" },
	{ id = "Event", text = "Event", icon = "EVENT", tone = "quiet" },
	{ id = "Season", text = "Season", icon = "SEASON", tone = "quiet" },
	{ id = "Inbox", text = "Inbox", icon = "INBOX", tone = "quiet" },
	{ id = "Settings", text = "Settings", icon = "SETTINGS", tone = "quiet" },
}

-- Where the team stands: feet, and how big. The first spot is the showcase unit.
local SPOTS = {
	{ x = 330, y = 446, scale = 1.5, z = 5 },
	{ x = 152, y = 424, scale = 1, z = 3 },
	{ x = 500, y = 418, scale = 1, z = 3 },
	{ x = 590, y = 404, scale = 1, z = 2 },
}

local function skinOf(unitId: string): string?
	local unit = Store.profile.roster[unitId]
	return unit and unit.skin
end

-- The showcase unit first, then the rest of the active team.
local function lineup(): { string }
	local profile = Store.profile
	local lead = profile.teams.showcase
	if not profile.roster[lead] then
		lead = Profile.STARTERS[1]
	end
	local out = { lead }
	for _, unitId in Teams.active(profile, Store.session.passes).slots do
		if unitId ~= "" and unitId ~= lead and #out < #SPOTS then
			table.insert(out, unitId)
		end
	end
	return out
end

local function drawTeam(stage: Frame)
	stage:ClearAllChildren()
	local equipped = Store.profile.equipped
	for i, unitId in lineup() do
		local spot = SPOTS[i]
		local lead = i == 1
		local figure = Kit.figure(stage, {
			unitId = unitId,
			skin = skinOf(unitId),
			scale = spot.scale,
			-- Those on the right look back at the leader.
			look = if spot.x > SPOTS[1].x then -1 else 1,
			aura = if lead then equipped.AURA else nil,
			trail = if lead then equipped.TRAIL else nil,
			Position = UDim2.fromOffset(spot.x, spot.y),
			ZIndex = spot.z,
		})
		-- Tapping a unit makes it show off.
		local spotButton = Instance.new("TextButton")
		spotButton.Name = "Tap_" .. unitId
		spotButton.AnchorPoint = Vector2.new(0.5, 1)
		spotButton.BackgroundTransparency = 1
		spotButton.Position = UDim2.fromOffset(spot.x, spot.y)
		spotButton.Selectable = false
		spotButton.Size = UDim2.fromOffset(84 * spot.scale, 124 * spot.scale)
		spotButton.Text = ""
		spotButton.ZIndex = spot.z + 1
		spotButton.Parent = stage
		spotButton.Activated:Connect(function()
			Kit.Sound.play("dash")
			figure:play("ATTACK")
		end)
	end
end

local function playerPlate(root: Frame, scope: Kit.Scope)
	local plate = Kit.group(root, { Name = "Player", Size = UDim2.fromOffset(280, 64), ZIndex = 5 })
	scope:add(Screen.watchCorner(function(corner)
		plate.Position = UDim2.fromOffset(12 + corner, 10)
	end))
	local function draw()
		plate:ClearAllChildren()
		local profile = Store.profile
		local lead = lineup()[1]
		local title = Cosmetics.byId[profile.equipped.TITLE or ""]
		Kit.slant(plate, {
			tone = "panel",
			width = 232,
			height = 48,
			flat = true,
			straight = "left",
		}, { Name = "Back", Position = UDim2.fromOffset(40, 8), ZIndex = 0 })
		local face = Kit.panel(plate, {
			Name = "Face",
			Size = UDim2.fromOffset(64, 64),
			tone = "raised",
			edge = Theme.GOLD,
		})
		Kit.portrait(face, lead, {
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.fromOffset(56, 56),
		}, Kit.skin(skinOf(lead)))
		if profile.equipped.FRAME then
			CosmeticArt.frame(face, profile.equipped.FRAME, 64)
		end
		local name = (Players.LocalPlayer :: Player).DisplayName
		Kit.body(plate, name, {
			Name = "PlayerName",
			Position = UDim2.fromOffset(74, 10),
			Size = UDim2.fromOffset(160, 24),
			TextSize = 20,
			fit = true,
		})
		local stars = 0
		for _, count in profile.story.stars do
			stars += count
		end
		if title then
			CosmeticArt.nameplate(plate, title.id, { Position = UDim2.fromOffset(66, 32), height = 26 })
		else
			Kit.icon(plate, "STAR", { Position = UDim2.fromOffset(74, 32), Size = UDim2.fromOffset(20, 20) })
			Kit.heading(plate, tostring(stars), {
				Name = "Stars",
				Position = UDim2.fromOffset(98, 32),
				Size = UDim2.fromOffset(100, 20),
				TextSize = Theme.SMALL,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
		local tap = Press.button("OpenProfile")
		tap.Size = UDim2.fromScale(1, 1)
		tap.ZIndex = 5
		tap.Parent = plate
		Press.bind(tap, {
			press = function()
				Router.open("Profile")
			end,
		})
	end
	scope:add(Store.watch({ "teams", "roster", "equipped", "story" }, draw))
end

-- One line that always says what to do next and takes the player there.
local function objective(root: Frame, scope: Kit.Scope)
	local pill = Kit.group(root, {
		Name = "Objective",
		Position = UDim2.fromOffset(12, 86),
		Size = UDim2.fromOffset(384, 48),
		ZIndex = 5,
	})
	local function draw()
		pill:ClearAllChildren()
		local step = Guide.step()
		local view = Quests.view(Store.profile, Store.ctx()).main
		local text, screen = view.text, view.screen
		if step then
			text = step.text
			screen = string.match(step.target, "^Home%.(%w+)$") or "Battle"
		end
		local open = Screens.canOpen(screen)
		local button = Kit.button(pill, {
			Name = "Go",
			Size = UDim2.fromScale(1, 1),
			kind = "quiet",
			enabled = open,
			onPress = function()
				Router.open(screen, if screen == "Battle" then { stageId = "prologue" } else nil)
			end,
		})
		Kit.icon(button.face, "STORY", { Position = UDim2.fromOffset(10, 5) })
		local counted = not step and view.target > 1
		Kit.body(button.face, text, {
			Name = "Text",
			Position = UDim2.fromOffset(50, 2),
			Size = UDim2.new(1, if counted then -160 else -90, 1, -4),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		if counted then
			Kit.heading(button.face, `{math.min(view.progress, view.target)}/{view.target}`, {
				Name = "Count",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -40, 0, 0),
				Size = UDim2.new(0, 70, 1, 0),
				TextSize = Theme.SMALL,
				TextColor3 = Theme.GOLD,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
		end
		Kit.icon(button.face, "ARROW_RIGHT", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
		})
	end
	scope:add(Store.watch({ "ftue", "story", "counters", "roster", "wallet", "waves" }, draw))
end

local function currencies(root: Frame, scope: Kit.Scope)
	local strip = Kit.currencies(root, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		ZIndex = 5,
		onPlus = EarnGuide.open,
	})
	scope:add(Store.watch({ "wallet" }, function()
		strip.set(Store.profile.wallet)
	end))
end

-- Someone is treating the whole server to extra XP: fireworks behind the team
-- and a banner that says who and for how long.
local function celebration(root: Frame, scope: Kit.Scope)
	local sky = Kit.group(root, { Name = "Fireworks", Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	local note = Kit.group(root, {
		Name = "Celebration",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 64),
		Size = UDim2.fromOffset(372, 52),
		ZIndex = 5,
	})
	local shown = 0
	local function clear()
		sky:Destroy()
		sky = Kit.group(root, { Name = "Fireworks", Size = UDim2.fromScale(1, 1), ZIndex = 0 })
		note:ClearAllChildren()
	end
	scope:add(Store.watch({ "session" }, function()
		local party = Store.session.celebration
		local endsAt = if party and party.endsAt > Store.now() then party.endsAt else 0
		if endsAt == shown then
			return
		end
		shown = endsAt
		clear()
		if not party or endsAt == 0 then
			return
		end
		CosmeticFx.fireworks(
			Kit.group(sky, { Position = UDim2.fromOffset(60, 60), Size = UDim2.fromOffset(840, 200) }),
			Vector2.new(840, 200),
			4
		)
		local banner = Kit.panel(note, { Name = "Banner", tone = "violet", Size = UDim2.fromScale(1, 1) })
		Kit.icon(banner, "EVENT", { Position = UDim2.fromOffset(10, 10) })
		Kit.body(banner, `{party.fromName} started a party for everyone!`, {
			Position = UDim2.fromOffset(50, 5),
			Size = UDim2.new(1, -60, 0, 22),
			fit = true,
		})
		Kit.countdown(banner, {
			Position = UDim2.fromOffset(50, 26),
			Size = UDim2.new(1, -60, 0, 20),
			TextColor3 = Theme.GOOD,
			TextXAlignment = Enum.TextXAlignment.Left,
			endsAt = endsAt,
			now = Store.now,
			prefix = `{Store.session.serverXpMult}x Training XP: `,
			onDone = clear,
		})
	end))
end

local function mainButtons(root: Frame, scope: Kit.Scope)
	local panel = Kit.group(root, {
		Name = "Main",
		Position = UDim2.fromOffset(596, 0),
		Size = UDim2.fromOffset(364, 540),
		ZIndex = 6,
	})
	local function draw()
		panel:ClearAllChildren()
		if Screens.canOpen("Stages") then
			local nextId = Stages.nextStory(Store.profile)
			local stage = if nextId then StageData.get(nextId) else nil
			local play = Kit.hero(panel, {
				Name = "Play",
				Position = UDim2.fromOffset(4, 416),
				Size = UDim2.fromOffset(348, 112),
				text = "PLAY",
				textSize = Theme.HUGE,
				icon = "PLAY",
				iconSize = 48,
				note = if stage and stage.chapter
					then `Story {stage.chapter}-{stage.index}: {stage.name}`
					else "Infinite Waves",
				kind = "primary",
				onPress = function()
					Router.open("Stages")
				end,
			})
			Kit.anchor("Home.Stages", play.root)
		end
		local open = {}
		for _, item in MAIN do
			if Screens.canOpen(item.id) then
				table.insert(open, item)
			end
		end
		-- Two rows, each stepped to the right so every edge follows one slant.
		for i, item in open do
			local fromEnd = #open - i
			local row, column = fromEnd // 2, 1 - fromEnd % 2
			local button = Kit.hero(panel, {
				Name = item.id,
				Position = UDim2.fromOffset(12 + column * 132 + row * 40, 332 - row * 80),
				Size = UDim2.fromOffset(164, 76),
				tone = item.tone,
				text = item.text,
				textSize = Theme.LABEL,
				icon = item.icon,
				iconSize = 32,
				ready = Ready.check(item.id),
				onPress = function()
					Router.open(item.id)
				end,
			})
			Kit.anchor("Home." .. item.id, button.root)
		end
	end
	scope:add(Store.watch({ "story", "ftue", "wallet", "roster", "session" }, draw))
end

local function smallButtons(root: Frame, scope: Kit.Scope)
	local row = Kit.stack(root, {
		Name = "Small",
		Position = UDim2.fromOffset(12, 464),
		Size = UDim2.fromOffset(560, 66),
		across = true,
		gap = 6,
		ZIndex = 6,
	})
	local function draw()
		for _, child in row:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for i, item in SMALL do
			if Screens.canOpen(item.id) then
				local button = Kit.button(row, {
					Name = item.id,
					Size = UDim2.fromOffset(80, 66),
					LayoutOrder = i,
					kind = "quiet",
					ready = Ready.check(item.id),
					onPress = function()
						Router.open(item.id)
					end,
				})
				Kit.icon(button.face, item.icon, {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 5),
				})
				Kit.body(button.face, item.text, {
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -1),
					Size = UDim2.new(1, -6, 0, 18),
					TextSize = Theme.NOTE,
					TextXAlignment = Enum.TextXAlignment.Center,
					fit = true,
				})
				Kit.anchor("Home." .. item.id, button.root)
			end
		end
	end
	scope:add(Store.watch({ "counters", "checkIn", "commerce", "story", "event", "season", "ftue", "session" }, draw))
end

return {
	title = "HOME",
	backdrop = "PLAZA",
	header = false,
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Instance.new("Frame")
		root.Name = "Home"
		root.BackgroundTransparency = 1
		root.Size = UDim2.fromScale(1, 1)

		local stage = Kit.group(root, { Name = "Stage", Size = UDim2.fromScale(1, 1) })
		ctx.scope:add(Store.watch({ "teams", "roster", "equipped" }, function()
			drawTeam(stage)
		end))
		playerPlate(root, ctx.scope)
		currencies(root, ctx.scope)
		celebration(root, ctx.scope)
		objective(root, ctx.scope)
		smallButtons(root, ctx.scope)
		mainButtons(root, ctx.scope)
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
