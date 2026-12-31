--!strict
-- The hub: a plaza everyone in the server walks around on, one thing to do
-- next, and the way to everything else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anchors = require("../UI/Anchors")
local CosmeticArt = require("../UI/CosmeticArt")
local CosmeticFx = require("../UI/CosmeticFx")
local EarnGuide = require("../App/EarnGuide")
local Guide = require("../App/Guide")
local Hud = require("@self/Hud")
local Kit = require("../UI")
local Lead = require("../App/Lead")
local Press = require("../UI/Press")
local Router = require("../App/Router")
local Screen = require("../App/Screen")
local Screens = require("../Screens")
local Store = require("../App/Store")
local View = require("@self/View")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Quests = require(ReplicatedStorage.Shared.Meta.Domains.Quests)

local Theme = Kit.Theme

-- A copy of the canvas that sits at the left (-1) or right (1) edge of the screen, so
-- that what is in its corner is in the corner of any screen.
local function edge(root: Frame, scope: Kit.Scope, name: string, toward: number): Frame
	local group = Kit.group(root, { Name = name, Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	scope:add(Screen.watchSide(function(side)
		group.Position = UDim2.fromOffset(side * toward, 0)
	end))
	return group
end

local function playerPlate(root: Frame, scope: Kit.Scope)
	local plate = Kit.group(root, { Name = "Player", Size = UDim2.fromOffset(280, 64), ZIndex = 5 })
	scope:add(Screen.watchCorner(function(corner)
		plate.Position = UDim2.fromOffset(12 + corner, 10)
	end))
	local function draw()
		plate:ClearAllChildren()
		local profile = Store.profile
		local lead, skin = Lead.get()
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
		}, Kit.skin(skin))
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
		local quests = Quests.view(Store.profile, Store.ctx())
		local guided = Guide.step()
		local step = if quests.gift then nil else guided -- the guide waits until it is taken
		local view = quests.gift or quests.main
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
				Router.open(
					screen,
					if screen == "Battle" then { stageId = "prologue" } elseif step then nil else view.params
				)
			end,
		})
		Kit.icon(button.face, if quests.gift then "GIFT" else "STORY", { Position = UDim2.fromOffset(10, 5) })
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
		if quests.gift and guided and guided.target ~= "" then
			-- The guide's arrow points here too, also after the other buttons were drawn again.
			Kit.Motion.loop(button.root, function()
				if Anchors.get(guided.target) ~= button.root then
					Kit.anchor(guided.target, button.root)
				end
			end, true)
		end
	end
	scope:add(Store.watch({ "ftue", "story", "counters", "roster", "wallet", "waves", "checkIn" }, draw))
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

-- Someone is treating the whole server to extra XP: fireworks over the town
-- and a banner that says who and for how long.
local function celebration(root: Frame, sky: Frame, scope: Kit.Scope)
	local note = Kit.group(root, {
		Name = "Celebration",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -180, 0, 70), -- beside Settings and the Menu button
		Size = UDim2.fromOffset(372, 52),
		ZIndex = 5,
	})
	local shown = 0
	local function clear()
		sky:ClearAllChildren()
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

return {
	title = "HOME",
	backdrop = "DUSK",
	header = false,
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Instance.new("Frame")
		root.Name = "Home"
		root.BackgroundTransparency = 1
		root.Size = UDim2.fromScale(1, 1)

		local view = View.new(root, ctx.scope)
		playerPlate(root, ctx.scope)
		local left = edge(root, ctx.scope, "LeftEdge", -1)
		local right = edge(root, ctx.scope, "RightEdge", 1)
		currencies(right, ctx.scope)
		celebration(right, view.sky, ctx.scope)
		objective(left, ctx.scope)
		Hud.build(left, right, ctx.scope, view.emote)
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
