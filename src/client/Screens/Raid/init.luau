--!strict
-- Co-op raids. One screen that follows the raid the player is in: the hall where they
-- pick a boss, the party's lobby, the fight, and how it ended. Params: boss (which one to show).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boss = require("@self/Boss")
local Ending = require("@self/Ending")
local Fight = require("@self/Fight")
local Grounds = require("./Arena/Grounds")
local Hall = require("@self/Hall")
local Header = require("../App/Header")
local Kit = require("../UI")
local Lobby = require("@self/Lobby")
local Router = require("../App/Router")
local Rules = require("@self/Rules")
local Screens = require("../Screens")
local Store = require("../App/Store")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)

local Theme = Kit.Theme

local LEFT, TOP = 12, 72
local TAB = Vector2.new(186, 48)

-- The plate at the top right: which raid this is, and its clock.
local function plate(root: Frame, room: Protocol.RaidView, tone: string)
	local fighting = room.phase == "FIGHT"
	local shape = Kit.plate(root, {
		Name = "Clock",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -72, 0, 8),
		width = 390,
		height = 48,
		tone = tone,
		text = "",
		ZIndex = 5,
	})
	local text =
		`{string.upper(Raids.bosses[room.boss].name)}: {string.upper(Raids.difficulties[room.difficulty].name)}`
	Kit.heading(shape, text, {
		Name = "Name",
		Position = UDim2.fromOffset(30, if fighting then 3 else 12),
		Size = UDim2.new(1, -60, 0, 24),
		fit = true,
	})
	if fighting then
		Kit.countdown(shape, {
			Name = "Ends",
			Position = UDim2.fromOffset(30, 26),
			Size = UDim2.new(1, -60, 0, 16),
			endsAt = room.endsAt,
			now = Store.now,
			prefix = "Time to send teams: ",
			doneText = "The last battles are ending...",
			fit = true,
		})
	end
end

-- One tab for each boss.
local function tabs(root: Frame, chosen: string, choose: (id: string) -> ())
	for i, boss in Raids.BOSSES do
		local on = boss.id == chosen
		local button = Kit.button(root, {
			Name = "Boss" .. i,
			Position = UDim2.fromOffset(312 + (i - 1) * (TAB.X + 6), 8),
			Size = UDim2.fromOffset(TAB.X, TAB.Y),
			kind = if on then "picked" else "quiet",
			ZIndex = 5,
			onPress = function()
				choose(boss.id)
			end,
		})
		Kit.portrait(button.face, boss.id, {
			Position = UDim2.fromOffset(5, 3),
			Size = UDim2.fromOffset(40, 40),
			ZIndex = 6,
		})
		Kit.heading(button.face, string.upper(boss.name), {
			Name = "Who",
			TextColor3 = Theme.inkOn(if on then "snow" else "quiet"),
			Position = UDim2.fromOffset(50, 12),
			Size = UDim2.new(1, -56, 0, 20),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 6,
			fit = true,
		})
	end
end

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Raid", Size = UDim2.fromScale(1, 1) })
	local chosen: string = ctx.params.boss
	if not Raids.bosses[chosen] then
		chosen = Raids.BOSSES[1].id
	end
	Grounds.new(root, Raids.bosses[chosen].tint, ctx.scope, "raid")
	Header.new(root, { title = "RAID", wallet = {} }, ctx.scope, Router.back)
	Kit.iconButton(root, "INFO", {
		Name = "Rules",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		ZIndex = 5,
		onPress = Rules.open,
	})

	local page: Frame? = nil
	local drawn = ""
	local update: (room: Protocol.RaidView) -> ()

	local draw: () -> ()
	function draw()
		local room = Store.raid.room
		local key = if room then `{room.id} {room.phase}` else `hall {chosen}`
		if key ~= drawn then
			drawn = key
			if page then
				page:Destroy()
			end
			local fresh = Kit.group(root, { Name = "Page", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
			page = fresh
			if room then
				plate(fresh, room, Boss.tone(Raids.bosses[room.boss]))
			else
				tabs(fresh, chosen, function(id)
					chosen, ctx.params.boss = id, id
					draw()
				end)
			end
			if room and room.phase == "FIGHT" then
				update = Fight.new(fresh, room)
				return
			elseif room and room.phase == "OVER" then
				update = Ending.new(fresh, room)
				return
			end
			local left = Kit.group(fresh, {
				Name = "BossSide",
				Position = UDim2.fromOffset(LEFT, TOP),
				Size = UDim2.fromOffset(Boss.WIDTH, 456),
			})
			local right = Kit.group(fresh, {
				Name = "Side",
				Position = UDim2.fromOffset(LEFT + Boss.WIDTH + 12, TOP),
				Size = UDim2.fromOffset(576, 456),
			})
			if room then
				update = Lobby.new(left, right, room)
			else
				update = Hall.new(left, right, Raids.bosses[chosen]) :: any
			end
		elseif room then
			update(room)
		else
			(update :: any)()
		end
	end
	ctx.scope:add(Store.watch({ "raid", "teams", "roster" }, draw))
	-- The clock runs out without a message from the server.
	Kit.Motion.loop(root, function()
		local room = Store.raid.room
		if room and room.phase == "FIGHT" and room.endsAt - Store.now() < 0 and drawn == `{room.id} FIGHT` then
			update(room)
		end
	end, true)
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "RAID",
	backdrop = "FESTIVAL",
	header = false, -- it shows the boss there instead of a wallet
	build = build,
} :: Screens.Screen
