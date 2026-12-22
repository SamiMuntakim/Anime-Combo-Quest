--!strict
-- Co-op raids. One screen that follows the raid the player is in: the hall with
-- the boss of the week, the party's lobby, the fight, and how it ended.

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

local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)

local LEFT, TOP = 12, 72

-- The plate at the top right: what this is, and the clock that matters now.
local function plate(root: Frame, room: Protocol.RaidView?, tone: string)
	local fighting = room ~= nil and room.phase == "FIGHT"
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
	local text = "BOSS OF THE WEEK"
	if room then
		text = `{string.upper(Raids.bosses[room.boss].name)}: {string.upper(Raids.difficulties[room.difficulty].name)}`
	end
	Kit.heading(shape, text, {
		Name = "Name",
		Position = UDim2.fromOffset(30, if room and not fighting then 12 else 3),
		Size = UDim2.new(1, -60, 0, 24),
		fit = true,
	})
	if fighting or not room then
		Kit.countdown(shape, {
			Name = "Ends",
			Position = UDim2.fromOffset(30, 26),
			Size = UDim2.new(1, -60, 0, 16),
			endsAt = if room then room.endsAt else Calendar.nextWeek(Store.now()),
			now = Store.now,
			prefix = if room then "Time to send teams: " else "Next boss in ",
			doneText = if room then "The last battles are ending..." else nil,
			fit = true,
		})
	end
end

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Raid", Size = UDim2.fromScale(1, 1) })
	local boss = Raids.boss(Store.now())
	Grounds.new(root, boss.tint, ctx.scope, "raid")
	Header.new(root, { title = "RAID", tone = "red", wallet = {} }, ctx.scope, Router.back)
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

	local function draw()
		local room = Store.raid.room
		local key = if room then `{room.id} {room.phase}` else `hall {Calendar.week(Store.now())}`
		if key ~= drawn then
			drawn = key
			if page then
				page:Destroy()
			end
			local fresh = Kit.group(root, { Name = "Page", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
			page = fresh
			plate(fresh, room, Boss.tone(if room then Raids.bosses[room.boss] else Raids.boss(Store.now())))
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
				update = Hall.new(left, right) :: any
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
	tone = "red",
	backdrop = "FESTIVAL",
	header = false, -- it shows the boss there instead of a wallet
	build = build,
} :: Screens.Screen
